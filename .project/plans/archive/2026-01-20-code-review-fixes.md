# Code Review Fixes - HIGH Severity Findings

**Created:** 2026-01-20
**Status:** completed

## Goal

Address all HIGH severity findings from the 2026-01-19 code review to improve system reliability, error handling, and operational safety. This plan focuses on the 5 critical items that prevent production issues and data corruption.

## Context

The code review (grade: B+, 90% discovery alignment) identified 5 HIGH severity issues that need immediate attention:

1. **H1:** No dependency validation - scripts assume tools exist
2. **H2:** Silent Traefik config failures - deployments succeed but routing fails
3. **H3:** Race condition in port allocation - concurrent deploys can conflict
4. **H4:** Undeploy leaves SMB artifacts - disk waste and stale data
5. **H5:** No rollback on failed deploy - corrupted state on failure

**Current risk level:** Production-ready for low-risk, manual deployments only. Not safe for automated or concurrent deployments.

**Target risk level:** Production-ready for automated deployments with proper error recovery.

## Implementation Steps

### Block 1: Dependency Validation (H1)

Add pre-flight checks to validate required external dependencies before operations.

1. **Create check_dependencies function in bin/dev**
   - File: `bin/dev` (after line 28, before usage())
   - Add function to check for: yq_go, docker, python3, ssh (conditional)
   - Return clear error messages with installation hints
   - Exit with code 1 if dependencies missing

2. **Add SSH-specific validation**
   - File: `bin/dev` (new function after check_dependencies)
   - Create `check_ssh_access(user, host)` function
   - Test SSH connectivity with timeout
   - Return actionable error if SSH fails

3. **Call dependency checks in cmd_init**
   - File: `bin/dev:83` (start of cmd_init)
   - Call `check_dependencies` before any operations
   - Only check docker, python3, yq_go (not SSH)

4. **Call dependency checks in cmd_deploy**
   - File: `bin/dev:223` (start of cmd_deploy)
   - Call `check_dependencies` for base tools
   - Call `check_ssh_access` if deploying to machine_11

### Block 2: Fatal Traefik Config Failures (H2)

Make Traefik configuration failures halt deployment instead of silently continuing.

1. **Add allow_skip parameter to traefik-config upsert**
   - File: `bin/traefik-config:102-110`
   - Add `allow_skip: bool = False` parameter to upsert_config()
   - Update argparse to accept `--allow-skip` flag
   - Update function signature and calls

2. **Make missing config directory fatal by default**
   - File: `bin/traefik-config:112-115`
   - Change behavior: if not allow_skip, sys.exit(1) with clear error
   - If allow_skip, print warning and return (existing behavior)
   - Add hint about mounting /mnt/machine11

3. **Update bin/dev deploy callers**
   - File: `bin/dev:472-476, 496-500`
   - Review traefik-config calls in deploy_to_machine_11 and deploy_to_machine_12
   - Remove `|| true` that swallows errors
   - Let traefik-config errors propagate and fail deploy

4. **Add test for missing mount scenario**
   - File: Testing plan (manual)
   - Test deploy with /mnt/machine11 unmounted
   - Verify clear error message and deployment halts
   - Document expected behavior

### Block 3: Port Allocator File Locking (H3)

Add file locking to prevent race conditions in concurrent port allocations.

1. **Add fcntl import and lock file handling**
   - File: `bin/port-allocator:13`
   - Import fcntl module
   - Define LOCK_FILE constant: `Path.home() / ".dev-toolkit" / "ports.lock"`

2. **Wrap allocate_port with file locking**
   - File: `bin/port-allocator:74-99`
   - Create lock file with proper permissions
   - Use fcntl.flock(LOCK_EX) around critical section
   - Lock scope: from load_registry() to save_registry()
   - Ensure lock released on exception (use try/finally or context manager)

3. **Wrap release_port with file locking**
   - File: `bin/port-allocator:102-124`
   - Apply same locking pattern to release_port()
   - Prevent race between allocate and release

4. **Test concurrent allocation**
   - File: Testing plan (manual)
   - Run two deploys simultaneously to same machine
   - Verify no port conflicts occur
   - Verify both deploys succeed with different ports

### Block 4: SMB Artifact Cleanup (H4)

Ensure undeploy removes SMB mount artifacts in addition to remote cleanup via SSH.

1. **Add SMB cleanup to undeploy_from_machine_11**
   - File: `bin/dev:538-607` (in cmd_undeploy)
   - After SSH cleanup, check if SMB mount exists
   - Define SMB path: `/mnt/machine11/mycloud/docker/${service_name}/`
   - Remove entire service directory if exists
   - Log success/failure of SMB cleanup

2. **Add cleanup order documentation**
   - File: `bin/dev:538` (comment above undeploy logic)
   - Document cleanup sequence: stop container → SSH cleanup → SMB cleanup
   - Explain why both are needed (SSH for remote state, SMB for local cache)

3. **Make cleanup robust to missing mount**
   - File: `bin/dev:538-607`
   - Check if /mnt/machine11 is mounted before SMB cleanup
   - If not mounted, log warning but don't fail
   - Cleanup should be best-effort, not fatal

4. **Test cleanup verification**
   - File: Testing plan (manual)
   - Deploy to machine_11, verify SMB artifacts created
   - Undeploy, verify SMB directory removed
   - Verify no errors if SMB mount is missing during undeploy

### Block 5: Deploy Rollback on Failure (H5)

Add automatic rollback of infrastructure changes when deployment fails.

1. **Create cleanup_on_failure function**
   - File: `bin/dev` (new function after deploy helpers)
   - Parameters: machine, service_name, env, port (optional)
   - Cleanup actions: release port, remove registry entry, remove Traefik config
   - Use `|| true` to make cleanup best-effort (don't fail on cleanup failure)
   - Log each cleanup action

2. **Add trap-based rollback to deploy_to_machine_11**
   - File: `bin/dev:322-381`
   - Set `cleanup_needed=true` at function start
   - Define trap: `trap cleanup_on_failure EXIT ERR`
   - Track allocated resources (port allocated?, registry updated?, etc.)
   - Set `cleanup_needed=false` before successful return
   - Remove trap before return

3. **Add trap-based rollback to deploy_to_machine_12**
   - File: `bin/dev:386-413`
   - Apply same pattern as deploy_to_machine_11
   - Track: port allocation, registry update, Traefik config
   - Rollback on failure

4. **Test rollback scenarios**
   - File: Testing plan (manual)
   - Simulate docker-compose failure (bad compose file)
   - Verify port deallocated, registry cleaned, Traefik config removed
   - Simulate SSH failure on machine_11 deploy
   - Verify rollback succeeds even if mid-deploy

## Files to Change

- `bin/dev` - Main deployment script
  - Add check_dependencies() function (~30 lines)
  - Add check_ssh_access() function (~20 lines)
  - Add cleanup_on_failure() function (~25 lines)
  - Update cmd_init() - add dependency check (1 line)
  - Update cmd_deploy() - add dependency checks (2-3 lines)
  - Update deploy_to_machine_11() - add trap/rollback (~10 lines)
  - Update deploy_to_machine_12() - add trap/rollback (~10 lines)
  - Update cmd_undeploy() - add SMB cleanup (~8 lines)
  - Update traefik-config calls - remove error swallowing (2 locations)

- `bin/traefik-config` - Traefik configuration manager
  - Update upsert_config() - add allow_skip parameter (signature + logic)
  - Update argparse - add --allow-skip flag (~3 lines)
  - Update missing directory check - make fatal when not allowed (~5 lines)

- `bin/port-allocator` - Port allocation manager
  - Import fcntl (~1 line)
  - Add LOCK_FILE constant (~1 line)
  - Update allocate_port() - add file locking (~8 lines)
  - Update release_port() - add file locking (~8 lines)

## Risks/Considerations

**Breaking changes:**
- None - all changes are additive or make failures more explicit
- Existing successful deployments will still succeed
- Previously silent failures will now be loud (this is desired)

**Dependencies:**
- fcntl module (standard library, no new dependencies)
- File locking requires filesystem that supports fcntl (Linux/WSL - already required)

**Performance:**
- File locking adds minimal overhead (~1ms per allocation)
- Dependency checks add ~100ms to deploy start time
- Both are negligible compared to docker build/push times

**Backwards compatibility:**
- traefik-config: Default behavior changes (failures now fatal)
  - Old callers using `|| true` will still work (error suppressed at call site)
  - New behavior is safer default
- All other changes are transparent to callers

**Edge cases:**
- Lock file permissions: Create in user's home directory (~/.dev-toolkit/)
- Orphaned locks: fcntl locks auto-release on process exit (no cleanup needed)
- SMB mount timing: Make cleanup best-effort to handle unmounted scenarios
- Partial rollback: cleanup_on_failure is idempotent (safe to call multiple times)

## Testing Plan

### Manual Testing

**Test 1: Dependency validation**
- Temporarily rename `docker` binary
- Run `dev deploy dev`
- Verify: Clear error message, hints, exit code 1
- Restore docker binary

**Test 2: SSH validation**
- Deploy to machine_11 with SSH keys removed
- Verify: Clear error about SSH access, actionable hint
- Restore SSH keys

**Test 3: Traefik config fatal error**
- Unmount /mnt/machine11
- Deploy to machine_11
- Verify: Deploy fails with clear message about mount
- Re-mount and verify deploy succeeds

**Test 4: Port allocation race condition**
- Run two deploys to machine_12 simultaneously (different services)
- Verify: Both get different ports, no conflicts
- Check ports.json for consistency

**Test 5: SMB artifact cleanup**
- Deploy to machine_11
- Verify files in /mnt/machine11/mycloud/docker/\<service\>/
- Undeploy
- Verify directory removed from SMB mount

**Test 6: Deploy rollback**
- Create invalid docker-compose file
- Attempt deploy
- Verify: Port not allocated, registry not updated, Traefik config not created
- Fix compose file and deploy again
- Verify: Successful deploy

### Validation Criteria

- ✓ All dependency checks provide actionable error messages
- ✓ No silent failures in Traefik configuration
- ✓ Concurrent deploys never conflict on port allocation
- ✓ Undeploy leaves no artifacts on SMB mount
- ✓ Failed deploys completely roll back infrastructure changes
- ✓ No new dependencies required
- ✓ No breaking changes to existing functionality

## Success Metrics

**Before fixes:**
- Silent Traefik failures → mysterious routing issues
- Concurrent deploys → port conflicts
- Failed deploys → corrupted state requiring manual cleanup
- Missing dependencies → cryptic errors

**After fixes:**
- All failures are loud and actionable
- Concurrent deploys are safe
- Failed deploys leave clean state
- Missing dependencies provide clear installation guidance

**Risk reduction:**
- From: "Production-ready for low-risk, manual deployments"
- To: "Production-ready for automated deployments with proper error recovery"

## Notes

**Not in scope for this plan:**
- MEDIUM severity findings (M1-M8) - separate plan
- Test automation - future work
- Dry-run mode - future enhancement
- Structured logging - future enhancement

**Follow-up work:**
- After this plan: Consider MEDIUM severity fixes
- Document new error scenarios in troubleshooting guide
- Add integration tests for rollback scenarios
