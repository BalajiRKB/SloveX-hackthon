from fastapi import Header, HTTPException, status
from .config import get_settings


async def require_api_token(x_namma_token: str | None = Header(default=None)) -> None:
    if x_namma_token != get_settings().api_token:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Invalid API token")
