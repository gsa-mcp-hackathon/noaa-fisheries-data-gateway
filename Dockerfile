# syntax=docker/dockerfile:1
# Pinned multi-stage build for the public snapshot container.

FROM ghcr.io/astral-sh/uv:0.13.10@sha256:a3ea1357342c1a4bf9a0c53a3deb1b55379aefa037338d8113d5771efa01774f AS uv

FROM python:3.11-slim-bookworm@sha256:a83ba18aef0f865b1a4a611c2cf460fe446f2795673bbb9fe43be570439e3b39 AS builder

WORKDIR /app
COPY --from=uv /uv /uvx /bin/
COPY pyproject.toml uv.lock README.md ./
COPY src ./src
RUN uv sync --locked --no-dev --no-editable

FROM python:3.11-slim-bookworm@sha256:a83ba18aef0f865b1a4a611c2cf460fe446f2795673bbb9fe43be570439e3b39

ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV PYTHONPATH=/app/src
ENV PATH="/app/.venv/bin:${PATH}"
ENV PORT=8080

WORKDIR /app
RUN groupadd --system --gid 10001 fisheries \
    && useradd --system --uid 10001 --gid fisheries \
        --no-create-home --shell /usr/sbin/nologin fisheries \
    && mkdir -p data \
    && chmod 0755 data
COPY --from=builder /app/.venv /app/.venv
COPY --chmod=0444 data/spring.sqlite ./data/spring.sqlite

USER 10001:10001
EXPOSE 8080

# PORT selects HTTP, but app startup refuses to bind without an explicit
# MCP_TRUSTED_HTTP_INGRESS=true operator acknowledgement.
CMD ["python", "-m", "fisheries_mcp.app"]
