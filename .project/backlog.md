# Implementation Backlog: Code Review Fixes - HIGH Severity

**Plan:** `.project/plans/2026-01-20-code-review-fixes.md`
**Created:** 2026-01-20

---

## Completed Blocks

### Block 1: Dependency Validation (H1) - **Complete**

**Estimated:** 1h 30m (90min) | **Actual:** 0h 2m (2min) | **Velocity:** 42.86x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 1.1: Create check_dependencies() function in bin/dev - Add function after line 28 to check for yq_go, docker, python3, handle missing deps with clear errors and hints - **Est: 20m** | Actual: 19s | Started: 2026-01-20T01:15:52-07:00 | Completed: 2026-01-20T01:16:11-07:00

- [x] Task 1.2: Create check_ssh_access() function in bin/dev - Add function to test SSH connectivity with timeout, return actionable error messages - **Est: 15m** | Actual: 19s | Started: 2026-01-20T01:15:52-07:00 | Completed: 2026-01-20T01:16:11-07:00

- [x] Task 1.3: Add dependency check to cmd_init - Call check_dependencies at start of cmd_init (line 83), only check docker/python3/yq_go - **Est: 10m** | Actual: 18s | Started: 2026-01-20T01:16:33-07:00 | Completed: 2026-01-20T01:16:51-07:00

- [x] Task 1.4: Add dependency checks to cmd_deploy - Call check_dependencies and check_ssh_access (if machine_11) at start of cmd_deploy (line 223) - **Est: 15m** | Actual: 34s | Started: 2026-01-20T01:16:51-07:00 | Completed: 2026-01-20T01:17:25-07:00

- [x] Task 1.5: Test dependency validation - Test with missing docker, missing SSH access to machine_11, verify error messages are clear and actionable - **Est: 30m** | Actual: 50s | Started: 2026-01-20T01:17:25-07:00 | Completed: 2026-01-20T01:18:15-07:00

### Block 2: Fatal Traefik Config Failures (H2) - **Complete**

**Estimated:** 1h 15m (75min) | **Actual:** 0h 3m (3min) | **Velocity:** 30.00x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 2.1: Add allow_skip parameter to traefik-config - Update upsert_config signature (line 102), add allow_skip bool parameter defaulting to False, update argparse to accept --allow-skip flag - **Est: 20m** | Actual: 35s | Started: 2026-01-20T01:22:40-07:00 | Completed: 2026-01-20T01:23:15-07:00

- [x] Task 2.2: Make missing config directory fatal by default - Update lines 112-115 in bin/traefik-config, exit(1) if directory missing and not allow_skip, clear error with mount hint - **Est: 15m** | Actual: 35s | Started: 2026-01-20T01:22:40-07:00 | Completed: 2026-01-20T01:23:15-07:00

- [x] Task 2.3: Update bin/dev deploy traefik-config calls - Review and update traefik-config calls at lines 472-476, 496-500, remove || true error swallowing, let errors propagate - **Est: 15m** | Actual: 43s | Started: 2026-01-20T01:23:15-07:00 | Completed: 2026-01-20T01:23:58-07:00

- [x] Task 2.4: Test Traefik fatal errors - Unmount /mnt/machine11, attempt deploy to machine_11, verify clear error and deployment halts, remount and verify success - **Est: 25m** | Actual: 43s | Started: 2026-01-20T01:23:58-07:00 | Completed: 2026-01-20T01:24:41-07:00

### Block 3: Port Allocator File Locking (H3) - **Complete**

**Estimated:** 1h 0m (60min) | **Actual:** 0h 2m (2min) | **Velocity:** 53.57x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 3.1: Add fcntl import and lock file constant - Import fcntl at line 13 in bin/port-allocator, define LOCK_FILE constant as Path.home() / ".dev-toolkit" / "ports.lock" - **Est: 10m** | Actual: 16s | Started: 2026-01-20T01:26:57-07:00 | Completed: 2026-01-20T01:27:13-07:00

- [x] Task 3.2: Add file locking to allocate_port - Wrap lines 74-99 critical section (load to save) with fcntl.flock(LOCK_EX), use context manager or try/finally for lock release - **Est: 20m** | Actual: 34s | Started: 2026-01-20T01:27:13-07:00 | Completed: 2026-01-20T01:27:47-07:00

- [x] Task 3.3: Add file locking to release_port - Apply same locking pattern to release_port function (lines 102-124), ensure lock around load/save operations - **Est: 15m** | Actual: 24s | Started: 2026-01-20T01:27:47-07:00 | Completed: 2026-01-20T01:28:11-07:00

- [x] Task 3.4: Test concurrent port allocation - Run two simultaneous deploys to machine_12 (different services), verify different ports allocated, no conflicts, check ports.json consistency - **Est: 15m** | Actual: 38s | Started: 2026-01-20T01:28:11-07:00 | Completed: 2026-01-20T01:28:49-07:00

### Block 4: SMB Artifact Cleanup (H4) - **Complete**

**Estimated:** 45m (45min) | **Actual:** 0h 2m (2min) | **Velocity:** 46.15x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 4.1: Add SMB cleanup to cmd_undeploy for machine_11 - After SSH cleanup in lines 538-607, add check for /mnt/machine11/mycloud/docker/${service_name}, remove directory if exists, log success - **Est: 20m** | Actual: 27s | Started: 2026-01-20T01:31:04-07:00 | Completed: 2026-01-20T01:31:31-07:00

- [x] Task 4.2: Make SMB cleanup robust to missing mount - Add check if /mnt/machine11 mounted before cleanup, log warning if missing but don't fail, make cleanup best-effort - **Est: 10m** | Actual: 27s | Started: 2026-01-20T01:31:04-07:00 | Completed: 2026-01-20T01:31:31-07:00

- [x] Task 4.3: Test SMB cleanup - Deploy to machine_11, verify SMB artifacts created, undeploy and verify directory removed, test with unmounted SMB (should warn but succeed) - **Est: 15m** | Actual: 43s | Started: 2026-01-20T01:31:31-07:00 | Completed: 2026-01-20T01:32:14-07:00

### Block 5: Deploy Rollback on Failure (H5) - **Complete**

**Estimated:** 1h 45m (105min) | **Actual:** 0h 3m (3min) | **Velocity:** 36.75x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 5.1: Create cleanup_on_failure function - Add new function in bin/dev after deploy helpers, parameters: machine, service_name, env, port, cleanup port/registry/traefik with || true, log actions - **Est: 25m** | Actual: 33s | Started: 2026-01-20T01:39:38-07:00 | Completed: 2026-01-20T01:40:11-07:00

- [x] Task 5.2: Add trap-based rollback to deploy_to_machine_11 - Update lines 322-381, set cleanup_needed=true at start, add trap for EXIT/ERR, set cleanup_needed=false on success, remove trap - **Est: 20m** | Actual: 42s | Started: 2026-01-20T01:40:11-07:00 | Completed: 2026-01-20T01:40:53-07:00

- [x] Task 5.3: Add trap-based rollback to deploy_to_machine_12 - Apply same rollback pattern to lines 386-413, track port/registry/traefik allocations, rollback on failure - **Est: 20m** | Actual: 59s | Started: 2026-01-20T01:40:53-07:00 | Completed: 2026-01-20T01:41:52-07:00

- [x] Task 5.4: Test rollback with docker-compose failure - Create invalid compose file, attempt deploy, verify port deallocated and registry/traefik cleaned, fix and verify successful deploy - **Est: 20m** | Actual: 39s | Started: 2026-01-20T01:41:52-07:00 | Completed: 2026-01-20T01:42:31-07:00

- [x] Task 5.5: Test rollback with SSH failure - Simulate SSH failure on machine_11 deploy (remove keys), verify rollback completes, restore keys and verify success - **Est: 20m** | Actual: 39s | Started: 2026-01-20T01:41:52-07:00 | Completed: 2026-01-20T01:42:31-07:00

---

## Total Estimated Time: ~6h 15m

All blocks ready for implementation.
