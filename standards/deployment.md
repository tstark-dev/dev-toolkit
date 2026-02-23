# Deployment Standard

Every deployable project includes a `deploy` script at the project root. This script is the single entry point for all deployment operations. It is self-contained — no external tooling or framework required.

## Script Interface

```
./deploy <local|dev|prod> [--no-build|stop|clean]
```

| Argument | Required | Description |
|----------|----------|-------------|
| `local` | Yes (one of three) | Run directly without containerization |
| `dev` | Yes (one of three) | Deploy container to dev environment (always 192.168.1.12) |
| `prod` | Yes (one of three) | Deploy container to prod environment (.11 or .12 per project) |
| `--no-build` | No | Skip image build; sync config and restart only (ignored for `local`) |
| `stop` | No | Stop the container(s) without removing them |
| `clean` | No | Stop and remove the container(s) |

Projects that don't implement all three modes should accept all values but stub unused ones with a helpful message and `exit 1`.

## Script Template

```bash
#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Project-specific config ---
PROD_HOST="tyler@192.168.1.11"     # or 192.168.1.12 for GPU-dependent services
IMAGE_NAME="<service>:latest"
SERVICE_NAME="<service>"

# Standalone compose: project owns its compose file
PROD_DIR="/opt/mycloud/docker/<service>"

# Shared compose: service defined in host's main compose file
# PROD_COMPOSE_DIR="/opt/mycloud/docker"

usage() {
    echo "Usage: ./deploy <local|dev|prod> [--no-build|stop|clean]"
    exit 1
}

if [ -z "$1" ]; then
    usage
fi

ENV="$1"
ACTION="$2"

case "$ENV" in
    local)
        # Run directly, no container
        # Example: exec python run_web.py
        # Example: exec npm run dev
        ;;
    dev)
        case "$ACTION" in
            stop)
                docker compose -f docker-compose.dev.yml stop
                ;;
            clean)
                docker compose -f docker-compose.dev.yml down
                ;;
            *)
                # Container deploy to 192.168.1.12 (local machine)
                ;;
        esac
        ;;
    prod)
        case "$ACTION" in
            stop)
                ssh "$PROD_HOST" "cd $PROD_DIR && docker compose stop"
                ;;
            clean)
                ssh "$PROD_HOST" "cd $PROD_DIR && docker compose down"
                ;;
            *)
                # Container deploy to prod host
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

Runs the project directly on the current machine without containerization. Intended for active development — edit code, refresh, see changes.

- Should `exec` the process so Ctrl+C works naturally
- No Docker involved
- Example: `exec python run_web.py`, `exec npm run dev`
- `--no-build` is ignored

### `dev` — Container on Machine 12

Builds and runs a containerized version on 192.168.1.12 (the dev/GPU workstation). Since dev always targets the local machine, no SSH or image transfer is needed.

Deploy flow:
1. `docker build -t $IMAGE_NAME .` (skip if `--no-build`)
2. `docker compose -f docker-compose.dev.yml up -d` (or `docker run`)
3. Print access URL / log command

Key characteristics:
- Everything runs locally — no SSH, no `docker save`, no `scp`
- Uses a dev-specific compose file (`docker-compose.dev.yml`) or inline `docker run`
- Ports, volumes, and env vars are defined in the compose file or script
- `--no-build` skips the build step, uses the cached image, and just restarts

### `prod` — Container on Production Host

Builds locally and deploys to the production host. The target machine is project-specific:

| Target | When |
|--------|------|
| 192.168.1.11 | Default — main Docker host |
| 192.168.1.12 | Services requiring GPU access |

---

## Deployment Models

### Standalone Compose

The project owns its compose file and deploys it to a dedicated directory on the target host. Used when the service has its own env files, volumes, or multi-container setup.

Directory structure:

```
project/
├── deploy
├── Dockerfile
└── deployments/
    └── prod/
        ├── docker-compose.yml
        ├── .env.prod
        └── *.env.prod          # service-specific env files
```

Prod deploy flow:
1. `docker build` locally
2. `scp` compose file + env files to `PROD_HOST:PROD_DIR/`
3. `docker save | ssh docker load` to transfer image
4. `ssh "cd $PROD_DIR && docker compose up -d --remove-orphans"`

### Shared Compose

The service is defined in the host's main `docker-compose.yml` (e.g., `/opt/mycloud/docker/docker-compose.yml`). No compose file or env files to sync — only the image changes.

Directory structure:

```
project/
├── deploy
└── Dockerfile
```

Prod deploy flow:
1. `docker build` locally
2. `docker save | ssh docker load` to transfer image
3. `ssh "cd $PROD_COMPOSE_DIR && docker compose up -d $SERVICE_NAME"`

Key differences from standalone:
- No `scp` step (nothing to sync)
- No `--remove-orphans` (shared compose, don't touch other services)
- Target a specific `$SERVICE_NAME` in the `up` command

---

## `--no-build` Flag

Skips image build and transfer. Useful for config-only changes or restarting a service.

| Mode | `--no-build` behavior |
|------|----------------------|
| Standalone | Skip build/transfer, still `scp` config files, then `docker compose up -d --remove-orphans` |
| Shared | Skip build/transfer, then `docker compose up -d $SERVICE_NAME` |
| Dev | Skip build, use cached image, `docker compose up -d` |
| Local | Ignored |

**Note:** Always use `docker compose up -d`, not `docker compose restart`. `up -d` re-reads the compose file and recreates containers if config changed. `restart` only stops/starts the existing container without picking up changes.

---

## `stop` and `clean` Actions

Lifecycle management for running containers. Passed as the second argument after the environment.

| Action | Command | Effect |
|--------|---------|--------|
| `stop` | `docker compose stop` | Stop container(s), preserve state |
| `clean` | `docker compose down` | Stop and remove container(s) |

- `stop` is useful for temporarily pausing a service without losing the container
- `clean` removes the container entirely — next deploy creates a fresh one
- Both actions work for `dev` and `prod` environments
- `local` mode ignores these (no container to manage)
- For shared compose prod deployments, target the specific service: `docker compose stop $SERVICE_NAME`

---

## Reading Config from project.yaml

Deploy scripts may read deployment config from `.project/project.yaml`. Use stdlib Python only — **do not require pyyaml or any third-party package**.

Rather than a general YAML parser, extract only the known keys you need using regex. This is honest about what it's doing and has no hidden failure modes from structural assumptions:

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

print('PROD_PORT='      + get(r'^\s+prod_port:\s+(\S+)'))
print('DEV_PORT='       + get(r'^\s+dev_port:\s+(\S+)'))
print('CONTAINER_PORT=' + get(r'^\s+container_port:\s+(\S+)'))
print('PROD_TARGET='    + get(r'^\s+target:\s+(\S+)'))
PYEOF
)"
```

**Rules:**
- No pyyaml, no third-party parsers
- Fail explicitly (`sys.exit(1)`) if a key is missing — don't let silent misparse cause a bad deploy
- Extract only the keys you actually use

---

## SSH Remote Commands

`set -e` catches local failures, but remote commands need care. Always chain remote commands with `&&` so failures propagate:

```bash
# Good — if cd fails, docker compose never runs
ssh "$PROD_HOST" "cd $PROD_DIR && docker compose up -d"

# Bad — cd failure is swallowed, docker compose runs in wrong directory
ssh "$PROD_HOST" "cd $PROD_DIR; docker compose up -d"
```

The exit code of the last command in the SSH string is what `set -e` sees. Keep the critical command last.

---

## Post-Deploy Verification (Recommended)

For services with an HTTP endpoint, add a health check after deploy:

```bash
echo "Verifying deployment..."
sleep 3
STATUS=$(curl -s -o /dev/null -w '%{http_code}' "http://$PROD_HOST:<port>/health")
if [ "$STATUS" = "200" ]; then
    echo "Health check passed"
else
    echo "WARNING: Health check returned $STATUS"
fi
```

This is optional but recommended. Not all services expose HTTP endpoints.

---

## Rollback

No automated rollback mechanism. To roll back: check out the previous commit, run `./deploy prod`.

---

## Conventions

- Script is named `deploy` (no extension), lives at project root, and is executable (`chmod +x`)
- Always use `set -e` to fail fast
- Derive `SCRIPT_DIR` from script location for portable paths
- Image transfer uses `docker save | ssh docker load` (no registry)
- Print log command at the end: `echo "Logs: ssh $PROD_HOST 'cd $DIR && docker compose logs -f'"`
- `local` mode uses `exec` to replace the shell process
- Unused modes exit with a message and `exit 1`, not silently
