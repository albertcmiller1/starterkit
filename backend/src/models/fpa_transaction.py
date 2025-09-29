from datetime import datetime, date
from typing import Optional
from pydantic import BaseModel, Field, ConfigDict
from decimal import Decimal


class FPATransactionBase(BaseModel):
    gl_code: str = Field(..., max_length=20, description="General Ledger code")
    gl_account_name: str = Field(..., max_length=200, description="General Ledger account name")
    posted_date: date = Field(..., description="Date when the transaction was posted")
    document: Optional[str] = Field(None, max_length=50, description="Document reference")
    memo_description: Optional[str] = Field(None, max_length=2000, description="Transaction memo or description")
    department: str = Field(..., max_length=100, description="Department responsible for the transaction")
    vendor_name: Optional[str] = Field(None, max_length=200, description="Vendor name")
    vendor_id: Optional[str] = Field(None, max_length=20, description="Vendor identifier")
    journal_type: str = Field(..., max_length=50, description="Type of journal entry")
    debit_amount: Decimal = Field(default=Decimal('0.00'), ge=0, description="Debit amount")
    credit_amount: Decimal = Field(default=Decimal('0.00'), ge=0, description="Credit amount")
    amount: Decimal = Field(default=Decimal('0.00'), description="Net amount (credit - debit)")
    eomonth: Optional[str] = Field(None, max_length=20, description="End of month period identifier")


class FPATransactionCreate(FPATransactionBase):
    pass


class FPATransactionUpdate(BaseModel):
    gl_code: Optional[str] = Field(None, max_length=20)
    gl_account_name: Optional[str] = Field(None, max_length=200)
    posted_date: Optional[date] = None
    document: Optional[str] = Field(None, max_length=50)
    memo_description: Optional[str] = Field(None, max_length=2000)
    department: Optional[str] = Field(None, max_length=100)
    vendor_name: Optional[str] = Field(None, max_length=200)
    vendor_id: Optional[str] = Field(None, max_length=20)
    journal_type: Optional[str] = Field(None, max_length=50)
    debit_amount: Optional[Decimal] = Field(None, ge=0)
    credit_amount: Optional[Decimal] = Field(None, ge=0)
    amount: Optional[Decimal] = None
    eomonth: Optional[str] = Field(None, max_length=20)


class FPATransactionInDB(FPATransactionBase):
    id: str
    created_at: datetime
    updated_at: datetime
    
    model_config = ConfigDict(from_attributes=True)


class FPATransaction(FPATransactionInDB):
    pass