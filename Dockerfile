# syntax=docker/dockerfile:1

# Base images are pinned by digest (Dependabot updates them); the tags are for reading.

# The tests run once, natively on the build machine, rather than under emulation
# for every platform.
FROM --platform=$BUILDPLATFORM python:3.15-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc AS build
COPY --from=ghcr.io/astral-sh/uv:0.13@sha256:b9fddcde095a7aeafd499024adb8927df6619c7c5672f5ff7126474715f62ba4 /uv /bin/uv
ENV UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY pyproject.toml uv.lock README.md LICENSE ./
COPY src ./src
COPY tests ./tests
COPY scripts ./scripts
COPY docs ./docs
RUN uv sync --locked && uv run pytest -q && uv run python scripts/gen_tool_docs.py --check
# Release builds pass the version from the Git tag (e.g. 1.2.3).
ARG VERSION
RUN if [ -n "$VERSION" ]; then uv version --frozen "$VERSION"; fi

# The runtime virtualenv is built on the target platform (under emulation for
# the other architectures), because dependencies such as pydantic-core ship
# compiled extensions: a venv built on amd64 doesn't load on arm64. Copying the
# project from the build stage means the image is only built if the tests pass.
FROM python:3.15-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc AS venv
COPY --from=ghcr.io/astral-sh/uv:0.13@sha256:b9fddcde095a7aeafd499024adb8927df6619c7c5672f5ff7126474715f62ba4 /uv /bin/uv
ENV UV_LINK_MODE=copy UV_PYTHON_DOWNLOADS=never
WORKDIR /app
COPY --from=build /app/pyproject.toml /app/uv.lock /app/README.md /app/LICENSE ./
COPY --from=build /app/src ./src
RUN uv sync --frozen --no-dev --no-editable --compile-bytecode

FROM python:3.15-slim-bookworm@sha256:703fe652e2a2e47adbeaad9e7513221004a80f013c7c2e01a5ddccf2854c43cc
LABEL org.opencontainers.image.title="bluelink-mcp" \
      org.opencontainers.image.description="MCP server for Hyundai Bluelink and Kia Connect" \
      org.opencontainers.image.source="https://github.com/mattoddie/bluelink-mcp" \
      org.opencontainers.image.documentation="https://mcp.mattoddie.dev/bluelink/docs/" \
      org.opencontainers.image.licenses="MIT" \
      io.modelcontextprotocol.server.name="io.github.mattoddie/bluelink-mcp"
RUN useradd --create-home --uid 1000 app && mkdir /data && chown app /data
COPY --from=venv /app/.venv /app/.venv
ENV PATH="/app/.venv/bin:$PATH" \
    PYTHONUNBUFFERED=1 \
    MCP_TRANSPORT=http \
    MCP_HTTP_HOST=0.0.0.0 \
    MCP_HTTP_PORT=8080 \
    BLUELINK_TOKEN_FILE=/data/tokens.json
USER app
VOLUME /data
EXPOSE 8080
# Checks /health on MCP_HTTP_HOST and MCP_HTTP_PORT (loopback for 0.0.0.0); passes in stdio mode.
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
  CMD ["bluelink-mcp", "healthcheck"]
ENTRYPOINT ["bluelink-mcp"]
