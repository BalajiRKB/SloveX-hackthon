from pathlib import Path
from app.core.config import get_settings


class LocalTranscriber:
    def __init__(self) -> None:
        self._model = None
        self._error: str | None = None

    def available(self) -> bool:
        try:
            import mlx_whisper  # noqa: F401
            return True
        except ImportError:
            return False

    def transcribe(self, audio_path: Path) -> str:
        """MLX Whisper runs locally through Metal on Apple Silicon; import remains lazy."""
        try:
            import mlx_whisper
            result = mlx_whisper.transcribe(str(audio_path), path_or_hf_repo=f"mlx-community/whisper-{get_settings().whisper_model}-mlx")
            return str(result.get("text", "")).strip()
        except ImportError as exc:
            raise RuntimeError("mlx-whisper is not installed; run pip install mlx-whisper") from exc


transcriber = LocalTranscriber()
