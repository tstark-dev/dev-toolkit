# Startup Command

Load context and resume work.

## Process

1. Read `.project/sessions/latest-summary.md` (if exists) - understand last session
2. Read `.project/status.md` (if exists) - see current work and progress
3. Read `.project/backlog.md` (if exists) - see remaining work
4. Check project state to determine next command
5. Present current state and next command to user

## Output

Present current state summary, then **always end with**:

```
Next: /command because [reason]
```

If `.project/session.yaml` contains a `last_topic` field, display it after the "Next:" line:

```
---
Last thing we discussed: [2-sentence recap from session.yaml]
```

## State Machine Logic

Determine next command based on project state:

1. **No discovery or plan files exist**
   - Next: `/discovery because no project defined`

2. **Discovery exists, no plan file**
   - Next: `/planning because we need to create an implementation plan`

3. **Plan exists, backlog shows 100% complete**
   - Next: `/discovery because all planned work is complete`

4. **Backlog has outstanding tasks, no status.md**
   - Next: `/backlog fetch because we need to pull the next block`

5. **Status.md exists with incomplete tasks**
   - Next: `/implement because we have work in progress`

**Files to check:**
- Discovery: `.project/discoveries/*.md` or `.project/discovery.md`
- Plan: `.project/plans/*.md`
- Backlog: `.project/backlog.md`
- Status: `.project/status.md`
