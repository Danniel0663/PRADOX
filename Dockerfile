FROM ghcr.io/cirruslabs/flutter:3.44.0 AS flutter
ENV CI=true
WORKDIR /app
COPY mobile/pubspec.* ./
RUN flutter pub get --enforce-lockfile
COPY mobile/ ./

FROM flutter AS web
RUN flutter build web --release --no-pub --no-web-resources-cdn

FROM python:3.13.17-slim-bookworm AS api-base
WORKDIR /app
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt && useradd -u 10001 app
COPY pradox/ pradox/
USER app
CMD ["python", "-m", "uvicorn", "pradox.api:app", "--host", "0.0.0.0", "--port", "8000"]

FROM api-base AS app
COPY --from=web /app/build/web /site
