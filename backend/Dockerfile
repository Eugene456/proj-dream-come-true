# syntax=docker/dockerfile:1

# ---- Stage 1: install dependencies with Poetry ----
FROM python:3.12-slim AS builder

ENV POETRY_VERSION=2.5.1 \
    POETRY_NO_INTERACTION=1 \
    POETRY_VIRTUALENVS_IN_PROJECT=true \
    PIP_NO_CACHE_DIR=1

RUN pip install "poetry==${POETRY_VERSION}"

WORKDIR /app

# Copy only dependency files first: this layer is cached until they change
COPY pyproject.toml poetry.lock ./
RUN poetry install --only main --no-root


# ---- Stage 2: runtime image (no Poetry inside) ----
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:${PATH}"

RUN useradd --create-home --uid 10001 app

WORKDIR /app
RUN chown app:app /app

COPY --from=builder /app/.venv /app/.venv
COPY --chown=app:app . .

USER app

EXPOSE 8000

# TEMPORARY: dev server. Will be replaced by a production app server later.
CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]
