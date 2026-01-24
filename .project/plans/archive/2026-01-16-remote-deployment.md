# Remote Deployment Implementation Plan

**Date:** 2026-01-16
**Status:** completed

---

## Overview

Implement full deployment automation for all environments:
- Dev deploys to .12 (current behavior, ensure working)
- Prod deploys to .12 (build locally, expose port, Traefik routes via IP:PORT)
- Prod deploys to .11 (build on .12, transfer via SMB, load on .11, Traefik routes via container name)

---

## Architecture Summary

### Deployment Matrix

| Environment | Machine | Build Location | Image Transfer | Port Exposed | Traefik Target |
|-------------|---------|----------------|----------------|--------------|----------------|
| Dev         | .12     | .12 local      | N/A (local)    | Yes (9000-9899) | IP:PORT |
| Prod        | .12     | .12 local      | N/A (local)    | Yes (8000-8999) | IP:PORT |
| Prod        | .11     | .12 local      | tar via SMB    | No           | container:9000 |

### Key Decisions (from discovery)

1. **Image registry:** NOT NEEDED - use docker save/load via SMB mount
2. **Image naming:** Static `<service>-<env>` (e.g., `devtest-prod`)
3. **Build workflow:** Integrated into `dev deploy <env>` (always builds)

---

## Implementation Steps

### Step 1: Update `bin/traefik-config` to Support Container Names

**Current behavior:** Always generates `url: http://<IP>:<PORT>`

**New behavior:** Check deployment target and generate accordingly:
- If machine_12: `url: http://192.168.1.12:<PORT>`
- If machine_11: `url: http://<container-name>:9000`

**Files to modify:**
- `bin/traefik-config`

**Implementation:**
```python
# In traefik-config script
def generate_service_url(machine, container_name, port, protocol):
    if machine == "machine_11":
        # Container on same Docker daemon as Traefik
        return f"{protocol}://{container_name}:9000"
    else:
        # Container on different machine
        machine_ip = get_machine_ip(machine)  # e.g., 192.168.1.12
        return f"{protocol}://{machine_ip}:{port}"
```

**Changes needed:**
- Add `--container-name` parameter to traefik-config CLI
- Read machine IP from `config/machines.yaml`
- Detect machine type and generate appropriate URL

---

### Step 2: Update Port Allocation Logic in `bin/dev`

**Current behavior:** Always allocates port for all deployments

**New behavior:**
- Dev to .12: Allocate from 9000-9899
- Prod to .12: Allocate from 8000-8999
- Prod to .11: Skip port allocation (set to `null` or skip entirely)

**Files to modify:**
- `bin/dev` (cmd_deploy function)

**Implementation:**
```bash
# In cmd_deploy()
if [[ "$machine" == "machine_11" ]]; then
    # No port needed - Traefik uses container name
    port="null"
else
    # Allocate port if not assigned
    if [[ "$port" == "null" ]]; then
        log_info "Allocating port on $machine..."
        port=$("$TOOLKIT_DIR/bin/port-allocator" --machine "$machine" --service "${service_name}-${env}")
        yq_go e -i ".deployment.$env.port = $port" .project/project.yaml
        log_success "Allocated port $port"
    fi
fi
```

---

### Step 3: Implement Deployment Logic for .11

**New function in `bin/dev`:** `deploy_to_machine_11()`

**Flow:**
1. Build image on .12: `docker build -t <service>-prod .`
2. Create deployment directory on .11 via SMB: `/mnt/machine11/mycloud/docker/<service>/`
3. Save image to tar: `docker save <service>-prod > /mnt/machine11/mycloud/docker/<service>/<service>-prod.tar`
4. Copy docker-compose.prod.yml to same directory
5. Load image on .11: `ssh tyler@192.168.1.11 "docker load < /opt/mycloud/docker/<service>/<service>-prod.tar"`
6. Start container: `ssh tyler@192.168.1.11 "cd /opt/mycloud/docker/<service> && docker-compose up -d"`

**Files to modify:**
- `bin/dev` (add deploy_to_machine_11 function)

**Implementation:**
```bash
deploy_to_machine_11() {
    local service_name="$1"
    local env="$2"
    local container_name="${service_name}-${env}"
    local image_name="${service_name}-${env}"

    # Get machine config
    local host=$(yq_go e ".machines.machine_11.host" "$TOOLKIT_DIR/config/machines.yaml")
    local user=$(yq_go e ".machines.machine_11.user" "$TOOLKIT_DIR/config/machines.yaml")
    local remote_docker_base=$(yq_go e ".machines.machine_11.docker_path" "$TOOLKIT_DIR/config/machines.yaml")
    local smb_mount="/mnt/machine11/mycloud/docker"

    # Build image locally
    log_info "Building image: $image_name"
    docker build -t "$image_name" . || {
        log_error "Failed to build image"
        exit 1
    }

    # Create deployment directory via SMB
    local deploy_dir="$smb_mount/$service_name"
    mkdir -p "$deploy_dir" || {
        log_error "Failed to create deployment directory"
        exit 1
    }

    # Save image to tar
    log_info "Saving image to $deploy_dir/${image_name}.tar"
    docker save "$image_name" > "$deploy_dir/${image_name}.tar" || {
        log_error "Failed to save image"
        exit 1
    }

    # Copy docker-compose file
    cp "docker-compose.${env}.yml" "$deploy_dir/docker-compose.yml" || {
        log_error "Failed to copy docker-compose file"
        exit 1
    }

    # Load image on remote
    log_info "Loading image on $host..."
    ssh "${user}@${host}" "docker load < ${remote_docker_base}/${service_name}/${image_name}.tar" || {
        log_error "Failed to load image on remote"
        exit 1
    }

    # Start container on remote
    log_info "Starting container on $host..."
    ssh "${user}@${host}" "cd ${remote_docker_base}/${service_name} && docker-compose up -d" || {
        log_error "Failed to start container on remote"
        exit 1
    }

    log_success "Deployed $service_name to $env on $host"
}
```

---

### Step 4: Implement Deployment Logic for .12

**New function in `bin/dev`:** `deploy_to_machine_12()`

**Flow:**
1. Build image locally: `docker build -t <service>-<env> .`
2. Start container with port: `PORT=<allocated> docker-compose -f docker-compose.<env>.yml up -d`

**Files to modify:**
- `bin/dev` (add deploy_to_machine_12 function, refactor existing local deploy)

**Implementation:**
```bash
deploy_to_machine_12() {
    local service_name="$1"
    local env="$2"
    local port="$3"
    local image_name="${service_name}-${env}"

    # Build image locally
    log_info "Building image: $image_name"
    docker build -t "$image_name" . || {
        log_error "Failed to build image"
        exit 1
    }

    # Start container locally
    log_info "Starting container..."
    PORT=$port docker-compose -f "docker-compose.${env}.yml" up -d || {
        log_error "Failed to start container"
        exit 1
    }

    log_success "Deployed $service_name to $env on machine_12:$port"
}
```

---

### Step 5: Update `cmd_deploy()` to Route to Correct Deployment Function

**Current code:** Always deploys locally

**New code:** Check target machine and route accordingly

**Files to modify:**
- `bin/dev` (cmd_deploy function)

**Implementation:**
```bash
cmd_deploy() {
    local env="$1"

    # ... existing validation and port allocation code ...

    # Update service registry
    local compose_file="$(pwd)/docker-compose.${env}.yml"
    "$TOOLKIT_DIR/bin/service-registry" add "${service_name}" \
        --env "$env" \
        --machine "$machine" \
        --port "$port" \
        --compose "$compose_file"

    # Configure Traefik routing
    if [[ "$hostname" != "null" ]]; then
        "$TOOLKIT_DIR/bin/traefik-config" upsert \
            --project "$project_name" \
            --env "$env" \
            --hostname "$hostname" \
            --port "$port" \
            --protocol "$protocol" \
            --machine "$machine" \
            --container-name "${service_name}-${env}"  # NEW parameter
    fi

    # Deploy based on target machine
    log_info "Deploying to $machine..."
    if [[ "$machine" == "machine_11" ]]; then
        deploy_to_machine_11 "$service_name" "$env"
    elif [[ "$machine" == "machine_12" ]]; then
        deploy_to_machine_12 "$service_name" "$env" "$port"
    else
        log_error "Unknown machine: $machine"
        exit 1
    fi

    # Show deployment info
    echo ""
    if [[ "$hostname" != "null" ]]; then
        echo "Service URL: https://$hostname"
    fi
    if [[ "$port" != "null" ]]; then
        echo "Local URL: http://localhost:$port"
    fi
    echo ""
}
```

---

### Step 6: Update `cmd_undeploy()` for Remote

**Current behavior:** Only stops local containers

**New behavior:** Detect machine and undeploy accordingly

**Files to modify:**
- `bin/dev` (cmd_undeploy function)

**Implementation:**
```bash
cmd_undeploy() {
    local env="$1"

    # ... existing validation and config loading ...

    log_info "Undeploying $project_name from $env environment"

    # Stop container based on machine
    if [[ "$machine" == "machine_11" ]]; then
        # Remote undeploy
        local host=$(yq_go e ".machines.machine_11.host" "$TOOLKIT_DIR/config/machines.yaml")
        local user=$(yq_go e ".machines.machine_11.user" "$TOOLKIT_DIR/config/machines.yaml")
        local remote_docker_base=$(yq_go e ".machines.machine_11.docker_path" "$TOOLKIT_DIR/config/machines.yaml")

        ssh "${user}@${host}" "cd ${remote_docker_base}/${service_name} && docker-compose down" 2>/dev/null || true
        log_success "Stopped container on $host"

        # Optionally remove image and tar (cleanup)
        # ssh "${user}@${host}" "docker rmi ${service_name}-${env}" 2>/dev/null || true
        # rm -f "/mnt/machine11/mycloud/docker/${service_name}/${service_name}-${env}.tar" 2>/dev/null || true

    elif [[ "$machine" == "machine_12" ]]; then
        # Local undeploy
        docker-compose -f "docker-compose.${env}.yml" down 2>/dev/null || true
        log_success "Stopped container locally"
    fi

    # ... rest of existing cleanup (registry, traefik, port deallocation) ...
}
```

---

### Step 7: Update `config/machines.yaml`

**Add new fields:**
- `ip` - Machine IP address for Traefik config generation
- `docker_path` - Path to docker directory on remote machine

**Files to modify:**
- `config/machines.yaml`

**Updated structure:**
```yaml
machines:
  machine_11:
    host: "192.168.1.11"
    user: "tyler"
    ip: "192.168.1.11"
    docker_path: "/opt/mycloud/docker"
    port_range:
      start: 8000
      end: 8999

  machine_12:
    host: "192.168.1.12"
    user: "tyler"
    ip: "192.168.1.12"
    docker_path: "/opt/mycloud/docker"  # not used for local, but consistent
    port_range:
      start: 9000
      end: 9899
```

---

### Step 8: Update Planning Command to Generate Correct docker-compose Files

**Current behavior:** Generates same docker-compose.prod.yml regardless of target machine

**New behavior:** Generate different docker-compose.prod.yml based on `deployment.prod.machine`

**Files to modify:**
- `standards/commands/planning.md`

**Add section:**
```markdown
### Docker Compose File Generation Based on Target Machine

**For prod deployments, check deployment.prod.machine in project.yaml:**

**If machine_11:**
```yaml
services:
  <service>-prod:
    image: <service>-prod  # Name matches built image
    container_name: <service>-prod
    user: "1000:1000"
    networks:
      - traefik_network
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s

networks:
  traefik_network:
    external: true
```

**If machine_12:**
```yaml
services:
  <service>-prod:
    image: <service>-prod  # Name matches built image
    container_name: <service>-prod
    user: "1000:1000"
    ports:
      - "${PORT:-8000}:9000"
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:9000/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 10s
```

**Key differences:**
- Both use `image:` (build happens before docker-compose up)
- machine_11: Has `networks:` section, NO ports
- machine_12: Has `ports:` section, NO networks
```

---

## Files Modified Summary

1. **bin/dev** - Main deployment orchestration
   - Add `deploy_to_machine_11()` function
   - Add `deploy_to_machine_12()` function
   - Update `cmd_deploy()` to route based on machine
   - Update `cmd_undeploy()` for remote machines

2. **bin/traefik-config** - Traefik configuration generation
   - Add `--container-name` parameter
   - Add `--machine` parameter
   - Generate container name URLs for machine_11
   - Generate IP:PORT URLs for machine_12

3. **config/machines.yaml** - Machine configuration
   - Add `ip` field
   - Add `docker_path` field

4. **standards/commands/planning.md** - Planning command spec
   - Add docker-compose generation logic based on target machine
   - Document machine_11 vs machine_12 compose file differences

---

## Testing Plan

### Test 1: Dev Deploy to .12 (Baseline)
```bash
cd ~/projects/sandbox/devtest
dev undeploy dev  # cleanup if exists
dev deploy dev
# Verify: Container running, port exposed, Traefik config correct
curl http://devtest-dev.local.fbnapps.com/catfood
```

### Test 2: Prod Deploy to .12
```bash
cd ~/projects/sandbox/devtest
# Update project.yaml: deployment.prod.machine = machine_12
dev deploy prod
# Verify: Container running, port 8000-8999, Traefik config uses IP:PORT
curl http://devtest.local.fbnapps.com/catfood
```

### Test 3: Prod Deploy to .11
```bash
cd ~/projects/sandbox/devtest
# Update project.yaml: deployment.prod.machine = machine_11
dev deploy prod
# Verify: Image transferred, container on .11, Traefik uses container name
ssh tyler@192.168.1.11 "docker ps | grep devtest-prod"
curl http://devtest.local.fbnapps.com/catfood
```

### Test 4: Undeploy from .11
```bash
dev undeploy prod
# Verify: Container stopped on .11, Traefik config removed, port deallocated
ssh tyler@192.168.1.11 "docker ps | grep devtest-prod"  # Should be empty
```

---

## Edge Cases & Error Handling

1. **SMB mount not available**
   - Check `/mnt/machine11/mycloud/` exists before deploy
   - Error message: "SMB mount not available, cannot deploy to machine_11"

2. **SSH connection fails**
   - Catch SSH errors and show clear message
   - Error message: "Cannot connect to machine_11 via SSH"

3. **Docker load fails on .11**
   - Image tar might be corrupted
   - Error message: "Failed to load image on machine_11, check tar file"

4. **Port already in use on .12**
   - Docker compose will fail to bind
   - Error message: "Port $PORT already in use, deallocate or change"

5. **Traefik network doesn't exist on .11**
   - Container won't start
   - Pre-check: SSH and verify traefik_network exists
   - Error message: "traefik_network not found on machine_11"

---

## Rollback Strategy

**If deployment fails:**
1. `dev undeploy <env>` - Stops and cleans up
2. Fix issue
3. `dev deploy <env>` again

**If need to revert to previous version:**
1. Checkout previous git commit
2. `dev deploy <env>` - Rebuilds from old code

**For .11 specifically:**
- Old tar files remain in deployment directory
- Could manually load old tar and restart if needed
- Future enhancement: Keep timestamped tars for quick rollback

---

## Future Enhancements (Not in This Plan)

1. **Multi-architecture builds** - Support arm64 if needed
2. **Health check before marking deploy successful** - Wait for /health to respond
3. **Deployment history** - Track what was deployed when
4. **Automated rollback** - One command to revert to last working deploy
5. **Parallel deployments** - Deploy to multiple machines simultaneously
6. **Deployment locks** - Prevent concurrent deploys of same service

---

## Success Criteria

- ✅ Dev deploys to .12 work (existing behavior preserved)
- ✅ Prod deploys to .12 work (build, expose port, Traefik routes via IP:PORT)
- ✅ Prod deploys to .11 work (build, transfer, load, start, Traefik routes via container name)
- ✅ Undeploy works for both .11 and .12
- ✅ Port allocation skipped for .11, works for .12
- ✅ Traefik config correct for both scenarios
- ✅ No registry needed (docker save/load works)

---

**Status:** Approved
