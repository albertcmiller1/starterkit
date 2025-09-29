from datetime import datetime, date
from typing import Optional
from pydantic import BaseModel, Field, ConfigDict
from decimal import Decimal


class FPAMonthlyBase(BaseModel):
    account_name: str = Field(..., max_length=200, description="Financial account name")
    period: date = Field(..., description="Month and year of the financial period (first day of month)")
    amount: Decimal = Field(..., description="Financial amount for the period")


class FPAMonthlyCreate(FPAMonthlyBase):
    pass


class FPAMonthlyUpdate(BaseModel):
    account_name: Optional[str] = Field(None, max_length=200)
    period: Optional[date] = None
    amount: Optional[Decimal] = None


class FPAMonthlyInDB(FPAMonthlyBase):
    id: str
    created_at: datetime
    updated_at: datetime
    
    model_config = ConfigDict(from_attributes=True)


class FPAMonthly(FPAMonthlyInDB):
    pass