from dataclasses import dataclass
from uuid import uuid4
from app.models.schemas import Workflow


@dataclass
class Session:
    workflow: Workflow
    transcript: str


class SessionStore:
    def __init__(self) -> None:
        self._sessions: dict[str, Session] = {}

    def start(self, workflow: Workflow, transcript: str) -> str:
        session_id = str(uuid4())
        self._sessions[session_id] = Session(workflow, transcript)
        return session_id

    def get(self, session_id: str) -> Session | None:
        return self._sessions.get(session_id)

    def stop(self, session_id: str) -> bool:
        return self._sessions.pop(session_id, None) is not None


sessions = SessionStore()
