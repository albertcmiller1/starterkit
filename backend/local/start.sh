#!/bin/bash
set -e

echo "Starting database initialization..."
python -m local.init_with_data

echo "Starting FastAPI application..."
exec uvicorn local.main:app --host 0.0.0.0 --port 8000 --reload