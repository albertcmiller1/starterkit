FROM python:3.12-slim

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY backend/local/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the shared source code (for Pydantic models)
COPY backend/src/ ./src/

# Copy the local FastAPI application
COPY backend/local/ ./local/

# Copy data directory for CSV files
COPY data/ ./data/

# Set Python path to include src directory
ENV PYTHONPATH=/app:$PYTHONPATH

# Copy and make start script executable (while still root)
COPY backend/local/start.sh ./
RUN chmod +x start.sh

# Create non-root user
RUN useradd -m -u 1000 appuser && chown -R appuser:appuser /app
USER appuser

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD python -c "import requests; requests.get('http://localhost:8000/health')" || exit 1

# Run the application
CMD ["./start.sh"]