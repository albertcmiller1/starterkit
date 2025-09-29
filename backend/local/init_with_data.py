#!/usr/bin/env python3
"""
Initialization script that creates tables and loads initial data including FPA data.
This script can be run to set up the database with sample data.
"""
import os
import sys
import time
from sqlalchemy import create_engine, text
from sqlalchemy.exc import OperationalError

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from local.database import SessionLocal
from src.database.base import Base
from src.database.models import FPATransactionModel, FPAMonthlyModel
from local.config import settings
from local.load_fpa_data import load_fpa_data
from local.load_fpa_monthly_data import load_fpa_monthly_data


def wait_for_db(max_retries=30, delay=1):
    """Wait for database to be ready"""
    engine = create_engine(settings.database_url)
    
    for attempt in range(max_retries):
        try:
            with engine.connect() as conn:
                conn.execute(text("SELECT 1"))
            print("Database is ready!")
            return True
        except OperationalError:
            print(f"Database not ready (attempt {attempt + 1}/{max_retries}), waiting {delay}s...")
            time.sleep(delay)
    
    print("Database failed to become ready")
    return False


def init_database():
    """Initialize database with tables and data"""
    print("Initializing database...")
    
    # Wait for database to be ready
    if not wait_for_db():
        sys.exit(1)
    
    # Create engine
    engine = create_engine(settings.database_url)
    
    # Create all tables
    print("Creating database tables...")
    Base.metadata.create_all(bind=engine)
    print("Database tables created successfully")
    
    # Load FPA transaction data
    print("Loading FPA transaction data...")
    try:
        load_fpa_data()
        print("FPA transaction data loaded successfully")
    except Exception as e:
        print(f"Error loading FPA transaction data: {e}")
        # Don't exit on FPA data loading error, as the app can still function
    
    # Load FPA monthly data
    print("Loading FPA monthly aggregated data...")
    try:
        load_fpa_monthly_data()
        print("FPA monthly data loaded successfully")
    except Exception as e:
        print(f"Error loading FPA monthly data: {e}")
        # Don't exit on FPA monthly data loading error, as the app can still function
    
    print("Database initialization complete!")


if __name__ == "__main__":
    init_database()