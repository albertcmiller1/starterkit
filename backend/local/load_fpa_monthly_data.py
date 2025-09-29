#!/usr/bin/env python3
"""
Script to load FPA monthly aggregated data from CSV into PostgreSQL database.
Transforms wide format (monthly columns) into long format for database storage.
"""
import csv
import os
import sys
import re
from datetime import datetime, date
from decimal import Decimal

from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

sys.path.append(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from src.database.models import FPAMonthlyModel
from src.database.base import Base
from local.config import settings


def parse_currency(value_str):
    """Parse currency string like '$553,033' to Decimal"""
    if not value_str or value_str.strip() == '':
        return Decimal('0.00')
    
    # Remove $ and spaces, replace commas
    cleaned = value_str.strip().replace('$', '').replace(',', '').replace(' ', '')
    
    # Handle negative values in parentheses like '(1,234)'
    if cleaned.startswith('(') and cleaned.endswith(')'):
        cleaned = '-' + cleaned[1:-1]
    
    try:
        return Decimal(cleaned)
    except:
        print(f"Warning: Could not parse currency value: {value_str}")
        return Decimal('0.00')


def parse_month_year(month_str):
    """Parse month string like 'Oct-22' to first day of month date"""
    try:
        # Parse month-year format like "Oct-22"
        month_year = datetime.strptime(month_str, '%b-%y')
        # Return first day of the month
        return date(month_year.year, month_year.month, 1)
    except ValueError:
        print(f"Warning: Could not parse month: {month_str}")
        return None


def load_fpa_monthly_data():
    """Load FPA monthly data from CSV file into database."""
    
    # Create database engine
    engine = create_engine(settings.database_url)
    
    # Create tables if they don't exist
    Base.metadata.create_all(bind=engine)
    
    # Create session
    SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    session = SessionLocal()
    
    try:
        # Clear existing monthly FPA data
        session.query(FPAMonthlyModel).delete()
        session.commit()
        
        # CSV file path (relative to the app root)
        csv_path = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "data", "fake_fpa_lemonade3.csv")
        
        if not os.path.exists(csv_path):
            print(f"CSV file not found: {csv_path}")
            return
        
        records_loaded = 0
        
        with open(csv_path, 'r', encoding='utf-8-sig') as csvfile:
            reader = csv.DictReader(csvfile)
            
            # Get all column names except the first one (Account)
            fieldnames = reader.fieldnames
            account_column = fieldnames[0]  # Should be 'Account'
            month_columns = fieldnames[1:]  # All the month columns
            
            for row in reader:
                try:
                    account_name = row[account_column].strip()
                    
                    if not account_name:
                        continue
                    
                    # Process each month column
                    for month_col in month_columns:
                        period_date = parse_month_year(month_col)
                        if period_date is None:
                            continue
                        
                        amount = parse_currency(row[month_col])
                        
                        # Skip zero amounts to reduce noise
                        if amount == 0:
                            continue
                        
                        # Create monthly record
                        monthly_record = FPAMonthlyModel(
                            account_name=account_name,
                            period=period_date,
                            amount=amount
                        )
                        
                        session.add(monthly_record)
                        records_loaded += 1
                        
                        if records_loaded % 100 == 0:
                            print(f"Loaded {records_loaded} monthly records...")
                            session.commit()
                
                except Exception as e:
                    print(f"Error processing account '{account_name}': {e}")
                    continue
        
        # Final commit
        session.commit()
        print(f"Successfully loaded {records_loaded} FPA monthly records into database")
        
    except Exception as e:
        print(f"Error loading FPA monthly data: {e}")
        session.rollback()
        raise
    
    finally:
        session.close()


if __name__ == "__main__":
    load_fpa_monthly_data()