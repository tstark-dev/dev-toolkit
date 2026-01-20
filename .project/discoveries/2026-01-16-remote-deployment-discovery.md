# Remote Deployment Strategy Discovery

**Date:** 2026-01-15
**Status:** complete

---

## The Problem

`dev deploy prod` currently doesn't work for remote deployments to machine_11. It allocates ports, updates Traefik config, but doesn't actually deploy the container.

---

## Key Insights

### Where Code Lives

**All source code lives on machine_12 (.12)**
- This is where development happens (WSL2)
- All builds happen here
- No source code transferred to other machines

### Deployment Architecture

**Machine_11 (.11) - Production Infrastructure Host:**
- Runs Traefik (reverse proxy)
- Runs infrastructure containers (databases, Redis, etc.)
- Has mono docker-compose.yml for infrastructure
- Can host production application containers

**Machine_12 (.12) - Development/GPU Workstation:**
- Where WSL2 runs
- Where source code lives
- Can run both dev and prod containers
- Has GPU for specific workloads

---

## Deployment Patterns

### Dev Deploy (Always to .12)

**Behavior:**
- Build container locally on .12
- Expose port on .12 host (9000-9899 range)
- Traefik routes to `192.168.1.12:PORT` (IP:PORT)

**Example:**
- Allocate port 9500
- docker-compose.dev.yml exposes `9500:9000`
- Traefik config: `http://192.168.1.12:9500`

### Prod Deploy to .11 (Remote)

**Key Difference:** Traefik and app container on **same Docker daemon**

**Behavior:**
- Copy only docker-compose.prod.yml to .11
- Container does **NOT expose any host ports**
- Container joins Traefik's Docker network
- Traefik routes to container by **container name:port**

**Why no ports?**
- Traefik (on .11) can reach containers via shared Docker network
- No need to expose on host
- More secure (not exposed to network)

**Example:**
```yaml
# docker-compose.prod.yml (on .11)
services:
  devtest-prod:
    image: registry.example.com/devtest:latest
    container_name: devtest-prod
    networks:
      - traefik_network
    # NO ports section!

networks:
  traefik_network:
    external: true
```

**Traefik config:**
```yaml
services:
  devtest-prod-svc:
    loadBalancer:
      servers:
        - url: http://devtest-prod:9000  # Container name, not IP!
```

### Prod Deploy to .12 (Local Production)

**Key Difference:** Traefik and app container on **different Docker daemons**

**Behavior:**
- Build container locally on .12
- **MUST expose port** on .12 host (8000-8999 range for prod)
- Traefik (on .11) routes to `192.168.1.12:PORT` (IP:PORT)

**Why ports required?**
- Traefik on .11 cannot see .12 Docker containers
- Different Docker daemons, no shared network
- Must communicate over network via IP:PORT

**Example:**
```yaml
# docker-compose.prod.yml (on .12)
services:
  devtest-prod:
    build: .
    container_name: devtest-prod
    ports:
      - "${PORT:-8000}:9000"  # MUST expose port!
```

**Traefik config:**
```yaml
services:
  devtest-prod-svc:
    loadBalancer:
      servers:
        - url: http://192.168.1.12:8000  # IP:PORT, not container name!
```

**Why deploy prod to .12?**
- GPU-dependent workloads
- Testing production config locally before .11 deployment
- Services that need .12-specific resources

---

## Application Directory Structure on .11

**Decision:** Keep application deployments **separate** from infrastructure

**Infrastructure (mono docker-compose):**
```
/opt/mycloud/docker/docker-compose.yml
```
Contains: Traefik, Portainer, databases, Redis, etc.

**Applications (separate directories):**
```
/opt/mycloud/docker/
├── docker-compose.yml          # Infrastructure
├── devtest/
│   └── docker-compose.yml      # devtest prod deployment
├── pao/
│   └── docker-compose.yml      # pao prod deployment
└── another-service/
    └── docker-compose.yml
```

**Why separate?**
- Infrastructure rarely changes, managed manually
- Applications have independent lifecycles
- Easy to see what's deployed
- `dev deploy prod` only touches application directories
- Easier rollback and troubleshooting

---

## Port Allocation Summary

| Environment | Machine | Port Range | Exposed? | Traefik Target |
|------------|---------|------------|----------|----------------|
| Dev        | .12     | 9000-9899  | Yes      | IP:PORT        |
| Prod       | .11     | N/A        | No       | container:9000 |
| Prod       | .12     | 8000-8999  | Yes      | IP:PORT        |

---

## Docker Compose File Requirements

### docker-compose.dev.yml (always .12)
```yaml
services:
  <service>-dev:
    build: .
    container_name: <service>-dev
    user: "1000:1000"
    ports:
      - "${PORT:-9900}:9000"  # Always expose port
    restart: unless-stopped
```

### docker-compose.prod.yml (for .11)
```yaml
services:
  <service>-prod:
    image: <registry>/<service>:latest
    container_name: <service>-prod
    user: "1000:1000"
    networks:
      - traefik_network
    # NO ports section
    restart: unless-stopped

networks:
  traefik_network:
    external: true
```

### docker-compose.prod.yml (for .12)
```yaml
services:
  <service>-prod:
    image: <service>-prod  # Reference pre-built image
    container_name: <service>-prod
    user: "1000:1000"
    ports:
      - "${PORT:-8000}:9000"  # MUST expose port
    restart: unless-stopped
```

---

## Traefik Configuration Requirements

### For .11 deployments
```yaml
http:
  services:
    <service>-prod-svc:
      loadBalancer:
        servers:
          - url: http://<container-name>:9000
```

### For .12 deployments (dev or prod)
```yaml
http:
  services:
    <service>-<env>-svc:
      loadBalancer:
        servers:
          - url: http://192.168.1.12:<allocated-port>
```

---

## Implementation Implications

1. **docker-compose.prod.yml structure varies by machine**
   - Must detect target machine in planning
   - Generate appropriate compose file structure

2. **Port allocation logic:**
   - .11 prod: Skip port allocation entirely
   - .12 prod: Allocate from 8000-8999 range
   - .12 dev: Allocate from 9000-9899 range

3. **Traefik config generation:**
   - Check deployment.prod.machine in project.yaml
   - If machine_11: Use container name
   - If machine_12: Use IP:PORT

4. **Deployment execution:**
   - .11: SSH to machine, copy compose file, docker-compose up
   - .12: Local docker-compose up (like dev deploy)

5. **Image registry needed for .11:**
   - Can't build on .11 (no source code)
   - Must push image to registry from .12
   - .11 pulls from registry

---

## Implementation Decision: Image Transfer Strategy

**Chosen approach:** Docker save/tar transfer via SMB mount

**Rationale:**
- No external registry dependency (no maintenance, no credentials, no network setup)
- Works with existing SMB infrastructure
- Simple, deterministic workflow
- Adequate for small-scale deployments (single user, few services)
- Direct file system access for debugging

**Implementation details:**
```bash
# Build image locally on machine_12
docker build -t service-name .

# Save to tar via SMB mount
docker save service-name > /mnt/machine11/mycloud/docker/service-name/image.tar

# Load on machine_11 via SSH
ssh tyler@192.168.1.11 "docker load < /opt/mycloud/docker/service-name/image.tar"

# Start container
ssh tyler@192.168.1.11 "cd /opt/mycloud/docker/service-name && docker-compose up -d"
```

**Trade-offs accepted:**
- No automatic versioning (manual via tar filename if needed)
- No delta transfers (full image each time)
- Larger transfer size than registry deltas
- SMB mount dependency
- Manual rollback (keep old tar files, load previous version)

**Why this is acceptable:**
- Deployment frequency is low (weekly/monthly, not continuous)
- Services are small (<500MB images typically)
- SMB mount is reliable and already required for Traefik config
- Simplicity outweighs registry benefits at current scale

**Deferred decisions:**
- Environment variables: TBD when first service needs secrets
- Image tagging: Current approach uses container name, no tags
- Rollback: Keep tar files, manual docker load of previous version if needed

---

## Implementation Summary

Completed implementation includes:
1. ✓ Port allocation architecture (machine_11 no ports, machine_12 dev/prod ranges)
2. ✓ Docker compose templates for both machines
3. ✓ Traefik config generation (container name vs IP:PORT)
4. ✓ Remote deployment via docker save/load + SSH
5. ✓ Service registry tracking
6. ✓ Network configuration (traefik_network)

System is operational and in production use.
