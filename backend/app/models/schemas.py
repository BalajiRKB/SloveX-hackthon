from enum import Enum
from typing import Literal
from pydantic import BaseModel, Field, field_validator


class Workflow(str, Enum):
    CONTACTS = "CONTACTS"
    WHATSAPP = "WHATSAPP"
    RAPIDO = "RAPIDO"
    UNKNOWN = "UNKNOWN"


class Rect(BaseModel):
    left: int
    top: int
    right: int
    bottom: int


class UiElement(BaseModel):
    id: str = Field(pattern=r"^element_[A-Za-z0-9_-]+$")
    text: str = Field(default="", max_length=200)
    content_description: str = Field(default="", max_length=200)
    resource_id: str = Field(default="", max_length=200)
    class_name: str = Field(default="", max_length=200)
    bounds: Rect
    clickable: bool = False
    visible: bool = True
    editable: bool = False

    @field_validator("text", "content_description", "resource_id")
    @classmethod
    def strip_value(cls, value: str) -> str:
        return value.strip()


class ScreenSnapshot(BaseModel):
    package_name: str = Field(min_length=1, max_length=200)
    screen_signature: str = Field(min_length=1, max_length=128)
    elements: list[UiElement] = Field(max_length=80)


class IntentRequest(BaseModel):
    transcript: str = Field(min_length=1, max_length=500)


class IntentResponse(BaseModel):
    workflow: Workflow
    display_name: str
    confidence: float = Field(ge=0, le=1)
    instruction_tamil: str
    instruction_english: str


class SessionStartRequest(BaseModel):
    workflow: Workflow
    transcript: str = Field(max_length=500)


class SessionResponse(BaseModel):
    session_id: str
    workflow: Workflow
    status: str


class GuidanceRequest(BaseModel):
    session_id: str
    snapshot: ScreenSnapshot


class GuidanceResponse(BaseModel):
    status: Literal["GUIDE", "WAIT", "COMPLETED", "SAFE_FALLBACK"]
    target_element_id: str | None = None
    instruction_tamil: str
    instruction_english: str
    confidence: float = Field(ge=0, le=1)
    requires_user_confirmation: bool = False


class HealthResponse(BaseModel):
    status: str
    ollama_available: bool
    whisper_available: bool
    model: str


class ErrorResponse(BaseModel):
    detail: str
