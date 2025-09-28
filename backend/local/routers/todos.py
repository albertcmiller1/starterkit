from typing import List, Optional
from fastapi import APIRouter, HTTPException, Query
from sqlalchemy.orm import Session
from datetime import datetime

from ..dependencies import DBSession, CurrentUserId
from ..models import TodoModel, TodoStatus
from ..schemas import Todo, TodoCreate, TodoUpdate

router = APIRouter(
    prefix="/todos",
    tags=["todos"]
)


@router.get("/", response_model=List[Todo])
def list_todos(
    db: DBSession,
    user_id: CurrentUserId,
    status: Optional[TodoStatus] = Query(None, description="Filter by status"),
    skip: int = Query(0, ge=0, description="Number of items to skip"),
    limit: int = Query(100, ge=1, le=1000, description="Number of items to return")
):
    """List all todos for the current user"""
    query = db.query(TodoModel).filter(TodoModel.user_id == user_id)
    
    if status:
        query = query.filter(TodoModel.status == status)
    
    todos = query.order_by(TodoModel.created_at.desc()).offset(skip).limit(limit).all()
    return todos


@router.post("/", response_model=Todo, status_code=201)
def create_todo(
    todo: TodoCreate,
    db: DBSession,
    user_id: CurrentUserId
):
    """Create a new todo"""
    db_todo = TodoModel(
        **todo.model_dump(),
        user_id=user_id
    )
    db.add(db_todo)
    db.commit()
    db.refresh(db_todo)
    return db_todo


@router.get("/{todo_id}", response_model=Todo)
def get_todo(
    todo_id: str,
    db: DBSession,
    user_id: CurrentUserId
):
    """Get a specific todo by ID"""
    todo = db.query(TodoModel).filter(
        TodoModel.id == todo_id,
        TodoModel.user_id == user_id
    ).first()
    
    if not todo:
        raise HTTPException(status_code=404, detail=f"Todo {todo_id} not found")
    
    return todo


@router.put("/{todo_id}", response_model=Todo)
def update_todo(
    todo_id: str,
    todo_update: TodoUpdate,
    db: DBSession,
    user_id: CurrentUserId
):
    """Update a todo"""
    todo = db.query(TodoModel).filter(
        TodoModel.id == todo_id,
        TodoModel.user_id == user_id
    ).first()
    
    if not todo:
        raise HTTPException(status_code=404, detail=f"Todo {todo_id} not found")
    
    update_data = todo_update.model_dump(exclude_unset=True)
    for field, value in update_data.items():
        setattr(todo, field, value)
    
    todo.updated_at = datetime.utcnow()
    db.commit()
    db.refresh(todo)
    return todo


@router.delete("/{todo_id}", status_code=204)
def delete_todo(
    todo_id: str,
    db: DBSession,
    user_id: CurrentUserId
):
    """Delete a todo"""
    todo = db.query(TodoModel).filter(
        TodoModel.id == todo_id,
        TodoModel.user_id == user_id
    ).first()
    
    if not todo:
        raise HTTPException(status_code=404, detail=f"Todo {todo_id} not found")
    
    db.delete(todo)
    db.commit()
    return None