from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from typing import List, Optional
from datetime import date
import sys
import os
sys.path.append(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from ..database import get_db
from src.database.models import FPATransactionModel
from src.models.fpa_transaction import FPATransaction, FPATransactionCreate

router = APIRouter(prefix="/fpa", tags=["FPA Records"])


@router.get("/", response_model=List[FPATransaction])
def get_fpa_records(
    skip: int = Query(0, ge=0),
    limit: int = Query(100, ge=1, le=1000),
    gl_account: Optional[str] = None,
    department: Optional[str] = None,
    vendor_id: Optional[str] = None,
    start_date: Optional[date] = None,
    end_date: Optional[date] = None,
    db: Session = Depends(get_db)
):
    """Get FPA records with optional filtering"""
    query = db.query(FPATransactionModel)
    
    if gl_account:
        query = query.filter(FPATransactionModel.gl_account_name == gl_account)
    if department:
        query = query.filter(FPATransactionModel.department == department)
    if vendor_id:
        query = query.filter(FPATransactionModel.vendor_id == vendor_id)
    if start_date:
        query = query.filter(FPATransactionModel.posted_date >= start_date)
    if end_date:
        query = query.filter(FPATransactionModel.posted_date <= end_date)
    
    records = query.offset(skip).limit(limit).all()
    return records


@router.get("/{record_id}", response_model=FPATransaction)
def get_fpa_record(record_id: str, db: Session = Depends(get_db)):
    """Get a specific FPA record by ID"""
    record = db.query(FPATransactionModel).filter(FPATransactionModel.id == record_id).first()
    if not record:
        raise HTTPException(status_code=404, detail="FPA record not found")
    return record


@router.get("/stats/summary")
def get_fpa_summary(db: Session = Depends(get_db)):
    """Get summary statistics for FPA records"""
    from sqlalchemy import func
    
    stats = db.query(
        func.count(FPATransactionModel.id).label('total_records'),
        func.sum(FPATransactionModel.debit_amount).label('total_debits'),
        func.sum(FPATransactionModel.credit_amount).label('total_credits'),
        func.count(func.distinct(FPATransactionModel.gl_code)).label('unique_gl_codes'),
        func.count(func.distinct(FPATransactionModel.department)).label('unique_departments'),
        func.count(func.distinct(FPATransactionModel.vendor_id)).label('unique_vendors')
    ).first()
    
    return {
        "total_records": stats.total_records or 0,
        "total_debits": float(stats.total_debits or 0),
        "total_credits": float(stats.total_credits or 0),
        "net_amount": float((stats.total_credits or 0) - (stats.total_debits or 0)),
        "unique_gl_codes": stats.unique_gl_codes or 0,
        "unique_departments": stats.unique_departments or 0,
        "unique_vendors": stats.unique_vendors or 0
    }


@router.get("/stats/category-summary")
def get_fpa_category_summary(db: Session = Depends(get_db)):
    """Get FPA transactions aggregated by category (Revenue, COGS, OPEX)"""
    from sqlalchemy import func, and_, extract
    from collections import defaultdict
    
    # Query all transactions with relevant fields
    transactions = db.query(
        FPATransactionModel.gl_code,
        FPATransactionModel.gl_account_name,
        FPATransactionModel.amount,
        FPATransactionModel.posted_date
    ).all()
    
    # Initialize category data
    categories = {
        "revenue": {"total": 0, "accounts": defaultdict(float), "monthly": defaultdict(float)},
        "cogs": {"total": 0, "accounts": defaultdict(float), "monthly": defaultdict(float)},
        "opex": {"total": 0, "accounts": defaultdict(float), "monthly": defaultdict(float)}
    }
    
    # Categorize transactions based on GL code ranges
    for transaction in transactions:
        gl_code = int(transaction.gl_code)
        amount = float(transaction.amount)
        month_key = transaction.posted_date.strftime('%Y-%m')
        account_name = transaction.gl_account_name
        
        # Determine category
        if 4000 <= gl_code <= 4999:  # Revenue
            category = "revenue"
        elif 5000 <= gl_code <= 5999:  # COGS
            category = "cogs"
        elif 6000 <= gl_code <= 6999:  # OPEX
            category = "opex"
        else:
            continue  # Skip unknown categories
        
        # Aggregate data
        categories[category]["total"] += amount
        categories[category]["accounts"][account_name] += amount
        categories[category]["monthly"][month_key] += amount
    
    # Convert defaultdicts to regular dicts and sort
    for category in categories:
        categories[category]["accounts"] = dict(sorted(
            categories[category]["accounts"].items(),
            key=lambda x: x[1],
            reverse=True
        ))
        categories[category]["monthly"] = dict(sorted(
            categories[category]["monthly"].items()
        ))
    
    # Calculate financial metrics
    revenue_total = categories["revenue"]["total"]
    cogs_total = categories["cogs"]["total"]
    opex_total = categories["opex"]["total"]
    
    return {
        "categories": categories,
        "metrics": {
            "revenue": revenue_total,
            "cogs": cogs_total,
            "opex": opex_total,
            "gross_profit": revenue_total - cogs_total,
            "operating_income": revenue_total - cogs_total - opex_total,
            "gross_margin": (revenue_total - cogs_total) / revenue_total * 100 if revenue_total > 0 else 0,
            "operating_margin": (revenue_total - cogs_total - opex_total) / revenue_total * 100 if revenue_total > 0 else 0
        }
    }