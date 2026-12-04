# Namma Guide AI

Local-first Tamil/English Android voice guidance for elderly users. It reads accessible controls, highlights a verified real control, and speaks the next manual action. **It never taps controls, sends messages, books rides, or makes payments.**

## Status
The primary mobile client is now **Flutter** in [`flutter-app/`](flutter-app/). It provides the elder-friendly UI, voice recording, local backend settings, API client, Tamil TTS, and workflow state. Its Android Kotlin host implements the platform-only accessibility service, hierarchy extraction, event stream, and non-touch-blocking overlay. The earlier Compose proof of concept remains in `android-app/` as a reference. Physical-device testing is still required.

## Quick start
```bash
cd backend
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
pip install mlx-whisper # Apple Silicon local speech engine
cp .env.example .env
ollama pull qwen3.5:4b
uvicorn main:app --host 0.0.0.0 --port 8000
pytest -q
```

Run the Flutter client with `cd flutter-app && flutter run`. Configure the backend URL and token from **Local server settings** in the app for your trusted development Wi-Fi. Do not ship cleartext HTTP or the development token.

See [docs/SETUP.md](docs/SETUP.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), and [docs/DEMO.md](docs/DEMO.md).
