# MEDIUM Severity Code Review Fixes

**Created:** 2026-01-20
**Status:** approved

## Goal

Address all 8 MEDIUM severity findings (M1-M8) from the comprehensive code review conducted on 2026-01-19. These improvements enhance configurability, validation, cleanup, and overall system robustness without being critical to basic functionality.

## Context

The HIGH severity findings (H1-H5) have been resolved in PR #1. The system is now production-ready for automated deployments with proper error recovery. These MEDIUM severity fixes add polish and flexibility:

- **M1**: Hardcoded internal port (9000) - makes it configurable
- **M2**: Service registry schema mismatch - standardizes naming
- **M3**: Docker networks marked external - auto-creates missing networks
- **M4**: No healthcheck validation - verifies container health after deploy
- **M5**: Template placeholders not validated - catches unresolved placeholders
- **M6**: Purge doesn't stop containers - adds container cleanup
- **M7**: Port allocator validation incomplete - bidirectional validation
- **M8**: Schema migration limited - supports remove_field and rename_field

All fixes maintain backwards compatibility with existing projects.

## Implementation Steps

### Block 1: Configuration and Schema Improvements (M1, M8)

**Goal:** Make internal port configurable and extend schema migration system

**Tasks:**

1. **M1: Add internal_port to project.yaml schema**
   - File: `templates/seed/.project/project.yaml`
   - Add `internal_port: 9000` under deployment section with comment
   - Set default to 9000 for backwards compatibility
   - **Est:** 20m

2. **M1: Update docker-compose templates to use {{INTERNAL_PORT}}**
   - File: `templates/docker-compose/machine_11.yml`
   - Replace hardcoded `9000` in healthcheck with `{{INTERNAL_PORT}}`
   - File: `templates/docker-compose/machine_12.yml`
   - Replace hardcoded `9000` in ports and healthcheck with `{{INTERNAL_PORT}}`
   - **Est:** 30m

3. **M1: Update generate_docker_compose to substitute INTERNAL_PORT**
   - File: `bin/dev` lines 314-352
   - Read `internal_port` from project.yaml (default 9000 if missing)
   - Add sed substitution for `{{INTERNAL_PORT}}` placeholder
   - **Est:** 25m

4. **M1: Update traefik-config to use configurable port**
   - File: `bin/traefik-config` lines 40-53
   - Accept `--internal-port` parameter (default 9000)
   - Replace hardcoded `:9000` with `:{internal_port}`
   - **Est:** 30m

5. **M1: Update deploy functions to pass internal_port**
   - File: `bin/dev` lines 560-627 (cmd_deploy)
   - Read `internal_port` from project.yaml
   - Pass to traefik-config as `--internal-port` parameter
   - **Est:** 20m

6. **M8: Add remove_field handler to schema migration**
   - File: `bin/dev` lines 875-888
   - Add `elif [[ "$action" == "remove_field" ]]` case
   - Use `yq_go e -i "del(.$path)"` to remove field
   - Log removal with field path
   - **Est:** 20m

7. **M8: Add rename_field handler to schema migration**
   - File: `bin/dev` lines 875-888
   - Add `elif [[ "$action" == "rename_field" ]]` case
   - Read `.changes[$i].new_path` from migration
   - Copy value from old path to new path, delete old
   - Log rename with old → new paths
   - **Est:** 30m

8. **M8: Add default case for unknown actions**
   - File: `bin/dev` lines 875-888
   - Add `else` case that logs error for unknown action
   - Exit with error code to prevent silent failures
   - **Est:** 10m

**Block 1 Total:** ~3h 5m

---

### Block 2: Deployment Validation and Cleanup (M4, M5, M6)

**Goal:** Add deployment validation and proper cleanup

**Tasks:**

1. **M5: Add placeholder validation to generate_docker_compose**
   - File: `bin/dev` lines 314-352
   - After sed substitution, check if `{{` remains in output file
   - If found, log error with unresolved placeholders and exit
   - Use grep to show which placeholders are unresolved
   - **Est:** 25m

2. **M4: Add healthcheck validation helper function**
   - File: `bin/dev` after line 309 (after preflight_check)
   - Create `wait_for_healthy()` function
   - Parameters: container_name, machine (for SSH)
   - Poll container health status for up to 30s
   - Return 0 if healthy, 1 if timeout or unhealthy
   - **Est:** 45m

3. **M4: Add healthcheck to deploy_to_machine_11**
   - File: `bin/dev` lines 380-460
   - After docker-compose up, call wait_for_healthy via SSH
   - Log "Waiting for container healthcheck..."
   - If healthcheck fails, trigger rollback
   - **Est:** 30m

4. **M4: Add healthcheck to deploy_to_machine_12**
   - File: `bin/dev` lines 467-508
   - After docker-compose up, call wait_for_healthy locally
   - Log "Waiting for container healthcheck..."
   - If healthcheck fails, trigger rollback
   - **Est:** 25m

5. **M6: Add container stop to cmd_purge**
   - File: `bin/dev` lines 760-791 (purge loop)
   - Before removing Traefik/registry/ports, stop container
   - For machine_11: SSH docker stop and docker rm
   - For machine_12: Local docker stop and docker rm
   - Use `|| true` for best-effort cleanup
   - **Est:** 35m

6. **M6: Test purge with running containers**
   - Deploy test service to dev and prod
   - Run purge command
   - Verify containers stopped and removed
   - Verify infrastructure cleaned (traefik, registry, ports)
   - **Est:** 20m

**Block 2 Total:** ~3h 0m

---

### Block 3: Infrastructure Improvements (M2, M3, M7)

**Goal:** Improve infrastructure consistency and validation

**Tasks:**

1. **M3: Add network creation helper function**
   - File: `bin/dev` after wait_for_healthy function
   - Create `ensure_network_exists()` function
   - Parameters: network_name, machine
   - Check if network exists, create if missing
   - Handle both local and remote (SSH) cases
   - **Est:** 35m

2. **M3: Call ensure_network_exists in deploy_to_machine_11**
   - File: `bin/dev` lines 380-460
   - Before docker-compose up, ensure "proxy" network exists
   - Use SSH to check/create network on remote machine
   - **Est:** 15m

3. **M3: Call ensure_network_exists in deploy_to_machine_12**
   - File: `bin/dev` lines 467-508
   - Before docker-compose up, ensure network exists
   - Network name is dev/prod based on environment
   - **Est:** 15m

4. **M2: Add project_name to service registry schema**
   - File: `bin/service-registry` lines 42-63
   - Update add_service() to accept `--project-name` parameter
   - Store both service_name and project_name in registry
   - Maintain backwards compatibility (project_name optional)
   - **Est:** 30m

5. **M2: Update bin/dev to pass project_name to registry**
   - File: `bin/dev` lines 560-627 (cmd_deploy)
   - Add `--project-name "$project_name"` to service-registry call
   - Ensures registry has both identifiers for correlation
   - **Est:** 10m

6. **M7: Add bidirectional validation to port allocator**
   - File: `bin/port-allocator` lines 177-215
   - After existing validation, add reverse check
   - Get all running containers for machine
   - Check if each container has a port allocation
   - Warn about containers without allocations
   - **Est:** 45m

7. **M7: Test bidirectional port validation**
   - Start a container manually without port allocation
   - Run port-allocator --validate
   - Verify warning appears for untracked container
   - Deploy normally and verify validation passes
   - **Est:** 20m

**Block 3 Total:** ~2h 50m

---

## Files to Change

### Core Deployment Logic
- `bin/dev` - Main changes for M1, M3, M4, M5, M6, M8
  - generate_docker_compose: Add internal_port substitution (M1), placeholder validation (M5)
  - New helpers: wait_for_healthy (M4), ensure_network_exists (M3)
  - deploy_to_machine_11/12: Healthcheck validation (M4), network creation (M3)
  - cmd_purge: Add container stop (M6)
  - cmd_update_schema: Extend migration actions (M8)

### Infrastructure Tools
- `bin/traefik-config` - Accept internal_port parameter (M1)
- `bin/service-registry` - Add project_name to schema (M2)
- `bin/port-allocator` - Bidirectional validation (M7)

### Templates
- `templates/seed/.project/project.yaml` - Add internal_port field (M1)
- `templates/docker-compose/machine_11.yml` - Use {{INTERNAL_PORT}} placeholder (M1)
- `templates/docker-compose/machine_12.yml` - Use {{INTERNAL_PORT}} placeholder (M1)

## Risks/Considerations

### Backwards Compatibility
- **M1**: Projects without internal_port default to 9000 (safe)
- **M2**: service-registry accepts project_name as optional (safe)
- **M4**: Healthcheck validation may fail on slow-starting containers
  - Mitigation: 30s timeout should be sufficient for most services
  - Containers can override healthcheck in docker-compose if needed
- **M8**: New migration actions won't break old migrations (safe)

### Breaking Changes
- None - all changes are additive or improve existing behavior

### Performance
- **M4**: Adds 0-30s delay to deployments for healthcheck validation
  - Acceptable trade-off for deployment reliability
- **M3**: Network existence check adds ~1s overhead
  - Negligible impact, prevents cryptic errors

### Edge Cases
- **M5**: May catch legitimate `{{` in shell scripts or strings
  - Unlikely in docker-compose files, validate pattern carefully
- **M7**: Bidirectional validation only warns, doesn't fail
  - Safe for initial rollout, could be made stricter later

## Testing Plan

### Block 1: Configuration and Schema
- Create new project with `dev init`, verify internal_port in project.yaml
- Deploy with custom internal_port (e.g., 8080), verify:
  - Docker-compose uses correct port in healthcheck and mapping
  - Traefik routes to correct container port
- Test schema migration with remove_field and rename_field actions
- Create test migration file, apply it, verify fields updated correctly

### Block 2: Deployment Validation
- Deploy service with missing template placeholder, verify error caught
- Deploy service, verify healthcheck validation runs and succeeds
- Deploy service with failing healthcheck, verify rollback triggered
- Deploy to both dev and prod, run purge, verify:
  - Containers stopped and removed
  - Infrastructure cleaned (ports, registry, traefik)

### Block 3: Infrastructure
- Deploy to machine with missing network, verify auto-creation
- Check service registry contains both service_name and project_name
- Start container without port allocation, verify validation warning
- Run full deployment, verify bidirectional validation passes

### Integration Testing
- Deploy existing project (backwards compatibility)
- Deploy new project with custom internal_port
- Test purge on multi-environment deployment
- Verify all validation catches issues without false positives

## Completion Criteria

- [ ] All 8 MEDIUM severity findings addressed
- [ ] All tests pass (manual verification)
- [ ] No backwards compatibility issues
- [ ] Documentation updated if needed
- [ ] Code review passed
- [ ] Merged to main branch

## Timeline Estimate

- **Block 1:** ~3h 5m (Configuration and Schema)
- **Block 2:** ~3h 0m (Validation and Cleanup)
- **Block 3:** ~2h 50m (Infrastructure Improvements)

**Total:** ~9 hours estimated

**Actual velocity from HIGH severity fixes:** 31.25x (12m actual for 6h 15m estimated)

**Predicted actual time:** ~17 minutes (if velocity holds)

**Realistic estimate:** 30-45 minutes (accounting for testing and edge cases)
