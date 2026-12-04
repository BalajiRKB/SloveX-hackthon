# Setup

## MacBook Air M-series
1. Install Python 3.11+, Ollama, Android Studio, and Xcode command-line tools.
2. Run `ollama pull qwen3.5:4b`.
3. Create `backend/.env` from `.env.example`, replacing the token with a long random value.
4. Install backend dependencies and `mlx-whisper`; start Uvicorn with `--host 0.0.0.0`.
5. Find the Mac LAN address with `ipconfig getifaddr en0` and set `BACKEND_URL` to `http://<IP>:8000` in the Android BuildConfig for development.
6. Use the same token in Android BuildConfig. Ensure phone and Mac use the same trusted Wi-Fi.

## Android
Open the repository root in Android Studio, sync Gradle, install on a real device, grant microphone permission, and explicitly enable Namma Guide AI in Android Accessibility settings. Android Studio/device validation has not been performed in this repository environment.

Production requires HTTPS, a secure token store, certificate pinning where appropriate, and no cleartext traffic.
