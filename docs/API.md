# API

All endpoints require `X-Namma-Token`.

- `GET /health`: reports Ollama and MLX Whisper availability.
- `POST /api/v1/transcribe`: multipart `audio` field; returns `transcript`.
- `POST /api/v1/intent`: `{ "transcript": "..." }`.
- `POST /api/v1/session/start`: `{ "workflow": "CONTACTS", "transcript": "..." }`.
- `POST /api/v1/guidance`: session ID plus the filtered current screen snapshot.
- `POST /api/v1/session/stop?session_id=...`: clears session state.

Guidance responses carry only a current temporary `target_element_id`, never coordinates. Clients must reject IDs absent or hidden in their current snapshot.
