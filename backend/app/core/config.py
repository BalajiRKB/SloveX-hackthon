from functools import lru_cache
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", env_prefix="NAMMA_", extra="ignore")
    api_token: str = "development-token-change-me"
    ollama_url: str = "http://127.0.0.1:11434"
    ollama_model: str = "qwen3.5:4b"
    whisper_model: str = "small"
    cors_origins: str = "http://localhost"
    request_timeout_seconds: float = 25.0


@lru_cache
def get_settings() -> Settings:
    return Settings()
