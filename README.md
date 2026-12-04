# Namma Guide AI

Local-first Tamil/English Android voice guidance for elderly users. It reads accessible controls, highlights a verified real control, and speaks the next manual action. **It never taps controls, sends messages, books rides, or makes payments.**

## Status
A working foundation is included: FastAPI intent/guidance API, MLX Whisper integration point, Ollama health check, Android Compose UI, accessibility tree extraction, and a non-touch-blocking overlay. Physical-device testing is still required.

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

Set the Android backend URL and token using `buildConfigField` values in `android-app/app/build.gradle.kts` for your trusted development Wi-Fi. Do not ship cleartext HTTP or the development token.

See [docs/SETUP.md](docs/SETUP.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), and [docs/DEMO.md](docs/DEMO.md).
