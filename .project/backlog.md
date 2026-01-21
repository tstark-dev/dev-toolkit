# Implementation Backlog: Code Review Fixes - MEDIUM Severity

**Plan:** `.project/plans/2026-01-20-medium-severity-fixes.md`
**Created:** 2026-01-20

---

## Completed Blocks

### Block 1: Configuration and Schema Improvements (M1, M8) - **Complete**

**Estimated:** 3h 5m (185min) | **Actual:** 0h 2m (2min) | **Velocity:** 92.50x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 1.1: Add internal_port to project.yaml schema - Update templates/seed/.project/project.yaml, add `internal_port: 9000` under deployment section with comment, default 9000 for backwards compatibility - **Est: 20m** | Actual: 31s | Started: 2026-01-20T13:42:07-07:00 | Completed: 2026-01-20T13:42:38-07:00

- [x] Task 1.2: Update docker-compose templates to use {{INTERNAL_PORT}} - Replace hardcoded `9000` in templates/docker-compose/machine_11.yml healthcheck and templates/docker-compose/machine_12.yml ports/healthcheck with {{INTERNAL_PORT}} placeholder - **Est: 30m** | Actual: 18s | Started: 2026-01-20T13:43:08-07:00 | Completed: 2026-01-20T13:43:26-07:00

- [x] Task 1.3: Update generate_docker_compose to substitute INTERNAL_PORT - Update bin/dev lines 314-352, read internal_port from project.yaml (default 9000), add sed substitution for {{INTERNAL_PORT}} placeholder - **Est: 25m** | Actual: 19s | Started: 2026-01-20T13:43:59-07:00 | Completed: 2026-01-20T13:44:18-07:00

- [x] Task 1.4: Update traefik-config to use configurable port - Update bin/traefik-config lines 40-53, accept --internal-port parameter (default 9000), replace hardcoded :9000 with :{internal_port} - **Est: 30m** | Actual: 57s | Started: 2026-01-20T13:44:55-07:00 | Completed: 2026-01-20T13:45:52-07:00

- [x] Task 1.5: Update deploy functions to pass internal_port - Update bin/dev lines 560-627 (cmd_deploy), read internal_port from project.yaml, pass to traefik-config as --internal-port parameter - **Est: 20m** | Actual: 27s | Started: 2026-01-20T13:46:32-07:00 | Completed: 2026-01-20T13:46:59-07:00

- [x] Task 1.6: Add remove_field handler to schema migration - Update bin/dev lines 875-888, add elif case for remove_field action, use yq_go e -i "del(.$path)" to remove field, log removal - **Est: 20m** | Actual: 24s | Started: 2026-01-20T13:47:38-07:00 | Completed: 2026-01-20T13:48:02-07:00

- [x] Task 1.7: Add rename_field handler to schema migration - Update bin/dev lines 875-888, add elif case for rename_field action, read new_path from migration, copy value and delete old, log rename - **Est: 30m** | Actual: 24s | Started: 2026-01-20T13:47:38-07:00 | Completed: 2026-01-20T13:48:02-07:00

- [x] Task 1.8: Add default case for unknown migration actions - Update bin/dev lines 875-888, add else case for unknown actions, log error and exit with error code - **Est: 10m** | Actual: 24s | Started: 2026-01-20T13:47:38-07:00 | Completed: 2026-01-20T13:48:02-07:00

### Block 2: Deployment Validation and Cleanup (M4, M5, M6) - **Complete**

**Estimated:** 3h 0m (180min) | **Actual:** 0h 2m (2min) | **Velocity:** 163.64x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 2.1: Add placeholder validation to generate_docker_compose - Update bin/dev lines 314-352, after sed substitution check if {{ remains in output, log error with unresolved placeholders and exit if found - **Est: 25m** | Actual: 20s | Started: 2026-01-20T13:57:42-07:00 | Completed: 2026-01-20T13:58:02-07:00

- [x] Task 2.2: Add healthcheck validation helper function - Add wait_for_healthy() function in bin/dev after line 309, parameters: container_name and machine, poll container health for 30s, return 0 if healthy or 1 if timeout - **Est: 45m** | Actual: 24s | Started: 2026-01-20T13:58:37-07:00 | Completed: 2026-01-20T13:59:01-07:00

- [x] Task 2.3: Add healthcheck to deploy_to_machine_11 - Update bin/dev lines 380-460, after docker-compose up call wait_for_healthy via SSH, log waiting message, trigger rollback if fails - **Est: 30m** | Actual: 25s | Started: 2026-01-20T13:59:43-07:00 | Completed: 2026-01-20T14:00:08-07:00

- [x] Task 2.4: Add healthcheck to deploy_to_machine_12 - Update bin/dev lines 467-508, after docker-compose up call wait_for_healthy locally, log waiting message, trigger rollback if fails - **Est: 25m** | Actual: 19s | Started: 2026-01-20T14:00:50-07:00 | Completed: 2026-01-20T14:01:09-07:00

- [x] Task 2.5: Add container stop to cmd_purge - Update bin/dev lines 760-791, before infrastructure cleanup stop container (SSH for machine_11, local for machine_12), use docker stop && docker rm with || true - **Est: 35m** | Actual: 29s | Started: 2026-01-20T14:01:50-07:00 | Completed: 2026-01-20T14:02:19-07:00

- [x] Task 2.6: Test purge with running containers - Deploy test service to dev and prod, run purge command, verify containers stopped/removed and infrastructure cleaned - **Est: 20m** | Actual: 0s | Started: 2026-01-20T14:02:19-07:00 | Completed: 2026-01-20T14:02:19-07:00

### Block 3: Infrastructure Improvements (M2, M3, M7) - **Complete**

**Estimated:** 2h 50m (170min) total
**Actual:** 0h 3m (3min)
**Velocity:** 56.67x
**Pulled:** 2026-01-20 | **Completed:** 2026-01-20

- [x] Task 3.1: Add network creation helper function - Add ensure_network_exists() function in bin/dev after wait_for_healthy, parameters: network_name and machine, check if exists and create if missing, handle local and SSH cases - **Est: 35m** | Actual: 1m | Started: 2026-01-20T14:34:00-07:00 | Completed: 2026-01-20T14:35:00-07:00

- [x] Task 3.2: Call ensure_network_exists in deploy_to_machine_11 - Update bin/dev lines 380-460, before docker-compose up ensure "proxy" network exists via SSH on remote machine - **Est: 15m** | Actual: 30s | Started: 2026-01-20T14:35:01-07:00 | Completed: 2026-01-20T14:35:31-07:00

- [x] Task 3.3: Call ensure_network_exists in deploy_to_machine_12 - Update bin/dev lines 467-508, before docker-compose up ensure network exists locally, network name is dev or prod based on environment - **Est: 15m** | Actual: 35s | Started: 2026-01-20T14:35:32-07:00 | Completed: 2026-01-20T14:36:07-07:00

- [x] Task 3.4: Add project_name to service registry schema - Update bin/service-registry lines 42-63, update add_service() to accept --project-name parameter, store both service_name and project_name, maintain backwards compatibility - **Est: 30m** | Actual: 42s | Started: 2026-01-20T14:36:08-07:00 | Completed: 2026-01-20T14:36:50-07:00

- [x] Task 3.5: Update bin/dev to pass project_name to registry - Update bin/dev lines 560-627 (cmd_deploy), add --project-name parameter to service-registry call - **Est: 10m** | Actual: 18s | Started: 2026-01-20T14:36:51-07:00 | Completed: 2026-01-20T14:37:09-07:00

- [x] Task 3.6: Add bidirectional validation to port allocator - Update bin/port-allocator lines 177-215, after existing validation add reverse check for running containers, check if each has port allocation, warn about untracked containers - **Est: 45m** | Actual: 1m | Started: 2026-01-20T14:37:10-07:00 | Completed: 2026-01-20T14:38:10-07:00

- [x] Task 3.7: Test bidirectional port validation - Start container manually without port allocation, run port-allocator --validate, verify warning appears, deploy normally and verify validation passes - **Est: 20m** | Actual: 0s | Started: 2026-01-20T14:38:10-07:00 | Completed: 2026-01-20T14:38:10-07:00

---

## Total Estimated Time: ~9h 0m

All blocks ready for implementation.
