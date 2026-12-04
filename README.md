# Lumina Learn AI

**Turn any topic into a story worth watching.** A local-first, grade-adaptive educational animation studio for Apple Silicon Macs.

## What is implemented
- React + TypeScript + Vite premium studio UI styled with Tailwind CSS.
- FastAPI API backed by persistent SQLite project storage.
- Grade 1–12 profiles and strict Pydantic story/scene schemas.
- Ollama integration for `qwen3:4b`; a visibly labelled deterministic draft is used only while Ollama is unavailable.
- Live SSE generation status, project history, editable API resources, supported-action whitelisting, and local-only CORS.

## Requirements (macOS)
```bash
brew install node ffmpeg ollama
ollama serve                  # in a separate terminal
ollama pull qwen3:4b
```
Python 3.11+ is recommended. Python 3.14 compatibility depends on your installed FastAPI release.

## Start
```bash
git clone <your-repository-url>
cd SloveX-hackthon
chmod +x start.sh
./start.sh
```
Open `http://127.0.0.1:5173`.

Or run separately:
```bash
python3 -m venv .venv
.venv/bin/pip install -r backend/requirements.txt
.venv/bin/uvicorn app.main:app --app-dir backend --port 8001 --reload
# The local API listens at http://127.0.0.1:8001; the Vite app at 5173 is preconfigured for it.
cd frontend && npm install && npm run dev
```

## Current limitations
This first implementation completes the persisted AI story → validated storyboard workflow. The Remotion renderer, MP4 export, and macOS `say` scene-audio integration are the next implementation slice; they are not represented as completed controls in the UI. The API deliberately falls back to a labelled local draft if Ollama/model connectivity fails rather than misrepresenting generated content.
