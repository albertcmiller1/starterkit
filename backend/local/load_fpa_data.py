#!/usr/bin/env python3
"""
Script to load FPA sample data from CSV into PostgreSQL database.
"""
import csv
import os
import sys
from datetime import datetime
from decimal import Decimal

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from src.database.models import FPATransactionModel
from src.database.base import Base
from local.config import settings


def load_fpa_data():
    """Load FPA data from CSV file into database."""
    
    # Create database engine
    engine = create_engine(settings.database_url)
    
    # Create tables if they don't exist
    Base.metadata.create_all(bind=engine)
    
    # Create session
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    session = SessionLocal()
    
    try:
        # Clear existing FPA data
        session.query(FPATransactionModel).delete()
        session.commit()
        
        # CSV file path (relative to the app root)
        csv_path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "fake_fpa_lemonade2.csv")
        
        if not os.path.exists(csv_path):
            print(f"CSV file not found: {csv_path}")
            return
        
        records_loaded = 0
        
        with open(csv_path, 'r', encoding='utf-8-sig') as csvfile:
            reader = csv.DictReader(csvfile)
            
            for row in reader:
                try:
                    # Parse posted date (includes time, extract date only)
                    posted_date = datetime.strptime(row['posted date'], '%Y-%m-%d %H:%M:%S').date()
                    
                    # Create FPA record
                    fpa_record = FPATransactionModel(
                        gl_code=row['GL code'],
                        gl_account_name=row['GL account name'],
                        posted_date=posted_date,
                        document=row['document'] if row['document'].strip() else None,
                        memo_description=row['memo/description'] if row['memo/description'].strip() else None,
                        department=row['department'],
                        vendor_name=row['vendor name'] if row['vendor name'].strip() else None,
                        vendor_id=row['vendor ID'] if row['vendor ID'].strip() else None,
                        journal_type=row['journal type'],
                        debit_amount=Decimal(row['debit amount']),
                        credit_amount=Decimal(row['credit amount']),
                        amount=Decimal(row['Amount']),
                        eomonth=row['EOMONTH'] if row['EOMONTH'].strip() else None
                    )
                    
                    session.add(fpa_record)
                    records_loaded += 1
                    
                    if records_loaded % 100 == 0:
                        print(f"Loaded {records_loaded} records...")
                        session.commit()
                
                except Exception as e:
                    print(f"Error processing row: {row}")
                    print(f"Error: {e}")
                    continue
        
        # Final commit
        session.commit()
        print(f"Successfully loaded {records_loaded} FPA records into database")
        
    except Exception as e:
        print(f"Error loading FPA data: {e}")
        session.rollback()
        raise
    
    finally:
        session.close()


if __name__ == "__main__":
    load_fpa_data()