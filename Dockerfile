# Open WebUI POC — single container with a bundled Ollama and one small model.
#
# Base: the upstream ":ollama" image bundles Ollama in the same container
# (USE_OLLAMA_DOCKER=true). Its start.sh runs `ollama serve &` before launching
# the web UI, and Open WebUI resolves its default Ollama URL to
# http://localhost:11434 in that mode. Nothing else is needed at runtime.
#
# The image is deprecated upstream ("will stop being published in a future
# release") but is the only single-container way to ship a working model with
# the demo, so the version tag is pinned here.
FROM ghcr.io/open-webui/open-webui:v0.14.3-ollama

# Bake one small model into the image at build time, so the demo works on
# first boot without waiting for a download. gemma3:1b is ~0.8 GB and runs on
# CPU. The model lives under /root/.ollama/models (Ollama's default for
# HOME=/root), NOT under the data volume (/app/backend/data), so redeploys
# never need to re-pull it.
# OLLAMA_HOST pins where Ollama listens for both the build-time pull and the
# runtime server; Open WebUI talks to 127.0.0.1:11434 inside the container.
ENV OLLAMA_HOST=127.0.0.1:11434 \
    OLLAMA_MODELS=/root/.ollama/models \
    OLLAMA_KEEP_ALIVE=30m \
    WEBUI_ADMIN_EMAIL=admin@ardotconsulting.com \
    WEBUI_ADMIN_NAME=Admin
# WEBUI_ADMIN_PASSWORD and WEBUI_SECRET_KEY are generated secrets set by
# Coolify at runtime (see the pocs.tf entry). On first boot Open WebUI creates
# the admin from them when no users exist yet, then disables public signup.

# Start Ollama temporarily, pull the model, stop it. A failed pull fails the
# build (set -e), so a broken model never reaches the deploy.
RUN set -e; \
    ollama serve > /tmp/ollama-build.log 2>&1 & \
    pid=$!; \
    ready=0; \
    for i in $(seq 1 60); do \
        if ollama list > /dev/null 2>&1; then ready=1; break; fi; \
        sleep 1; \
    done; \
    if [ "$ready" != 1 ]; then cat /tmp/ollama-build.log; echo "ollama did not start"; exit 1; fi; \
    ollama pull gemma3:1b; \
    ollama list; \
    kill "$pid" || true

EXPOSE 8080

# The upstream CMD (bash start.sh) starts Ollama and the web UI together.
