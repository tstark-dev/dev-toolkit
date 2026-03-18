# Planning Command

**Purpose:** Read a discovery doc and enter Claude's built-in plan mode to create an implementation plan. Writes the plan and todo list to disk before plan mode exits and clears context.

---

## What This Command Does

When the user runs `/planning`, execute these steps in order.

### 1. Find the Discovery

**If a slug is provided** (`/planning <slug>`):
- Look for `.project/features/<slug>/discovery.md`
- If not found: "No discovery found for `<slug>`. Run `/discovery` first."

**If no slug:**
- Scan `.project/features/*/status` for features with status `discovered`
- If exactly one: use it
- If multiple: present a picker — "Which feature do you want to plan?"
- If none: "No discovered features found. Run `/discovery` first."

### 2. Read the Discovery

Read the full `discovery.md` from the feature bundle. This is the input to planning.

Also read:
- `.project/project.yaml` for project type, deployment config, observability tier
- The last session summary in `.project/archive/sessions/` (if any) for context on recent work

### 3. Write Context Tape

Write current conversation context to `.project/archive/contexts/YYYY-MM-DD_HHMMSS.md`.

Same rationale as discovery: plan mode clears context on exit, and the planning conversation may contain valuable reasoning that the plan.md only summarizes.

### 4. Enter Plan Mode

Tell Claude to use its built-in plan mode. Provide the discovery content as context:

"Enter plan mode. Here is the discovery document for this feature:

[full discovery.md content]

Create an implementation plan that covers:
- Goal and scope (from discovery)
- Implementation steps broken into concrete tasks
- Files to create or modify
- Dependencies and setup needed
- Deployment requirements (per deployment standard — deploy script, Traefik rules, compose files)
- Observability requirements (per observability standard — standard or traced as specified in discovery)
- Testing approach
- Risks and open questions

**CRITICAL: Before exiting plan mode, you MUST write the plan and todo to disk:**

1. Write the plan to `.project/features/<slug>/plan.md` using this format:

```markdown
# Plan: <Feature Name>

**Created:** YYYY-MM-DD
**Discovery:** .project/features/<slug>/discovery.md

## Goal

[One paragraph — what we're building and why]

## Context

[Key technical context, constraints, decisions from discovery]

## Implementation Steps

### Step 1: [Title]
[Description of what to do, files involved, approach]

### Step 2: [Title]
[Description]

...

## Files

- `path/to/file.py` — [what it does / what changes]
- `path/to/other.py` — [what it does / what changes]

## Dependencies

- [packages to install, services to configure]

## Standards Compliance

- **Deployment:** [deploy script needed? Traefik rules? compose files?]
- **Observability:** [standard or traced] — [what needs to be configured]

## Testing

- [what to test, how to test it]

## Risks

- [risk — mitigation]

## Open Questions

- [anything unresolved from discovery]
```

2. Write the todo to `.project/features/<slug>/todo.md` using this format:

```markdown
# Todo: <Feature Name>

## Setup
- [ ] [task from plan]
- [ ] [task from plan]

## Core Implementation
- [ ] [task from plan]
- [ ] [task from plan]

## Standards
- [ ] Configure structured logging (standard or traced tier)
- [ ] Create deploy script
- [ ] [other standards tasks]

## Testing
- [ ] [test task]
- [ ] [test task]

## Cleanup
- [ ] [final tasks]
```

3. Update `.project/features/<slug>/status` to `planned`

Write these files BEFORE exiting plan mode. Plan mode clears context on exit — if you don't write to disk first, the plan is lost."

### 5. After Plan Mode Exits

Plan mode will exit and automatically begin implementation. At this point:

- `plan.md` and `todo.md` should already be on disk (written during plan mode)
- `status` should be `planned`

If plan mode wrote the files successfully, update `status` to `in_progress` and begin building from the first unchecked todo item.

If for any reason the files weren't written (check for their existence), reconstruct from Claude's memory of the plan and write them before proceeding.

---

## Todo List Philosophy

The todo list is Claude's working checklist, not a project management artifact. Key principles:

- **Flat or lightly grouped** — sections like Setup / Core / Standards / Testing, not elaborate multi-level hierarchies
- **Concrete tasks** — "Add structlog configuration to config/observability.py" not "Set up logging"
- **Markdown checkboxes** — `- [ ]` unchecked, `- [x]` done
- **Claude's internal state is the source of truth during active work** — the file is the durable copy
- **Update cadence:** todo.md is synced to disk at two points:
  - During `/checkpoint` (step 4 updates in-progress feature todos)
  - During `/continue-build` (syncs before picking up the next task)
- **No backlog structure** — no priorities, no story points, no sprint planning. Just a checklist.

---

## Notes

- `/planning` is the only way to transition a feature from `discovered` → `planned`
- The plan must be written to disk during plan mode, before context clears
- The todo list is derived from the plan's implementation steps — one checkbox per concrete task
- Standards compliance (deployment, observability) should be explicit tasks in the todo
- If the user wants to revise a plan, they can edit `plan.md` directly or re-run `/planning` (which will overwrite)
