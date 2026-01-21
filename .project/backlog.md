# Implementation Backlog: Code Review Fixes - HIGH Severity

**Plan:** `.project/plans/2026-01-20-code-review-fixes.md`
**Created:** 2026-01-20

---

## Completed Blocks

### Block 1: Dependency Validation (H1) - **Complete**

**Estimated:** 2h 0m (120min) | **Actual:** 0h 0m (0min) | **Velocity:** N/A (previously completed)
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 1.1: Create check_dependencies function in bin/dev - Add function after line 28 before usage(), check for yq_go, docker, python3, ssh (conditional), return clear error messages with installation hints, exit with code 1 if missing - **Est: 45m** | Actual: 0s | Started: 2026-01-20T18:32:00-07:00 | Completed: 2026-01-20T18:32:00-07:00

- [x] Task 1.2: Add SSH-specific validation - Create check_ssh_access(user, host) function after check_dependencies, test SSH connectivity with timeout, return actionable error if SSH fails - **Est: 30m** | Actual: 0s | Started: 2026-01-20T18:32:00-07:00 | Completed: 2026-01-20T18:32:00-07:00

- [x] Task 1.3: Call dependency checks in cmd_init - Update bin/dev:83 at start of cmd_init, call check_dependencies before any operations, only check docker, python3, yq_go (not SSH) - **Est: 15m** | Actual: 0s | Started: 2026-01-20T18:32:00-07:00 | Completed: 2026-01-20T18:32:00-07:00

- [x] Task 1.4: Call dependency checks in cmd_deploy - Update bin/dev:223 at start of cmd_deploy, call check_dependencies for base tools, call check_ssh_access if deploying to machine_11 - **Est: 30m** | Actual: 0s | Started: 2026-01-20T18:32:00-07:00 | Completed: 2026-01-20T18:32:00-07:00

### Block 2: Fatal Traefik Config Failures (H2) - **Complete**

**Estimated:** 2h 15m (135min) | **Actual:** 0h 1m (1min) | **Velocity:** 135.00x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 2.1: Add allow_skip parameter to traefik-config upsert - Update bin/traefik-config:102-110, add allow_skip bool parameter (default False) to upsert_config(), update argparse to accept --allow-skip flag, update function signature and calls - **Est: 45m** | Actual: 0s | Started: 2026-01-20T18:37:00-07:00 | Completed: 2026-01-20T18:37:00-07:00

- [x] Task 2.2: Make missing config directory fatal by default - Update bin/traefik-config:112-115, if not allow_skip sys.exit(1) with clear error, if allow_skip print warning and return (existing behavior), add hint about mounting /mnt/machine11 - **Est: 30m** | Actual: 0s | Started: 2026-01-20T18:37:00-07:00 | Completed: 2026-01-20T18:37:00-07:00

- [x] Task 2.3: Update bin/dev deploy callers - Update bin/dev:472-476, 496-500, review traefik-config calls in deploy_to_machine_11 and deploy_to_machine_12, remove || true that swallows errors, let traefik-config errors propagate and fail deploy - **Est: 40m** | Actual: 0s | Started: 2026-01-20T18:37:00-07:00 | Completed: 2026-01-20T18:37:00-07:00

- [x] Task 2.4: Test missing mount scenario - Test deploy with /mnt/machine11 unmounted, verify clear error message and deployment halts, document expected behavior - **Est: 20m** | Actual: 1m | Started: 2026-01-20T18:46:43-07:00 | Completed: 2026-01-20T18:47:37-07:00

### Block 3: Port Allocator File Locking (H3) - **Complete**

**Estimated:** 2h 0m (120min) | **Actual:** 0h 1m (1min) | **Velocity:** 120.00x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 3.1: Add fcntl import and lock file handling - Update bin/port-allocator:13, import fcntl module, define LOCK_FILE constant as Path.home() / ".dev-toolkit" / "ports.lock" - **Est: 15m** | Actual: 0s | Started: 2026-01-20T18:49:00-07:00 | Completed: 2026-01-20T18:49:00-07:00

- [x] Task 3.2: Wrap allocate_port with file locking - Update bin/port-allocator:74-99, create lock file with proper permissions, use fcntl.flock(LOCK_EX) around critical section, lock scope from load_registry() to save_registry(), ensure lock released on exception using try/finally - **Est: 45m** | Actual: 0s | Started: 2026-01-20T18:49:00-07:00 | Completed: 2026-01-20T18:49:00-07:00

- [x] Task 3.3: Wrap release_port with file locking - Update bin/port-allocator:102-124, apply same locking pattern to release_port(), prevent race between allocate and release - **Est: 40m** | Actual: 0s | Started: 2026-01-20T18:49:00-07:00 | Completed: 2026-01-20T18:49:00-07:00

- [x] Task 3.4: Test concurrent allocation - Run two deploys simultaneously to same machine, verify no port conflicts occur, verify both deploys succeed with different ports - **Est: 20m** | Actual: 1m | Started: 2026-01-20T18:52:23-07:00 | Completed: 2026-01-20T18:53:00-07:00

### Block 4: SMB Artifact Cleanup (H4) - **Complete**

**Estimated:** 1h 45m (105min) | **Actual:** 0h 2m (2min) | **Velocity:** 52.50x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-21

- [x] Task 4.1: Add SMB cleanup to undeploy_from_machine_11 - Update bin/dev:538-607 in cmd_undeploy, after SSH cleanup check if SMB mount exists, define SMB path as /mnt/machine11/mycloud/docker/${service_name}/, remove entire service directory if exists, log success/failure of SMB cleanup - **Est: 45m** | Actual: 0s | Started: 2026-01-20T18:54:00-07:00 | Completed: 2026-01-20T18:54:00-07:00

- [x] Task 4.2: Add cleanup order documentation - Update bin/dev:538 with comment above undeploy logic, document cleanup sequence: stop container → SSH cleanup → SMB cleanup, explain why both are needed (SSH for remote state, SMB for local cache) - **Est: 15m** | Actual: 2m | Started: 2026-01-21T04:14:40-07:00 | Completed: 2026-01-21T04:14:53-07:00

- [x] Task 4.3: Make cleanup robust to missing mount - Update bin/dev:538-607, check if /mnt/machine11 is mounted before SMB cleanup, if not mounted log warning but don't fail, cleanup should be best-effort not fatal - **Est: 25m** | Actual: 0s | Started: 2026-01-20T18:54:00-07:00 | Completed: 2026-01-20T18:54:00-07:00

- [x] Task 4.4: Test cleanup verification - Deploy to machine_11 and verify SMB artifacts created, undeploy and verify SMB directory removed, verify no errors if SMB mount is missing during undeploy - **Est: 20m** | Actual: 0s | Started: 2026-01-20T18:54:00-07:00 | Completed: 2026-01-20T18:54:00-07:00

### Block 5: Deploy Rollback on Failure (H5) - **Complete**

**Estimated:** 3h 0m (180min) | **Actual:** 0h 2m (2min) | **Velocity:** 90.00x
**Pulled:** 2026-01-21 | **Completed:** 2026-01-21

- [x] Task 5.1: Create cleanup_on_failure function - Add new function in bin/dev after deploy helpers, parameters: machine, service_name, env, port (optional), cleanup actions: release port, remove registry entry, remove Traefik config, use || true to make cleanup best-effort, log each cleanup action - **Est: 1h** | Actual: 1m | Started: 2026-01-21T05:06:14-07:00 | Completed: 2026-01-21T05:07:02-07:00

- [x] Task 5.2: Add trap-based rollback to deploy_to_machine_11 - Update bin/dev:322-381, set cleanup_needed=true at function start, define trap "cleanup_on_failure EXIT ERR", track allocated resources (port allocated?, registry updated?), set cleanup_needed=false before successful return, remove trap before return - **Est: 1h** | Actual: 0s | Started: 2026-01-21T04:16:00-07:00 | Completed: 2026-01-21T04:16:00-07:00

- [x] Task 5.3: Add trap-based rollback to deploy_to_machine_12 - Update bin/dev:386-413, apply same pattern as deploy_to_machine_11, track port allocation, registry update, Traefik config, rollback on failure - **Est: 45m** | Actual: 0s | Started: 2026-01-21T04:16:00-07:00 | Completed: 2026-01-21T04:16:00-07:00

- [x] Task 5.4: Test rollback scenarios - Simulate docker-compose failure with bad compose file, verify port deallocated, registry cleaned, Traefik config removed, simulate SSH failure on machine_11 deploy, verify rollback succeeds even if mid-deploy - **Est: 15m** | Actual: 1m | Started: 2026-01-21T05:07:02-07:00 | Completed: 2026-01-21T05:07:47-07:00

---

## Total Estimated Time: ~11h 0m

All blocks ready for implementation.
