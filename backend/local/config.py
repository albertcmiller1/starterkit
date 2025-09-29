from pydantic_settings import BaseSettings
from typing import Optional
import json
import os


class Settings(BaseSettings):
    # Database
    database_url: str = "postgresql://todouser:todopass@postgres:5432/tododb"
    
    # API Settings
    api_title: str = "FPA API"
    api_version: str = "1.0.0"
    api_prefix: str = "/api/v1"
    
    # CORS
    cors_origins: list[str] = json.loads(os.getenv('CORS_ORIGINS', '["http://localhost:3000", "http://localhost:3001", "http://frontend:80"]'))
    
    # Auth (for future use)
    secret_key: str = "your-secret-key-change-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    
    # Environment
    environment: str = "development"
    debug: bool = True
    
    class Config:
        env_file = ".env"
        case_sensitive = False


settings = Settings()