import uuid
from datetime import datetime
from typing import List, Optional, Dict, Any
import boto3
from boto3.dynamodb.conditions import Key
from botocore.exceptions import ClientError
import logging

from ..models.todo import Todo, TodoCreate, TodoUpdate, TodoInDB

logger = logging.getLogger(__name__)


class TodoService:
    def __init__(self, table_name: str = "todos", region: str = "us-east-1"):
        self.table_name = table_name
        self.use_dynamodb = False
        self.in_memory_db: Dict[str, TodoInDB] = {}
        
        try:
            self.dynamodb = boto3.resource('dynamodb', region_name=region)
            self.table = self.dynamodb.Table(table_name)
            self.table.load()
            self.use_dynamodb = True
            logger.info(f"Connected to DynamoDB table: {table_name}")
        except Exception as e:
            logger.warning(f"DynamoDB not available, using in-memory storage: {e}")
            self.use_dynamodb = False
    
    def create_todo(self, todo: TodoCreate, user_id: str) -> Todo:
        now = datetime.utcnow()
        todo_id = str(uuid.uuid4())
        
        todo_in_db = TodoInDB(
            id=todo_id,
            user_id=user_id,
            created_at=now,
            updated_at=now,
            **todo.model_dump()
        )
        
        if self.use_dynamodb:
            try:
                self.table.put_item(Item=self._todo_to_dynamodb_item(todo_in_db))
            except ClientError as e:
                logger.error(f"Error creating todo in DynamoDB: {e}")
                raise
        else:
            self.in_memory_db[todo_id] = todo_in_db
        
        return Todo(**todo_in_db.model_dump())
    
    def get_todo(self, todo_id: str, user_id: str) -> Optional[Todo]:
        if self.use_dynamodb:
            try:
                response = self.table.get_item(
                    Key={'id': todo_id, 'user_id': user_id}
                )
                if 'Item' in response:
                    return Todo(**self._dynamodb_item_to_todo(response['Item']))
            except ClientError as e:
                logger.error(f"Error getting todo from DynamoDB: {e}")
                raise
        else:
            todo = self.in_memory_db.get(todo_id)
            if todo and todo.user_id == user_id:
                return Todo(**todo.model_dump())
        
        return None
    
    def list_todos(self, user_id: str, status: Optional[str] = None) -> List[Todo]:
        if self.use_dynamodb:
            try:
                response = self.table.query(
                    KeyConditionExpression=Key('user_id').eq(user_id)
                )
                todos = [Todo(**self._dynamodb_item_to_todo(item)) for item in response.get('Items', [])]
            except ClientError as e:
                logger.error(f"Error listing todos from DynamoDB: {e}")
                raise
        else:
            todos = [
                Todo(**todo.model_dump()) 
                for todo in self.in_memory_db.values() 
                if todo.user_id == user_id
            ]
        
        if status:
            todos = [todo for todo in todos if todo.status == status]
        
        return sorted(todos, key=lambda x: x.created_at, reverse=True)
    
    def update_todo(self, todo_id: str, user_id: str, update: TodoUpdate) -> Optional[Todo]:
        existing_todo = self.get_todo(todo_id, user_id)
        if not existing_todo:
            return None
        
        update_data = update.model_dump(exclude_unset=True)
        update_data['updated_at'] = datetime.utcnow()
        
        for field, value in update_data.items():
            setattr(existing_todo, field, value)
        
        if self.use_dynamodb:
            try:
                self.table.put_item(Item=self._todo_to_dynamodb_item(existing_todo))
            except ClientError as e:
                logger.error(f"Error updating todo in DynamoDB: {e}")
                raise
        else:
            self.in_memory_db[todo_id] = TodoInDB(**existing_todo.model_dump())
        
        return existing_todo
    
    def delete_todo(self, todo_id: str, user_id: str) -> bool:
        if self.use_dynamodb:
            try:
                response = self.table.delete_item(
                    Key={'id': todo_id, 'user_id': user_id},
                    ReturnValues='ALL_OLD'
                )
                return 'Attributes' in response
            except ClientError as e:
                logger.error(f"Error deleting todo from DynamoDB: {e}")
                raise
        else:
            todo = self.in_memory_db.get(todo_id)
            if todo and todo.user_id == user_id:
                del self.in_memory_db[todo_id]
                return True
            return False
    
    def _todo_to_dynamodb_item(self, todo: TodoInDB) -> Dict[str, Any]:
        item = todo.model_dump()
        item['created_at'] = item['created_at'].isoformat()
        item['updated_at'] = item['updated_at'].isoformat()
        if item.get('due_date'):
            item['due_date'] = item['due_date'].isoformat()
        return item
    
    def _dynamodb_item_to_todo(self, item: Dict[str, Any]) -> Dict[str, Any]:
        if 'created_at' in item and isinstance(item['created_at'], str):
            item['created_at'] = datetime.fromisoformat(item['created_at'])
        if 'updated_at' in item and isinstance(item['updated_at'], str):
            item['updated_at'] = datetime.fromisoformat(item['updated_at'])
        if 'due_date' in item and item['due_date'] and isinstance(item['due_date'], str):
            item['due_date'] = datetime.fromisoformat(item['due_date'])
        return item