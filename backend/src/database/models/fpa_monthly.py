from sqlalchemy import Column, String, DateTime, Numeric, Date
from sqlalchemy.sql import func
from datetime import datetime
import uuid
from ..base import Base


class FPAMonthlyModel(Base):
    __tablename__ = "fpa_monthly"
    
    id = Column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    account_name = Column(String(200), nullable=False)
    period = Column(Date, nullable=False, comment="First day of the month for this period")
    amount = Column(Numeric(12, 2), nullable=False)
    created_at = Column(DateTime(timezone=True), server_default=func.now(), nullable=False)
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now(), nullable=False)