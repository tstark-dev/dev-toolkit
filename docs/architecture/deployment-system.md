# Deployment System Architecture

**Design principle:** Stable interfaces, simple tools, backwards compatibility.

---

## User Contract (Stable - Never Break)

```bash
dev deploy dev      # Deploy to development environment
dev deploy prod     # Deploy to production environment
```

**What this does:**
1. Reads `.project/project.yaml` for deployment config
2. Allocates port if not assigned
3. Updates service registry
4. Configures Traefik routing
5. Runs `docker-compose up -d`
6. Reports deployment status

---

## System Components

### 1. `bin/deploy` (Bash orchestrator)

**Responsibilities:**
- Parse arguments (dev/prod)
- Read project.yaml
- Allocate port if needed (call `bin/port-allocator`)
- Update service registry (call `bin/service-registry`)
- Configure Traefik (call `bin/traefik-config`)
- Run docker-compose
- Report status

**Stable contract:** Command signature never changes
**Allowed changes:** Internal implementation, helper tools, registry format

### 2. `bin/port-allocator` (Python CLI)

**Purpose:** Allocate unused ports from machine-specific ranges

**Usage:**
```bash
port-allocator --machine machine_11 --service my-service
# Output: 8001
```

**Port ranges:**
- machine_11: 8000-8999 (production services)
- machine_12: 9000-9999 (development/GPU services)

**Registry:** `~/.dev-toolkit/ports.json`
```json
{
  "machine_11": {
    "8001": "my-service",
    "8002": "api-gateway"
  },
  "machine_12": {
    "9001": "comfyui",
    "9002": "dev-my-service"
  }
}
```

### 3. `bin/service-registry` (Python CLI)

**Purpose:** Track deployed services globally

**Usage:**
```bash
service-registry add --name my-service --env prod --machine machine_11 --port 8001
service-registry list
service-registry get my-service
service-registry remove my-service --env prod
```

**Registry:** `~/dev-toolkit/registry/services.json`
```json
{
  "my-service": {
    "name": "my-service",
    "type": "web-service",
    "environments": {
      "dev": {
        "machine": "machine_12",
        "port": 9001,
        "status": "running",
        "deployed_at": "2026-01-13T23:00:00Z",
        "compose_file": "/path/to/docker-compose.dev.yml"
      },
      "prod": {
        "machine": "machine_11",
        "port": 8001,
        "status": "running",
        "deployed_at": "2026-01-13T23:05:00Z",
        "compose_file": "/path/to/docker-compose.prod.yml"
      }
    }
  }
}
```

### 4. `bin/traefik-config` (Python CLI)

**Purpose:** Generate and apply Traefik routing config

**Usage:**
```bash
traefik-config add --service my-service --hostname myservice.tylernelson.io --port 8001 --protocol http
traefik-config remove --service my-service
traefik-config list
```

**Output:** Updates Traefik dynamic config
```yaml
# /mnt/machine11/mycloud/apps/traefik/config/dynamic/my-service.yml
http:
  routers:
    my-service:
      rule: "Host(`myservice.tylernelson.io`)"
      service: my-service
      entryPoints:
        - websecure
      tls:
        certResolver: letsencrypt

  services:
    my-service:
      loadBalancer:
        servers:
          - url: "http://localhost:8001"
```

---

## Deployment Flow

### Initial Deployment (No port assigned)

```bash
$ dev deploy dev
```

**Steps:**
1. Read `.project/project.yaml` → port is `null`
2. Call `port-allocator --machine machine_12 --service my-service` → returns `9001`
3. Update `project.yaml` with assigned port
4. Call `service-registry add --name my-service --env dev --machine machine_12 --port 9001`
5. Call `traefik-config add --service my-service-dev --hostname my-service.dev.tylernelson.io --port 9001`
6. SSH to machine_12, run `docker-compose -f docker-compose.dev.yml up -d`
7. Report: "✓ Deployed my-service to dev (machine_12:9001)"

### Redeployment (Port already assigned)

```bash
$ dev deploy dev
```

**Steps:**
1. Read `.project/project.yaml` → port is `9001`
2. Update service registry status
3. SSH to machine_12, run `docker-compose -f docker-compose.dev.yml up -d --build`
4. Report: "✓ Redeployed my-service to dev (machine_12:9001)"

---

## Project Configuration Schema

**File:** `.project/project.yaml`

```yaml
type: web-service
name: my-service
service_name: my_service
created: 2026-01-13

deployment:
  protocol: http  # http | grpc
  traefik_hostname: myservice.tylernelson.io

  dev:
    machine: machine_12
    port: 9001  # null initially, assigned on first deploy

  prod:
    machine: machine_11
    port: 8001  # null initially, assigned on first deploy
```

---

## Machine Configuration

**File:** `~/dev-toolkit/config/machines.yaml`

```yaml
machines:
  machine_11:
    host: 192.168.1.11
    user: tyler
    ssh_key: ~/.ssh/id_rsa
    docker_root: /opt/mycloud/docker
    traefik_config: /mnt/machine11/mycloud/apps/traefik/config/dynamic
    port_range: [8000, 8999]
    purpose: production

  machine_12:
    host: 192.168.1.12
    user: tyler
    ssh_key: ~/.ssh/id_rsa
    docker_root: /home/tyler/docker
    traefik_config: /mnt/machine11/mycloud/apps/traefik/config/dynamic
    port_range: [9000, 9999]
    purpose: development
```

---

## Error Handling

### Port allocation fails (range exhausted)
```
[ERROR] No available ports in range 8000-8999 on machine_11
[HINT] Clean up unused services: dev cleanup <service-name>
```

### Machine unreachable
```
[ERROR] Cannot reach machine_11 (192.168.1.11)
[HINT] Verify SSH connection: ssh tyler@192.168.1.11
```

### Docker compose fails
```
[ERROR] docker-compose up failed on machine_11
[HINT] Check logs: ssh tyler@192.168.1.11 "docker logs my-service"
```

---

## Design Decisions

### Why Python CLIs instead of MCP?
- **Speed:** No LLM round-trip for deterministic operations
- **Simplicity:** Standard CLIs, no special infrastructure
- **Debugging:** Easy to test and troubleshoot
- **Portability:** Works outside Claude Code

### Why central registry?
- **Visibility:** See all deployments across machines
- **Port management:** Prevent conflicts
- **Cleanup:** Track what can be removed
- **Status:** Monitor deployment health

### Why separate dev/prod in project.yaml?
- **Clarity:** Explicit config for each environment
- **Safety:** Can't accidentally deploy dev config to prod
- **Flexibility:** Different machines, ports, settings per env

---

## Implementation Priority

1. ✅ Seed template (done)
2. ✅ Planning/implement commands (done)
3. **Next:** Port allocator CLI
4. **Then:** Service registry CLI
5. **Then:** Traefik config CLI
6. **Finally:** Deploy orchestrator
