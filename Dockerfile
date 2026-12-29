FROM python:3.14-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    DATABASE_URL=sqlite:////data/portfolio.db \
    SEED_DEMO=0 \
    PORT=8000

WORKDIR /app

# The libraries first, so that a code change does not install them again.
COPY backend/requirements.txt backend/
RUN pip install -r backend/requirements.txt

COPY backend/ backend/
COPY frontend/ frontend/

# Runs as an ordinary user, which may write only to the database folder.
RUN useradd --system --uid 10001 luna && mkdir /data && chown luna /data
USER luna
VOLUME /data

EXPOSE 8000
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s \
    CMD python -c "import os, urllib.request; urllib.request.urlopen(f'http://127.0.0.1:{os.environ[\"PORT\"]}/api/health', timeout=4)"

# Refuses to start without its own secrets. One worker only: the rate limits and the
# caches live in memory, and SQLite has a single writer.
CMD ["sh", "-c", ": \"${SECRET_KEY:?set SECRET_KEY}\" \"${ADMIN_PASSWORD:?set ADMIN_PASSWORD}\" && exec uvicorn backend.main:app --host 0.0.0.0 --port \"$PORT\""]
