# Todo App Backend - AWS Lambda

Production-ready Todo API built with AWS Lambda, Python 3.12, and Pydantic.

## Features

- ✅ Full CRUD operations for todos
- ✅ Pydantic models for request/response validation
- ✅ DynamoDB support with in-memory fallback
- ✅ CORS enabled for frontend integration
- ✅ User isolation (Cognito ready)
- ✅ Structured logging
- ✅ Type hints throughout

## Project Structure

```
backend/
├── Pipfile                    # Pipenv dependencies
├── src/
│   ├── todos_handler.py      # Main Lambda handler
│   ├── models/
│   │   └── todo.py           # Pydantic models
│   ├── services/
│   │   └── todo_service.py   # Business logic
│   └── utils/
│       └── response.py       # HTTP response utilities
└── tests/                     # Test files
```

## API Endpoints

| Method | Path | Description |
|--------|------|-------------|
| GET | /todos | List all todos |
| POST | /todos | Create a new todo |
| GET | /todos/{id} | Get a specific todo |
| PUT | /todos/{id} | Update a todo |
| DELETE | /todos/{id} | Delete a todo |

## Data Models

### TodoCreate
```json
{
  "title": "string",
  "description": "string",
  "status": "pending|in_progress|completed|archived",
  "priority": "low|medium|high|critical",
  "due_date": "2024-01-01T00:00:00",
  "tags": ["string"]
}
```

## Setup

### Install dependencies
```bash
cd backend
pipenv install
```

### Run tests locally
```bash
pipenv run python src/test_handler.py
```

## Environment Variables

- `TODO_TABLE_NAME` - DynamoDB table name (default: "todos")

## Deployment

The handler is designed to work with the existing blue-green deployment pipeline in `/deployment/configuration.yaml`.

## Local Testing

The handler includes in-memory storage for local testing without DynamoDB.