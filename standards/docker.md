# Docker Standards

## Python Project Requirements

**When planning for Python projects, check project complexity to determine dev dependencies:**

**Project analysis:**
- Single file or simple script → No dev tools needed
- Multi-module structure (src/ directory) → Include `ruff`, `mypy`
- Has tests/ directory or testing mentioned → Include `pytest`
- Web service with API → Include `pytest`, `httpx` (for API testing)

**requirements.txt structure:**
```txt
# Runtime dependencies
flask>=3.0
...

# Development tools (add only if needed based on above)
ruff>=0.1.0
mypy>=1.8.0
pytest>=7.4.0
httpx>=0.25.0  # for API testing
```

---

## Dockerfile Requirements

**For Python projects with Docker deployment:**

**CRITICAL:** Install dependencies as root, set PYTHONPATH, then switch to non-root user before copying application code.

```dockerfile
FROM python:3.11-slim
WORKDIR /app

# Add /app to PYTHONPATH for module imports
ENV PYTHONPATH="/app"

# Install dependencies as root (needs write access to system packages)
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code with correct ownership
COPY --chown=1000:1000 src/ ./src/

# Switch to non-root user for runtime
USER 1000:1000

EXPOSE 9000
CMD ["gunicorn", "--bind", "0.0.0.0:9000", "src.app:app"]
```

**Why this order:**
- `pip install` needs root to write to system Python packages
- PYTHONPATH must include /app for module imports to work
- `COPY --chown=1000:1000` sets ownership atomically during copy
- Switch to non-root user for CMD runtime

**Note:** Each project manages its own docker-compose files and `./deploy` script. See `standards/deployment.md` for the deployment standard.

**Testing scope in implementation:**
- ✓ Verify Docker image builds: `docker build -t <name>:<tag> .`
- ✗ Run containers or test endpoints (belongs in deployment testing)

**Rationale:** Implementation validates build artifacts. Runtime behavior testing belongs in deployment workflows.

---

## Docker-Compose Generation Based on Target Machine

**When creating docker-compose files, check `deployment.<env>.machine` in project.yaml:**

### For machine_11 (Production Docker Host)

Containers on machine_11 join the shared "proxy" network with Traefik. No port exposure needed.

```yaml
services:
  <service>-prod:
    build: .
    container_name: <service>-prod
    user: "1000:1000"
    networks:
      - proxy
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  proxy:
    external: true
```

**Key characteristics:**
- NO `ports:` section (Traefik routes directly to container:9000)
- Uses `proxy` network (shared with Traefik on machine_11)
- Uses `build: .` (will be replaced with `image:` during deploy)

### For machine_12 (GPU Workstation / Dev)

Containers on machine_12 expose ports to the host. Traefik routes via IP:PORT. Network name matches environment.

**Dev environment:**
```yaml
services:
  <service>-dev:
    build: .
    container_name: <service>-dev
    user: "1000:1000"
    ports:
      - "${PORT:-9900}:9000"
    networks:
      - dev
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  dev:
    external: true
```

**Prod environment:**
```yaml
services:
  <service>-prod:
    build: .
    container_name: <service>-prod
    user: "1000:1000"
    ports:
      - "${PORT:-9900}:9000"
    networks:
      - prod
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  prod:
    external: true
```

**Key characteristics:**
- Includes `ports:` section with PORT env var
- PORT allocated from 9000-9899 (dev) or 8000-8999 (prod)
- Traefik routes to `192.168.1.12:<PORT>`
- Network name matches environment (`dev` or `prod`) - NOT shared with machine_11

### Deployment

Each project's `./deploy` script handles building, image transfer, and container startup. See `standards/deployment.md` for the full standard.
