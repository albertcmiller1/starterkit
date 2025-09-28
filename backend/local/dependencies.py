from typing import Annotated
from fastapi import Depends, HTTPException, Header
from sqlalchemy.orm import Session
from .database import get_db


# Database dependency
DBSession = Annotated[Session, Depends(get_db)]


# Simple user ID extraction (for development)
def get_current_user_id(authorization: Annotated[str | None, Header()] = None) -> str:
    """
    Extract user ID from authorization header.
    In production, this would validate JWT tokens.
    For now, returns a default user ID for development.
    """
    # In production, decode JWT token here
    # For development, just return a default user
    return "default-user"


CurrentUserId = Annotated[str, Depends(get_current_user_id)]