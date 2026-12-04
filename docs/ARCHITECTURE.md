# Architecture

Android records voice and submits it to FastAPI over a trusted LAN. MLX Whisper transcribes locally on Apple Silicon. The backend classifies a workflow, creates a short-lived session, and evaluates filtered accessibility snapshots. Deterministic label/resource matching runs before optional Ollama reasoning. The Android service assigns temporary element IDs per snapshot, validates returned IDs against the current visible screen, then draws a `TYPE_ACCESSIBILITY_OVERLAY` with `FLAG_NOT_TOUCHABLE`.

The backend never receives coordinates as an instruction source: it may only return an ID supplied in the current snapshot. Password/PIN/OTP/payment controls are excluded. Android never invokes accessibility click actions.
