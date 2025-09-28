import json
from typing import Any, Dict, Optional
from datetime import datetime


def datetime_handler(obj):
    if isinstance(obj, datetime):
        return obj.isoformat()
    raise TypeError(f"Object of type {type(obj)} is not JSON serializable")


def create_response(
    status_code: int,
    body: Any = None,
    headers: Optional[Dict[str, str]] = None
) -> Dict[str, Any]:
    default_headers = {
        "Content-Type": "application/json",
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Headers": "Content-Type,Authorization",
        "Access-Control-Allow-Methods": "GET,POST,PUT,DELETE,OPTIONS"
    }
    
    if headers:
        default_headers.update(headers)
    
    response = {
        "statusCode": status_code,
        "headers": default_headers
    }
    
    if body is not None:
        if isinstance(body, str):
            response["body"] = body
        else:
            response["body"] = json.dumps(body, default=datetime_handler)
    
    return response


def create_error_response(
    status_code: int,
    message: str,
    error_type: Optional[str] = None,
    details: Optional[Any] = None
) -> Dict[str, Any]:
    error_body = {
        "error": {
            "message": message,
            "type": error_type or "Error",
            "statusCode": status_code
        }
    }
    
    if details:
        error_body["error"]["details"] = details
    
    return create_response(status_code, error_body)