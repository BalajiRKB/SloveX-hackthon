"""Safe local generation pipeline. LLM output is data and is always schema-validated."""
from __future__ import annotations
import json, re
from dataclasses import dataclass
from typing import Literal
import httpx
from pydantic import BaseModel, Field, field_validator

MODEL = "qwen3:4b"
ACTIONS = {"bounce", "float", "enter", "fade", "move", "reveal", "flow", "zoom", "pulse"}
BACKGROUNDS = {"garden", "sky", "laboratory", "diagram", "space", "ocean", "classroom"}

@dataclass(frozen=True)
class GradeProfile:
    band: str; voice: str; detail: str; visual: str; words_per_minute: int

def grade_profile(grade: int) -> GradeProfile:
    if not 1 <= grade <= 12: raise ValueError("Grade must be between 1 and 12")
    if grade <= 3: return GradeProfile("early learner", "short, warm sentences", "introduce only essential ideas", "friendly characters and metaphors", 105)
    if grade <= 6: return GradeProfile("developing learner", "clear everyday language", "name processes and keywords", "process diagrams with examples", 120)
    if grade <= 9: return GradeProfile("middle school", "precise explanatory language", "cause, effect and simple formulas", "labeled scientific diagrams", 135)
    return GradeProfile("advanced learner", "technical but readable language", "mechanisms, systems and equations", "detailed diagrams and flows", 145)

class ProjectInput(BaseModel):
    topic: str = Field(min_length=3, max_length=180)
    grade: int = Field(ge=1, le=12)
    language: Literal["English", "Tamil", "Tamil + English"] = "English"
    style: Literal["friendly_cartoon", "educational_explainer", "scientific_diagram"] = "friendly_cartoon"
    duration: Literal[30, 60, 90] = 60
    narration_enabled: bool = True
    @field_validator("topic")
    @classmethod
    def clean_topic(cls, value: str) -> str:
        value = re.sub(r"\s+", " ", value).strip()
        if not value or any(c in value for c in "<>\\"):
            raise ValueError("Use a clear topic without file paths or markup")
        return value

class Character(BaseModel):
    id: str = Field(pattern=r"^[a-z][a-z0-9_]{1,30}$")
    name: str = Field(min_length=1, max_length=50)
    type: str = Field(min_length=1, max_length=40)
    personality: str = Field(min_length=1, max_length=100)
class Story(BaseModel):
    topic: str; grade: int; language: str; title: str
    learning_objectives: list[str] = Field(min_length=2, max_length=5)
    story_style: str; characters: list[Character] = []
    story_summary: str; narrative: str; key_concepts: list[str] = Field(min_length=2)
    estimated_duration_seconds: int = Field(ge=10, le=120)
class Action(BaseModel):
    target: str = Field(min_length=1, max_length=40)
    type: str
    start_seconds: float = Field(ge=0, le=120)
    duration_seconds: float = Field(gt=0, le=30)
    @field_validator("type")
    @classmethod
    def action_is_supported(cls, value: str) -> str:
        return value if value in ACTIONS else "fade"
class Scene(BaseModel):
    scene_id: str = Field(pattern=r"^scene_\d{2}$")
    title: str; duration_seconds: float = Field(gt=1, le=45)
    background: str; narration: str; labels: list[str] = Field(default_factory=list, max_length=5)
    actions: list[Action] = Field(default_factory=list, max_length=10)
    @field_validator("background")
    @classmethod
    def valid_background(cls, value: str) -> str: return value if value in BACKGROUNDS else "diagram"

async def ollama_available() -> tuple[bool, str]:
    try:
        async with httpx.AsyncClient(timeout=3) as client:
            response = await client.get("http://127.0.0.1:11434/api/tags")
            names = [m.get("name", "") for m in response.json().get("models", [])]
        return True, "ready" if any(n.startswith("qwen3:4b") for n in names) else "model_missing"
    except httpx.HTTPError: return False, "offline"

def fallback_story(request: ProjectInput) -> Story:
    """Explicit deterministic fallback: usable only when Ollama is unavailable."""
    p = grade_profile(request.grade)
    advanced = request.grade >= 10
    title = f"{request.topic}: a guided visual lesson"
    narrative = (f"Let us explore {request.topic}. First we identify the important parts. "
                 f"Then we follow how they work together. Finally, we review the key idea.")
    if "photosynth" in request.topic.lower():
        narrative = ("Plants make sugar in photosynthesis using light energy, water, and carbon dioxide; oxygen is released. " if not advanced else
          "In chloroplasts, chlorophyll absorbs light. Light-dependent reactions split water, producing oxygen, ATP, and NADPH; the Calvin cycle fixes carbon dioxide into carbohydrate. ") + "This process stores light energy in chemical bonds."
    return Story(topic=request.topic, grade=request.grade, language=request.language, title=title,
      learning_objectives=[f"Describe the main idea behind {request.topic}", "Identify the inputs, changes, and outcome"], story_style=request.style,
      characters=[Character(id="guide", name="Lumi", type="guide", personality="curious and encouraging")] if request.grade <= 3 else [],
      story_summary=f"A {p.band} lesson with {p.detail}.", narrative=narrative,
      key_concepts=[request.topic, "inputs", "process", "outcome"], estimated_duration_seconds=request.duration)

def scenes_for(story: Story) -> list[Scene]:
    sentences = [s.strip() for s in re.split(r"(?<=[.!?])\s+", story.narrative) if s.strip()] or [story.narrative]
    count = min(5, max(3, len(sentences)))
    chunks = [sentences[i::count] for i in range(count)]
    total_words = sum(len(" ".join(c).split()) for c in chunks) or 1
    result=[]
    for i, chunk in enumerate(chunks):
        text=" ".join(chunk)
        seconds=max(4, round(story.estimated_duration_seconds * len(text.split()) / total_words, 1))
        background = "garden" if story.grade <= 3 else ("laboratory" if story.grade >= 10 else "diagram")
        result.append(Scene(scene_id=f"scene_{i+1:02}", title=["A curious question", "The key parts", "How it works", "Watch the change", "Remember this"][i], duration_seconds=seconds, background=background, narration=text, labels=story.key_concepts[:3], actions=[Action(target="focus", type=["enter","flow","pulse","zoom","reveal"][i], start_seconds=.3, duration_seconds=min(2.5,seconds-0.2))]))
    return result

async def generate_story(request: ProjectInput) -> tuple[Story, str]:
    # A production call asks Ollama for JSON matching Story. Fallback remains visibly identified.
    ready, state = await ollama_available()
    if not ready or state != "ready": return fallback_story(request), "fallback"
    schema = Story.model_json_schema()
    prompt = f"Create factually cautious educational JSON only. Topic={request.topic!r}; grade={request.grade}; profile={grade_profile(request.grade)}; language={request.language}; duration={request.duration}s. Do not claim curriculum alignment."
    try:
        async with httpx.AsyncClient(timeout=150) as client:
            r=await client.post("http://127.0.0.1:11434/api/generate", json={"model":MODEL,"prompt":prompt,"format":schema,"stream":False,"options":{"temperature":0.35,"num_ctx":4096}})
            return Story.model_validate_json(r.json()["response"]), "ollama"
    except (httpx.HTTPError, KeyError, ValueError): return fallback_story(request), "fallback"
