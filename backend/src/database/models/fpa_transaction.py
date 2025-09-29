from sqlalchemy import Column, String, DateTime, Text, Numeric, Date
from sqlalchemy.sql import func
from datetime import datetime
import uuid
from ..base import Base


class FPATransactionModel(Base):
    __tablename__ = "fpa_transactions"
    
    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    gl_code = Column(String(20), nullable=False)
    gl_account_name = Column(String(200), nullable=False)
    posted_date = Column(Date, nullable=False)
    document = Column(String(50), nullable=True)
    memo_description = Column(Text, nullable=True)
    department = Column(String(100), nullable=False)
    vendor_name = Column(String(200), nullable=True)
    vendor_id = Column(String(20), nullable=True)
    journal_type = Column(String(50), nullable=False)
    debit_amount = Column(Numeric(12, 2), nullable=False, default=0.0)
    credit_amount = Column(Numeric(12, 2), nullable=False, default=0.0)
    amount = Column(Numeric(12, 2), nullable=False, default=0.0)
    eomonth = Column(String(20), nullable=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now(), nullable=False)
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False)