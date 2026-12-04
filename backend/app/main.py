from __future__ import annotations
import asyncio, json, os, shutil, sqlite3, uuid
from contextlib import asynccontextmanager
from datetime import datetime, timezone
from pathlib import Path
from fastapi import BackgroundTasks, FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse, StreamingResponse
from pydantic import BaseModel
from .services.generation import ProjectInput, Story, Scene, generate_story, scenes_for, ollama_available, MODEL

ROOT=Path(os.getenv("LUMINA_DATA_DIR", Path(__file__).parents[2] / "data")); ROOT.mkdir(parents=True,exist_ok=True)
DB=ROOT / "lumina.sqlite3"
def now(): return datetime.now(timezone.utc).isoformat()
def conn():
    c=sqlite3.connect(DB); c.row_factory=sqlite3.Row; return c
def init_db():
    with conn() as c: c.execute("""CREATE TABLE IF NOT EXISTS projects (id TEXT PRIMARY KEY, topic TEXT NOT NULL, grade INTEGER NOT NULL, language TEXT NOT NULL, style TEXT NOT NULL, duration INTEGER NOT NULL, narration INTEGER NOT NULL, status TEXT NOT NULL, source TEXT, story TEXT, scenes TEXT, error TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)""")
def project(row):
    d=dict(row); d["narration"]=bool(d["narration"]); d["story"]=json.loads(d["story"]) if d["story"] else None; d["scenes"]=json.loads(d["scenes"]) if d["scenes"] else []; return d
def one(pid):
    with conn() as c: r=c.execute("SELECT * FROM projects WHERE id=?",(pid,)).fetchone()
    if not r: raise HTTPException(404,"Project not found")
    return project(r)
def update(pid, **values):
    values["updated_at"]=now(); columns=", ".join(f"{k}=?" for k in values)
    with conn() as c: c.execute(f"UPDATE projects SET {columns} WHERE id=?", (*values.values(),pid))

@asynccontextmanager
async def lifespan(app): init_db(); yield
app=FastAPI(title="Lumina Learn AI", version="0.1.0", lifespan=lifespan)
app.add_middleware(CORSMiddleware,allow_origins=["http://localhost:5173","http://127.0.0.1:5173"],allow_methods=["*"],allow_headers=["*"])

@app.get("/api/health")
async def health():
    online,state=await ollama_available(); return {"status":"healthy","ollama":{"online":online,"model":state,"name":MODEL},"ffmpeg":bool(shutil.which("ffmpeg")),"storage":str(ROOT)}
@app.get("/api/models")
async def models():
    online,state=await ollama_available(); return {"required":MODEL,"ollama_online":online,"availability":state}
@app.get("/api/settings")
def settings(): return {"default_grade":5,"default_language":"English","output_directory":str(ROOT),"render_concurrency":1,"tts":"macOS say (when installed)"}
@app.post("/api/projects",status_code=201)
def create(request:ProjectInput):
    pid=str(uuid.uuid4()); stamp=now()
    with conn() as c: c.execute("INSERT INTO projects VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?)",(pid,request.topic,request.grade,request.language,request.style,request.duration,int(request.narration_enabled),"draft",None,None,None,None,stamp,stamp))
    return one(pid)
@app.get("/api/projects")
def list_projects():
    with conn() as c: rows=c.execute("SELECT * FROM projects ORDER BY created_at DESC").fetchall()
    return [project(r) for r in rows]
@app.get("/api/projects/{pid}")
def get_project(pid:str): return one(pid)
@app.delete("/api/projects/{pid}",status_code=204)
def delete(pid:str):
    one(pid)
    with conn() as c: c.execute("DELETE FROM projects WHERE id=?",(pid,))

async def pipeline(pid:str):
    p=one(pid); update(pid,status="understanding",error=None)
    request=ProjectInput(topic=p["topic"],grade=p["grade"],language=p["language"],style=p["style"],duration=p["duration"],narration_enabled=p["narration"])
    try:
        update(pid,status="writing_story"); story,source=await generate_story(request)
        update(pid,status="reviewing",story=story.model_dump_json(),source=source)
        # deterministic safety layer: schemas and supported whitelist are validated here.
        update(pid,status="planning_scenes"); scenes=[s.model_dump() for s in scenes_for(story)]
        update(pid,status="ready",scenes=json.dumps(scenes))
    except Exception as exc: update(pid,status="failed",error="Generation could not be completed. Check Ollama diagnostics and retry.")

@app.post("/api/projects/{pid}/generate")
async def generate(pid:str, tasks:BackgroundTasks): one(pid); tasks.add_task(pipeline,pid); return {"project_id":pid,"status":"queued"}
@app.get("/api/projects/{pid}/story")
def get_story(pid:str):
    p=one(pid)
    if not p["story"]: raise HTTPException(409,"Story has not been generated")
    return p["story"]
@app.put("/api/projects/{pid}/story")
def put_story(pid:str,story:Story): one(pid); update(pid,story=story.model_dump_json(),status="ready"); return story
@app.get("/api/projects/{pid}/scenes")
def get_scenes(pid:str): return one(pid)["scenes"]
@app.put("/api/projects/{pid}/scenes/{scene_id}")
def put_scene(pid:str,scene_id:str,scene:Scene):
    p=one(pid); scenes=p["scenes"]; index=next((i for i,s in enumerate(scenes) if s["scene_id"]==scene_id),None)
    if index is None: raise HTTPException(404,"Scene not found")
    scenes[index]=scene.model_dump(); update(pid,scenes=json.dumps(scenes),status="ready"); return scenes[index]
@app.get("/api/projects/{pid}/events")
async def events(pid:str):
    async def stream():
        previous=None
        while True:
            p=one(pid); state={"status":p["status"],"error":p["error"]}
            if state != previous: yield f"data: {json.dumps(state)}\n\n"; previous=state
            if p["status"] in {"ready","failed"}: break
            await asyncio.sleep(.5)
    return StreamingResponse(stream(),media_type="text/event-stream")
