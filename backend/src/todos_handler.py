import json
import logging
import os
from typing import Any, Dict
from pydantic import ValidationError

from models import TodoCreate, TodoUpdate
from services import TodoService
from utils import create_response, create_error_response

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

TABLE_NAME = os.environ.get("TODO_TABLE_NAME", "todos")
todo_service = TodoService(table_name=TABLE_NAME)


def lambda_handler(event: Dict[str, Any], context: Any) -> Dict[str, Any]:
    logger.info(f"Received event: {json.dumps(event)}")
    
    http_method = event.get("httpMethod", "")
    path = event.get("path", "")
    path_params = event.get("pathParameters") or {}
    query_params = event.get("queryStringParameters") or {}
    
    # Extract user ID from authorizer context (Cognito)
    user_id = "default-user"  # Default for testing
    if event.get("requestContext", {}).get("authorizer"):
        claims = event["requestContext"]["authorizer"].get("claims", {})
        user_id = claims.get("sub", user_id)
    
    # Handle CORS preflight
    if http_method == "OPTIONS":
        return create_response(200)
    
    try:
        # Route to appropriate handler
        if path == "/todos":
            if http_method == "GET":
                return handle_list_todos(user_id, query_params)
            elif http_method == "POST":
                return handle_create_todo(user_id, event.get("body"))
        elif path.startswith("/todos/"):
            todo_id = path_params.get("id")
            if not todo_id:
                return create_error_response(400, "Todo ID is required")
            
            if http_method == "GET":
                return handle_get_todo(todo_id, user_id)
            elif http_method == "PUT":
                return handle_update_todo(todo_id, user_id, event.get("body"))
            elif http_method == "DELETE":
                return handle_delete_todo(todo_id, user_id)
        
        return create_error_response(404, f"Route not found: {http_method} {path}")
    
    except Exception as e:
        logger.error(f"Unhandled error: {e}", exc_info=True)
        return create_error_response(500, "Internal server error")


def handle_list_todos(user_id: str, query_params: Dict[str, Any]) -> Dict[str, Any]:
    try:
        status = query_params.get("status")
        todos = todo_service.list_todos(user_id, status)
        
        return create_response(200, {
            "todos": [todo.model_dump(mode='json') for todo in todos],
            "count": len(todos)
        })
    except Exception as e:
        logger.error(f"Error listing todos: {e}")
        return create_error_response(500, "Failed to list todos")


def handle_create_todo(user_id: str, body: str) -> Dict[str, Any]:
    if not body:
        return create_error_response(400, "Request body is required")
    
    try:
        data = json.loads(body)
        todo_create = TodoCreate(**data)
        todo = todo_service.create_todo(todo_create, user_id)
        
        return create_response(201, todo.model_dump(mode='json'))
    
    except json.JSONDecodeError:
        return create_error_response(400, "Invalid JSON in request body")
    except ValidationError as e:
        return create_error_response(400, "Validation error", details=e.errors())
    except Exception as e:
        logger.error(f"Error creating todo: {e}")
        return create_error_response(500, "Failed to create todo")


def handle_get_todo(todo_id: str, user_id: str) -> Dict[str, Any]:
    try:
        todo = todo_service.get_todo(todo_id, user_id)
        
        if not todo:
            return create_error_response(404, f"Todo not found: {todo_id}")
        
        return create_response(200, todo.model_dump(mode='json'))
    
    except Exception as e:
        logger.error(f"Error getting todo: {e}")
        return create_error_response(500, "Failed to get todo")


def handle_update_todo(todo_id: str, user_id: str, body: str) -> Dict[str, Any]:
    if not body:
        return create_error_response(400, "Request body is required")
    
    try:
        data = json.loads(body)
        todo_update = TodoUpdate(**data)
        todo = todo_service.update_todo(todo_id, user_id, todo_update)
        
        if not todo:
            return create_error_response(404, f"Todo not found: {todo_id}")
        
        return create_response(200, todo.model_dump(mode='json'))
    
    except json.JSONDecodeError:
        return create_error_response(400, "Invalid JSON in request body")
    except ValidationError as e:
        return create_error_response(400, "Validation error", details=e.errors())
    except Exception as e:
        logger.error(f"Error updating todo: {e}")
        return create_error_response(500, "Failed to update todo")


def handle_delete_todo(todo_id: str, user_id: str) -> Dict[str, Any]:
    try:
        deleted = todo_service.delete_todo(todo_id, user_id)
        
        if not deleted:
            return create_error_response(404, f"Todo not found: {todo_id}")
        
        return create_response(204)
    
    except Exception as e:
        logger.error(f"Error deleting todo: {e}")
        return create_error_response(500, "Failed to delete todo")