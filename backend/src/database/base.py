from sqlalchemy import create_engine
from sqlalchemy.ext.declarative import declarative_base
import os

# For now, we'll use environment variables directly
# This allows the models to work independently of the local config
DATABASE_URL = os.getenv(
    "DATABASE_URL", 
    "postgresql://todouser:todopass@postgres:5432/tododb"
)

engine = create_engine(
    DATABASE_URL,
    pool_pre_ping=True,
    pool_size=10,
    max_overflow=20
)

Base = declarative_base()