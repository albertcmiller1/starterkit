from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import date
import sys
import os
sys.path.append(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from ..database import get_db
from src.database.models import FPAMonthlyModel

router = APIRouter(prefix="/fpa-monthly", tags=["FPA Monthly Records"])


@router.get("/")
def get_fpa_monthly_records(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    account_name: Optional[str] = None,
    start_date: Optional[date] = None,
    end_date: Optional[date] = None,
    db: Session = Depends(get_db)
):
    """Get FPA monthly records with optional filtering"""
    query = db.query(FPAMonthlyModel)
    
    if account_name:
        query = query.filter(FPAMonthlyModel.account_name.ilike(f"%{account_name}%"))
    if start_date:
        query = query.filter(FPAMonthlyModel.period >= start_date)
    if end_date:
        query = query.filter(FPAMonthlyModel.period <= end_date)
    
    records = query.order_by(FPAMonthlyModel.period.desc(), FPAMonthlyModel.account_name).offset(skip).limit(limit).all()
    return records


@router.get("/pivot")
def get_fpa_monthly_pivot(db: Session = Depends(get_db)):
    """Get FPA monthly data in pivot table format (accounts as rows, months as columns)"""
    from collections import defaultdict
    from datetime import datetime
    
    # Get all monthly records
    records = db.query(FPAMonthlyModel).order_by(FPAMonthlyModel.account_name, FPAMonthlyModel.period).all()
    
    # Group data by account
    pivot_data = defaultdict(dict)
    periods = set()
    
    for record in records:
        account = record.account_name
        period_str = record.period.strftime('%b-%y')  # Format like "Oct-22"
        amount = float(record.amount)
        
        pivot_data[account][period_str] = amount
        periods.add(period_str)
    
    # Sort periods chronologically
    sorted_periods = sorted(list(periods), key=lambda x: datetime.strptime(x, '%b-%y'))
    
    # Convert to list format for frontend
    result = {
        "accounts": [],
        "periods": sorted_periods,
        "data": []
    }
    
    for account in sorted(pivot_data.keys()):
        account_data = {
            "account_name": account,
            "amounts": []
        }
        
        for period in sorted_periods:
            amount = pivot_data[account].get(period, 0.0)
            account_data["amounts"].append(amount)
        
        result["data"].append(account_data)
    
    return result


@router.get("/{record_id}")
def get_fpa_monthly_record(record_id: str, db: Session = Depends(get_db)):
    """Get a specific FPA monthly record by ID"""
    record = db.query(FPAMonthlyModel).filter(FPAMonthlyModel.id == record_id).first()
    if not record:
        raise HTTPException(status_code=404, detail="FPA monthly record not found")
    return record


@router.get("/stats/summary")
def get_fpa_monthly_summary(db: Session = Depends(get_db)):
    """Get summary statistics for FPA monthly records"""
    from sqlalchemy import func
    
    stats = db.query(
        func.count(FPAMonthlyModel.id).label('total_records'),
        func.sum(FPAMonthlyModel.amount).label('total_amount'),
        func.avg(FPAMonthlyModel.amount).label('average_amount'),
        func.count(func.distinct(FPAMonthlyModel.account_name)).label('unique_accounts'),
        func.count(func.distinct(FPAMonthlyModel.period)).label('unique_periods'),
        func.min(FPAMonthlyModel.period).label('earliest_period'),
        func.max(FPAMonthlyModel.period).label('latest_period')
    ).first()
    
    return {
        "total_records": stats.total_records or 0,
        "total_amount": float(stats.total_amount or 0),
        "average_amount": float(stats.average_amount or 0),
        "unique_accounts": stats.unique_accounts or 0,
        "unique_periods": stats.unique_periods or 0,
        "earliest_period": stats.earliest_period.isoformat() if stats.earliest_period else None,
        "latest_period": stats.latest_period.isoformat() if stats.latest_period else None
    }