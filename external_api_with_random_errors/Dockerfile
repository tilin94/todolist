# Dockerfile
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

WORKDIR /app

# Dependencias mínimas
RUN pip install --no-cache-dir fastapi uvicorn[standard]

# Copiamos el API (puedes montar en runtime para dev)
COPY external_api_with_random_errors.py /app/

# Directorio para la DB
RUN mkdir -p /data

# Defaults (puedes override con compose)
ENV DB_PATH=/data/app.db \
    ERROR_RATE=0.0 \
    MAX_DELAY_SEC=0 \
    APP_MODULE=external_api_with_random_errors:app \
    HOST=0.0.0.0 \
    PORT=8080

EXPOSE 8080

# Ejecuta uvicorn apuntando al módulo/objeto FastAPI
CMD ["sh", "-c", "uvicorn $APP_MODULE --host $HOST --port $PORT"]


## Put this inside docker-compose.yml
#
#  external-api:
#    build:
#      context: .
#      dockerfile: Dockerfile
#    image: fake-api:latest
#    container_name: external-api
#    environment:
#      # --- Ajusta lo que necesites ---
#      APP_MODULE: "external_api_with_random_errors:app"  # módulo:objeto
#      PORT: "8080"
#      DB_PATH: "/data/app.db"
#      ERROR_RATE: "0.0"       # p.ej. "0.15" para 15% de fallos
#      MAX_DELAY_SEC: "0"      # p.ej. "1.5" para jitter de latencia
#    ports:
#      - "8080:8080"
#    volumes:
#      # Persistencia de la base de datos SQLite
#      - ./data:/data
#      # (Opcional) Monta el código en caliente para desarrollo
#      - ./external_api_with_random_errors.py:/app/external_api_with_random_errors.py:ro
#    healthcheck:
#      test: ["CMD-SHELL", "wget -qO- http://127.0.0.1:8080/api/health || exit 1"]
#      interval: 10s
#      timeout: 3s
#      retries: 5
#      start_period: 5s
#    restart: unless-stopped
