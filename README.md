# Open WebUI POC

A live demo of [Open WebUI](https://openwebui.com/) — a private, ChatGPT-style
chat assistant for your whole team — running as a **single container** with a
bundled Ollama and one small model.

- **Live demo:** https://open-webui.poc.ardotconsulting.com
- **Blog post:** https://www.ardotconsulting.com/blog/2026/12/22/self-hosting-open-webui-a-private-chatgpt-style-assistant-for-your-whole-team/
- **Upstream:** https://github.com/open-webui/open-webui (Open WebUI License — BSD-3-Clause with a branding clause) and https://github.com/ollama/ollama (MIT)

## What the demo does

- Sign in as the admin account (the password is stored in Coolify; ask ARDOT for it) and chat with the bundled **gemma3:1b** model (a ~0.8 GB model that runs on CPU). Responses are slow on the lab's CPU — that's the model size, not a bug.
- Create additional user accounts from Admin Settings → Users. Public signup is **disabled**: Open WebUI creates the admin from environment variables at first boot and then turns signup off, so the first visitor cannot take over the instance.
- Chats, accounts and uploaded documents are stored in SQLite under `/app/backend/data`, which is mounted as a persistent volume.

## How it is built

| Piece | Choice | Why |
|-------|--------|-----|
| Image | `ghcr.io/open-webui/open-webui:v0.14.3-ollama` | The `:ollama` tag bundles Ollama in the same container, so no second container is needed. Upstream has deprecated this tag ("will stop being published in a future release"); it is pinned here and still works at v0.14.3. |
| Model | `gemma3:1b`, pulled at **build time** into `/root/.ollama/models` | A demo that shows no models is unusable. Baking the model into the image means first boot needs no download and redeploys never re-pull it. |
| Admin | `WEBUI_ADMIN_EMAIL` (static) + `WEBUI_ADMIN_PASSWORD` (generated secret, set by Coolify) | Created automatically on first boot when no users exist, after which signup is disabled. Idempotent across redeploys. |
| Data | `/app/backend/data` (Coolify volume) | Accounts, chats, uploaded documents survive redeploys. The model is stored outside this path, so the volume never shadows it. |
| Port | 8080 | The web UI's port. Ollama listens on `127.0.0.1:11434` inside the container only. |

The `Dockerfile` only adds the model and the admin settings to the upstream
image; the container is started by the upstream `start.sh`, which launches
`ollama serve` in the background and then the web UI.

## Run it locally

```bash
docker build -t open-webui-poc .
docker run -d --name open-webui-poc -p 8080:8080 \
  -e WEBUI_ADMIN_PASSWORD="$(openssl rand -hex 16)" \
  -e WEBUI_SECRET_KEY="$(openssl rand -hex 16)" \
  -v open-webui-data:/app/backend/data \
  open-webui-poc
```

Open http://localhost:8080, sign in as `admin@ardotconsulting.com` with the
password you passed, and pick `gemma3:1b` in the model selector.

To run with a different or larger model, change the tag in the `ollama pull`
line. Memory use roughly tracks the model size (a 1 B-parameter model needs
about 1–2 GB of RAM).
