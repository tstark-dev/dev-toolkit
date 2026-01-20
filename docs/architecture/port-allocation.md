# Port Allocation Strategy

## Port Ranges

### Production (machine_11)
- **Range:** 8000-8999
- **Managed by:** port-allocator
- **Purpose:** Production deployments

### Development (machine_12)
- **Range:** 9000-9899
- **Managed by:** port-allocator
- **Purpose:** Development deployments

### Local Testing
- **Range:** 9900-9999
- **Not managed** - for local docker-compose testing
- **Purpose:** Build and test containers before deploying

## Container Internal Ports

All services use **port 9000** internally. This is the standard and should not change.

## Docker Compose Configuration

All compose files should use this pattern:

```yaml
services:
  my-service:
    build: .
    ports:
      - "${PORT:-9900}:9000"
```

**Explanation:**
- `9000` - Internal container port (fixed)
- `${PORT:-9900}` - External port
  - During local testing: Uses 9900 (default)
  - During deployment: Deploy system sets PORT env var to allocated port

## Local Testing Workflow

```bash
# Test locally on port 9900
docker-compose -f docker-compose.dev.yml up

# Deploy to dev (gets allocated port from 9000-9899 range)
dev deploy dev
```

## Port Allocation Process

1. Check if service already has a port in project.yaml
2. If null, call `port-allocator --machine <machine> --service <name>`
3. Port allocator finds first unused port in range
4. Updates project.yaml with allocated port
5. Registers in service registry
6. Passes PORT env var to docker-compose

## Reserved Ports

The local testing range (9900-9999) is not tracked by the port allocator. These ports are available for ad-hoc local testing and won't conflict with deployed services.
