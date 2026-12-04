import asyncio
import httpx
from app.core.config import get_settings


class OllamaClient:
    """Optional local reasoning client. Deterministic matching remains the safe first choice."""
    def __init__(self) -> None:
        self._lock = asyncio.Lock()

    async def available(self) -> bool:
        try:
            async with httpx.AsyncClient(timeout=2) as client:
                response = await client.get(f"{get_settings().ollama_url}/api/tags")
                return response.is_success
        except httpx.HTTPError:
            return False

    async def complete_json(self, prompt: str) -> str | None:
        settings = get_settings()
        payload = {"model": settings.ollama_model, "prompt": prompt, "stream": False, "format": "json"}
        try:
            async with self._lock, httpx.AsyncClient(timeout=settings.request_timeout_seconds) as client:
                response = await client.post(f"{settings.ollama_url}/api/generate", json=payload)
                response.raise_for_status()
                return response.json().get("response")
        except (httpx.HTTPError, ValueError):
            return None


ollama = OllamaClient()
