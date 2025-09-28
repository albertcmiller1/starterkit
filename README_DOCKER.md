# Local Development with Docker

This project provides a complete local development environment using Docker Compose with FastAPI backend, PostgreSQL database, and React frontend.

## Prerequisites

- Docker Desktop installed
- Docker Compose (included with Docker Desktop)

## Quick Start

1. **Clone and navigate to the project:**
   ```bash
   cd /Users/almiller/Applications/starterkit
   ```

2. **Start all services:**
   ```bash
   docker-compose up -d
   ```

3. **Access the applications:**
   - Frontend: http://localhost:3000
   - Backend API: http://localhost:8000
   - API Documentation: http://localhost:8000/docs
   - PostgreSQL: localhost:5432

## Services

### Backend (FastAPI)
- **Port:** 8000
- **Features:**
  - FastAPI with automatic API documentation
  - PostgreSQL database with SQLAlchemy ORM
  - Pydantic models for validation
  - Hot-reload enabled for development
  - CORS configured for frontend

### Frontend (React)
- **Port:** 3000 (production build with nginx)
- **Port:** 3001 (development with hot-reload - optional)
- **Features:**
  - React 19
  - Production-ready nginx configuration
  - API proxy configuration

### Database (PostgreSQL)
- **Port:** 5432
- **Credentials:**
  - User: todouser
  - Password: todopass
  - Database: tododb

## Development Commands

### Start services
```bash
# Start all services
docker-compose up -d

# Start with logs
docker-compose up

# Start specific service
docker-compose up -d backend
```

### Stop services
```bash
# Stop all services
docker-compose down

# Stop and remove volumes (clean database)
docker-compose down -v
```

### View logs
```bash
# All services
docker-compose logs -f

# Specific service
docker-compose logs -f backend
```

### Development mode with hot-reload
```bash
# Start frontend in development mode (port 3001)
docker-compose --profile dev up frontend-dev
```

### Access container shell
```bash
# Backend
docker-compose exec backend sh

# Database
docker-compose exec postgres psql -U todouser -d tododb
```

## API Endpoints

| Method | Endpoint | Description |
|--------|----------|-------------|
| GET | /api/v1/todos | List all todos |
| POST | /api/v1/todos | Create new todo |
| GET | /api/v1/todos/{id} | Get specific todo |
| PUT | /api/v1/todos/{id} | Update todo |
| DELETE | /api/v1/todos/{id} | Delete todo |

## Environment Variables

Copy `.env.example` to `.env` and adjust as needed:
```bash
cp .env.example .env
```

## Troubleshooting

### Port already in use
```bash
# Find process using port
lsof -i :8000

# Kill process
kill -9 <PID>
```

### Database connection issues
```bash
# Restart database
docker-compose restart postgres

# Check database logs
docker-compose logs postgres
```

### Clean restart
```bash
# Stop everything and clean volumes
docker-compose down -v

# Rebuild and start
docker-compose up --build
```

## Production Deployment

The Lambda handlers in `/backend/src/` are ready for AWS deployment using the existing blue-green deployment pipeline in `/deployment/configuration.yaml`.