# Deployment Standard

Every deployable project includes a `deploy` script at the project root. This script is the single entry point for all deployment operations. It is self-contained — no external tooling or framework required.

## Script Interface

```
./deploy <local|dev|prod> [--no-build|stop|clean]
```

| Argument | Required | Description |
|----------|----------|-------------|
| `local` | Yes (one of three) | Run directly without containerization |
| `dev` | Yes (one of three) | Deploy container for in-progress feature testing alongside an existing prod |
| `prod` | Yes (one of three) | Deploy container to homelab as the live instance |
| `--no-build` | No | Skip image build; restart only (ignored for `local`) |
| `stop` | No | Stop the container(s) without removing them |
| `clean` | No | Stop and remove the container(s) and remove Traefik rules |

Projects that don't implement all three modes should accept all values but stub unused ones with a helpful message and `exit 1`.

## Script Template

```bash
#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Project-specific config ---
IMAGE_NAME="<service>:latest"
SERVICE_NAME="<service>"
TRAEFIK_RULES="/srv/homelab/infrastructure/data/traefik/rules"
PROD_HOST="<service>.local.fbnapps.com"
DEV_HOST="<service>-dev.local.fbnapps.com"

# Stack-level compose: service lives in a shared stack compose file
HOMELAB_STACK="/srv/homelab/<stack>"

# Project dir: service owns its compose file inside the stack
# HOMELAB_DIR="/srv/homelab/<stack>/<projname>"

usage() {
    echo "Usage: ./deploy <local|dev|prod> [--no-build|stop|clean]"
    exit 1
}

if [ -z "$1" ]; then
    usage
fi

ENV="$1"
ACTION="$2"

_sync_homelab() {
    mkdir -p "$HOMELAB_DIR"
    cp "$SCRIPT_DIR/deployments/prod/docker-compose.yml" "$HOMELAB_DIR/docker-compose.yml"
    if [ -f "$SCRIPT_DIR/deployments/prod/.env.prod" ]; then
        cp "$SCRIPT_DIR/deployments/prod/.env.prod" "$HOMELAB_DIR/.env.prod"
    fi
}

_sync_traefik() {
    # $1 = "prod" or "dev" — determines which traefik file to sync
    # prod-only file contains prod router only
    # dev file contains both prod + dev routers
    local env="$1"
    cp "$SCRIPT_DIR/deployments/$env/traefik.yml" "$TRAEFIK_RULES/$SERVICE_NAME.yml"
}

_remove_traefik() {
    rm -f "$TRAEFIK_RULES/$SERVICE_NAME.yml"
}

_health_check() {
    local url="$1"
    echo "Verifying deployment..."
    sleep 3
    STATUS=$(curl -s -o /dev/null -w '%{http_code}' "$url")
    if [ "$STATUS" = "200" ]; then
        echo "Health check passed"
    else
        echo "WARNING: Health check returned $STATUS"
    fi
}

case "$ENV" in
    local)
        # Run directly, no container
        # Example: exec uvicorn src.main:app --host 0.0.0.0 --port 9000 --reload
        # Example: exec python run_web.py
        # Example: exec npm run dev
        ;;
    dev)
        case "$ACTION" in
            stop)
                docker compose -f "$HOMELAB_DIR/docker-compose.dev.yml" stop "$SERVICE_NAME"
                ;;
            clean)
                docker compose -f "$HOMELAB_DIR/docker-compose.dev.yml" down "$SERVICE_NAME"
                # Revert traefik to prod-only rules
                _sync_traefik prod
                ;;
            --no-build)
                _sync_homelab
                _sync_traefik dev
                docker compose -f "$HOMELAB_DIR/docker-compose.dev.yml" up -d "$SERVICE_NAME"
                _health_check "https://$DEV_HOST/health"
                echo "Logs: docker compose -f $HOMELAB_DIR/docker-compose.dev.yml logs -f $SERVICE_NAME"
                ;;
            *)
                docker build -t "$IMAGE_NAME" "$SCRIPT_DIR"
                _sync_homelab
                _sync_traefik dev
                docker compose -f "$HOMELAB_DIR/docker-compose.dev.yml" up -d "$SERVICE_NAME"
                _health_check "https://$DEV_HOST/health"
                echo "Logs: docker compose -f $HOMELAB_DIR/docker-compose.dev.yml logs -f $SERVICE_NAME"
                ;;
        esac
        ;;
    prod)
        case "$ACTION" in
            stop)
                docker compose -f "$HOMELAB_DIR/docker-compose.yml" stop "$SERVICE_NAME"
                ;;
            clean)
                docker compose -f "$HOMELAB_DIR/docker-compose.yml" down "$SERVICE_NAME"
                _remove_traefik
                ;;
            --no-build)
                _sync_homelab
                _sync_traefik prod
                docker compose -f "$HOMELAB_DIR/docker-compose.yml" up -d "$SERVICE_NAME"
                _health_check "https://$PROD_HOST/health"
                echo "Logs: docker compose -f $HOMELAB_DIR/docker-compose.yml logs -f $SERVICE_NAME"
                ;;
            *)
                docker build -t "$IMAGE_NAME" "$SCRIPT_DIR"
                _sync_homelab
                _sync_traefik prod
                docker compose -f "$HOMELAB_DIR/docker-compose.yml" up -d "$SERVICE_NAME"
                _health_check "https://$PROD_HOST/health"
                echo "Logs: docker compose -f $HOMELAB_DIR/docker-compose.yml logs -f $SERVICE_NAME"
                ;;
        esac
        ;;
    *)
        usage
        ;;
esac
```

---

## Modes

### `local` — Direct Execution

Runs the project directly on the current machine without containerization. Intended for debugging and rapid iteration — edit code, restart, see changes immediately.

- Should `exec` the process so Ctrl+C works naturally
- No Docker involved
- Example: `exec uvicorn src.main:app --reload`, `exec python run_web.py`, `exec npm run dev`
- `--no-build`, `stop`, and `clean` are ignored

### `dev` — Container for Feature Testing

Only used when a `prod` instance is already running and new features need container testing before promotion. If there is no prod yet, there is no dev.

Deploy flow:
1. `docker build -t $IMAGE_NAME .` (skip if `--no-build`)
2. Sync homelab compose + env files
3. Sync Traefik rules file (prod + dev routers)
4. `docker compose up -d $SERVICE_NAME`
5. Health check via Traefik URL + print log command

`clean` tears down the dev container and reverts the Traefik rules file to prod-only.

Key characteristics:
- Uses a dev-specific compose file with different container name/env to avoid colliding with prod
- `--no-build` skips build, uses cached image, and just restarts

### `prod` — Live Homelab Instance

Builds the image and deploys it into the homelab. Everything runs locally — no SSH, no image transfer.

Deploy flow:
1. `docker build -t $IMAGE_NAME .` (skip if `--no-build`)
2. Sync homelab compose + env files
3. Sync Traefik rules file (prod router only)
4. `docker compose up -d $SERVICE_NAME`
5. Health check via Traefik URL + print log command

`clean` tears down the container and removes the Traefik rules file entirely.

---

## Homelab Structure

Running services live under `/srv/homelab/<stack>/`. A stack maps to a Portainer stack and has its own `docker-compose.yml`.

Two patterns:

### Stack-Level Compose

Multiple services share one compose file. Data lives under the stack's `data/` dir.

```
/srv/homelab/<stack>/
├── docker-compose.yml      # all services in this stack
├── .env                    # shared env vars
└── data/
    ├── <appname>/          # per-app data
    └── <appname>/
```

Deploy variable: `HOMELAB_STACK="/srv/homelab/<stack>"`
Deploy command: `docker compose -f $HOMELAB_STACK/docker-compose.yml up -d $SERVICE_NAME`

### Project Dir

A service (or tightly-coupled multi-container group) owns its own dir and compose file within a stack.

```
/srv/homelab/<stack>/
└── <projname>/
    ├── docker-compose.yml
    ├── .env.prod
    └── data/
```

Deploy variable: `HOMELAB_DIR="/srv/homelab/<stack>/<projname>"`
Deploy command: `docker compose -f $HOMELAB_DIR/docker-compose.yml up -d`

Use the project dir pattern when:
- The service has its own env file(s) or persistent data
- Multiple containers form a cohesive unit (e.g., app + relay + supporting service)
- Adding to the stack-level compose would make it unwieldy

---

## Traefik Rules

All Traefik rules live in `/srv/homelab/infrastructure/data/traefik/rules/`. One file per service: `<service>.yml`. Traefik hot-reloads this directory — no restart needed.

### Hostnames

| Environment | Hostname pattern |
|-------------|-----------------|
| prod | `<app>.local.fbnapps.com` |
| dev | `<app>-dev.local.fbnapps.com` |

### Rules File Management

The deploy script is the source of truth for Traefik rules. Rules files are source-controlled in the project under `deployments/`:

```
deployments/
├── prod/
│   ├── docker-compose.yml
│   ├── .env.prod
│   └── traefik.yml         # prod router only
└── dev/
    └── traefik.yml         # prod + dev routers
```

- `./deploy prod` → syncs `deployments/prod/traefik.yml` (prod router only)
- `./deploy dev` → syncs `deployments/dev/traefik.yml` (both routers)
- `./deploy prod clean` → removes the rules file entirely
- `./deploy dev clean` → reverts to `deployments/prod/traefik.yml` (prod router only)

**Never add invalid routes.** Only the routers for actively running containers should be present in the rules file at any time.

### No Exposed Ports

Services on the `proxy` network must **not** expose ports directly to the host. Traefik routes to the container by name and internal port:

```yaml
# traefik.yml
services:
  <service>-svc:
    loadBalancer:
      servers:
        - url: "http://<container-name>:<port>"
```

```yaml
# docker-compose.yml — no ports: section
services:
  <service>:
    networks:
      - proxy
```

### Health Check via Traefik

Post-deploy health checks must use the Traefik URL, not `localhost:<port>`. Services don't expose ports to the host, so `localhost` won't reach them. The health check tests the full routing path — Traefik resolution, TLS termination, container connectivity — which is what you actually want to verify.

```bash
_health_check "https://<app>.local.fbnapps.com/health"        # prod
_health_check "https://<app>-dev.local.fbnapps.com/health"     # dev
```

---

## `--no-build` Flag

Skips image build. Useful for config-only changes or restarting a service.

| Mode | `--no-build` behavior |
|------|----------------------|
| Stack-level compose | Skip build, sync config + traefik, `docker compose up -d $SERVICE_NAME` |
| Project dir | Skip build, sync config + traefik, `docker compose up -d` |
| Dev | Skip build, sync config + traefik, `docker compose up -d` |
| Local | Ignored |

**Note:** Always use `docker compose up -d`, not `docker compose restart`. `up -d` re-reads the compose file and recreates the container if config changed. `restart` only stops/starts the existing container without picking up changes.

---

## `stop` and `clean` Actions

| Action | Command | Effect |
|--------|---------|--------|
| `stop` | `docker compose stop [service]` | Stop container(s), preserve state, leave Traefik rules in place |
| `clean` | `docker compose down [service]` + traefik cleanup | Stop and remove container(s), update or remove Traefik rules |

- `stop` — container paused, Traefik route still exists (requests will fail until restarted)
- `clean` on prod — container removed, Traefik rules file deleted
- `clean` on dev — container removed, Traefik rules file reverted to prod-only
- `local` ignores both

---

## Environment Files and Secrets

Secrets and environment-specific config are never committed to the repo. The pattern:

```
project/
├── .env.example     # committed — all keys with empty/placeholder values
├── .env.prod        # gitignored — real prod secrets
├── .env.dev         # gitignored — real dev secrets (only if dev target exists)
└── .gitignore       # must include .env.prod, .env.dev
```

`deployments/` never contains real secrets. The compose files in `deployments/` reference `.env.prod` by filename only — the actual file is sourced from the project root by the deploy script.

### Syncing Env Files

Behavior depends on the homelab pattern:

**Project dir** (`homelab/<stack>/<proj>/`) — owns its own env file. Deploy script overwrites it directly:

```bash
cp "$SCRIPT_DIR/.env.prod" "$HOMELAB_DIR/.env.prod"
```

**Stack-level** (`homelab/<stack>/`) — shared `.env` contains vars for all services in the stack. Deploy script must merge, not overwrite:

1. Read each `KEY=VALUE` from the project's `.env.prod`
2. If `KEY` already exists in the shared env file — update its value in place
3. If `KEY` does not exist — append it

On `clean`, remove only that service's keys from the shared env file.

Example merge logic:

```bash
_merge_env() {
    local src="$SCRIPT_DIR/.env.prod"
    local dst="$HOMELAB_STACK/.env"
    touch "$dst"
    while IFS='=' read -r key value; do
        [[ "$key" =~ ^#.*$ || -z "$key" ]] && continue
        if grep -q "^${key}=" "$dst"; then
            sed -i "s|^${key}=.*|${key}=${value}|" "$dst"
        else
            echo "${key}=${value}" >> "$dst"
        fi
    done < "$src"
}
```

### .env.example

Keep `.env.example` up to date with every key the service needs. It is the contract for anyone setting up the project:

```bash
# Foundry Relay
RELAY_BASE_URL=http://foundry-relay:3010
RELAY_API_KEY=

# vLLM
VLLM_BASE_URL=https://vllm.local.fbnapps.com/v1
VLLM_MODEL=/models/Qwen3-14B-AWQ
```

---

## Reading Config from project.yaml

Deploy scripts may read deployment config from `.project/project.yaml`. Use stdlib Python only — **do not require pyyaml or any third-party package**.

Extract only the known keys you need using regex:

```bash
eval "$(python3 - <<'PYEOF'
import re, sys

content = open('.project/project.yaml').read()

def get(pattern):
    m = re.search(pattern, content, re.M)
    if not m:
        print(f"ERROR: could not find key in project.yaml", file=sys.stderr)
        sys.exit(1)
    return m.group(1).strip('"\'')

print('CONTAINER_PORT=' + get(r'^\s+container_port:\s+(\S+)'))
print('DEV_PORT='       + get(r'^\s+port:\s+(\S+)'))
PYEOF
)"
```

**Rules:**
- No pyyaml, no third-party parsers
- Fail explicitly (`sys.exit(1)`) if a key is missing — don't let silent misparse cause a bad deploy
- Extract only the keys you actually use

---

## Shared Library Handling in Docker Builds

Docker `COPY` cannot reference absolute paths outside the build context. For projects that depend on shared libraries (e.g., `fbnapps-logging`), use a build script to stage the dependency into a `.build/` directory before building the image.

### Build Script Pattern

```bash
# build.sh
#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$SCRIPT_DIR/.build"
cp -rn /srv/dev/tools/fbnapps-logging "$SCRIPT_DIR/.build/fbnapps-logging"

docker build -t myapp "$SCRIPT_DIR"
```

### Dockerfile Pattern

```dockerfile
COPY .build/fbnapps-logging /tmp/fbnapps-logging
RUN pip install --no-cache-dir /tmp/fbnapps-logging
```

### Notes

- `.build/` should be in `.gitignore` — it's a staging area, not source code
- The deploy script should call `build.sh` instead of `docker build` directly
- Use `cp -rn` (no-clobber) to avoid overwriting if the directory already exists
- For development, you can alternatively mount the library as a volume in your compose file

---

## Rollback

No automated rollback mechanism. To roll back: check out the previous commit, run `./deploy prod`.

---

## Compliance Checklist

A conformant deploy script MUST:

- Be named `deploy` (no extension) at project root, and be executable (`chmod +x`)
- Use `set -e` to fail fast
- Derive `SCRIPT_DIR` from `"$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`
- Accept `local|dev|prod` as first argument
- Accept `--no-build`, `stop`, `clean` as second argument
- Stub unimplemented modes with a message and `exit 1`
- Use `docker compose up -d` (never `docker compose restart`)
- Not expose ports in homelab compose files (Traefik handles routing)
- Source-control Traefik rules under `deployments/`
- Have `.env.example` committed with all required keys
- Gitignore `.env.prod` and `.env.dev`
- Print log command after successful deploy
- Pass `shellcheck` with no warnings

SHOULD:

- Include a health check after deploy (via Traefik URL)
- Use `exec` for `local` mode
- Sync Traefik rules appropriately for dev (both routers) vs prod (prod only)
- Clean up Traefik rules on `clean`

---

## Conventions

- Script is named `deploy` (no extension), lives at project root, and is executable (`chmod +x`)
- Always use `set -e` to fail fast
- Derive `SCRIPT_DIR` from `"$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"` for portable paths
- No SSH, no `docker save | ssh docker load`, no `scp` — everything is local
- No `ports:` in homelab compose files — Traefik handles all routing
- Traefik rules are source-controlled in the project, synced by the deploy script
- Health checks use Traefik URLs, not localhost
- Print log command at the end of every deploy
- `local` mode uses `exec` to replace the shell process
- Unused modes exit with a message and `exit 1`, not silently
- Deploy scripts should pass `shellcheck` with no warnings
