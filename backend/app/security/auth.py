from fastapi import Header, HTTPException, status

from ..config import settings


def verify_api_token(authorization: str | None = Header(default=None)) -> str:
    """Validates Bearer token so the local inference bridge is never open."""
    if not authorization or not authorization.startswith("Bearer "):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Missing or invalid Bearer token.",
        )
    token = authorization.removeprefix("Bearer ").strip()
    if not token or token != settings.backend_api_token:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Unauthorized backend token.",
        )
    return token
