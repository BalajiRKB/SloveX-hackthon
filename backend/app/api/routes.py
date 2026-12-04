import logging
import tempfile
from pathlib import Path
from fastapi import APIRouter, Depends, File, HTTPException, UploadFile
from app.ai.ollama import ollama
from app.core.config import get_settings
from app.core.security import require_api_token
from app.models.schemas import (GuidanceRequest, GuidanceResponse, HealthResponse, IntentRequest, IntentResponse, SessionResponse, SessionStartRequest)
from app.services.sessions import sessions
from app.speech.transcriber import transcriber
from app.workflows.guidance import next_guidance
from app.workflows.intent import detect_intent

log = logging.getLogger(__name__)
router = APIRouter(dependencies=[Depends(require_api_token)])


@router.get("/health", response_model=HealthResponse)
async def health() -> HealthResponse:
    return HealthResponse(status="ok", ollama_available=await ollama.available(), whisper_available=transcriber.available(), model=get_settings().ollama_model)


@router.post("/api/v1/transcribe")
async def transcribe(audio: UploadFile = File(...)) -> dict[str, str]:
    if not (audio.content_type or "").startswith("audio/"):
        raise HTTPException(415, "Audio file required")
    suffix = Path(audio.filename or "audio.m4a").suffix or ".m4a"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as temp:
        path = Path(temp.name)
        temp.write(await audio.read())
    try:
        text = transcriber.transcribe(path)
        return {"transcript": text}
    except RuntimeError as exc:
        raise HTTPException(503, str(exc)) from exc
    finally:
        path.unlink(missing_ok=True)


@router.post("/api/v1/intent", response_model=IntentResponse)
async def intent(request: IntentRequest) -> IntentResponse:
    return detect_intent(request.transcript)


@router.post("/api/v1/session/start", response_model=SessionResponse)
async def start_session(request: SessionStartRequest) -> SessionResponse:
    if request.workflow.value == "UNKNOWN":
        raise HTTPException(400, "Cannot start an unknown workflow")
    session_id = sessions.start(request.workflow, request.transcript)
    return SessionResponse(session_id=session_id, workflow=request.workflow, status="STARTED")


@router.post("/api/v1/guidance", response_model=GuidanceResponse)
async def guidance(request: GuidanceRequest) -> GuidanceResponse:
    session = sessions.get(request.session_id)
    if not session:
        raise HTTPException(404, "Guidance session not found")
    return await next_guidance(session.workflow, session.transcript, request.snapshot)


@router.post("/api/v1/session/stop")
async def stop_session(session_id: str) -> dict[str, str]:
    sessions.stop(session_id)
    return {"status": "STOPPED"}
