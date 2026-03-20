# Ideas Command Implementation

**Created:** 2026-01-24
**Status:** completed

## Goal

Create a unified `/ideas` command with three subcommands (`capture`, `list`, `promote`) for capturing, viewing, and graduating ideas across projects.

## Context

Ideas come up during development but lack a home. This command provides:
- Low-friction capture with optional conversation
- Project-local storage (`.project/ideas/`)
- Cross-project capture (capture for project Y while in project X)
- Promotion path to `/discovery`

Existing patterns to follow:
- Command spec in `standards/commands/ideas.md`
- Pointer file in `.claude/commands/ideas.md`
- Subcommand pattern like `/backlog` and `/generate-docs`

## Implementation Steps

### Step 1: Create command spec

Create `standards/commands/ideas.md` with full specification for all three subcommands.

**File:** `standards/commands/ideas.md`

Contents:
- Usage section showing all subcommands
- `/ideas capture` flow (discovery-lite conversation)
- `/ideas list` output format
- `/ideas promote` picker logic
- Project path resolution logic
- Idea file format template

### Step 2: Create command pointer for dev-toolkit

Create pointer file so the command works in dev-toolkit itself.

**File:** `.claude/commands/ideas.md`

Contents:
```markdown
# Ideas Command

See: ../../standards/commands/ideas.md
```

### Step 3: Add ideas directory to seed template

Add `.project/ideas/` to the seed template so new projects have the directory.

**File:** `templates/seed/.project/ideas/.gitkeep`

Create empty `.gitkeep` file (matches pattern of other `.project/` subdirectories).

### Step 4: Update project-structure.yaml

Add `.project/ideas` to the required directories list so audit-toolkit checks for it.

**File:** `standards/project-structure.yaml`

Add `.project/ideas` to `directories.required` list.

### Step 5: Update CLAUDE.md

Add `/ideas` to the slash commands list.

**File:** `CLAUDE.md`

Add to the "Slash Commands" section:
```
- `/ideas` - Capture, list, and promote ideas
```

## Files to Change

| File | Action | Description |
|------|--------|-------------|
| `standards/commands/ideas.md` | Create | Full command specification (copied to new projects by `dev init`) |
| `.claude/commands/ideas.md` | Create | Pointer file for dev-toolkit itself |
| `templates/seed/.project/ideas/.gitkeep` | Create | Add ideas directory to seed template |
| `standards/project-structure.yaml` | Edit | Add `.project/ideas` to required directories |
| `CLAUDE.md` | Edit | Add command to slash commands list |

## Risks/Considerations

- **Cross-project write:** Command writes to a different project's directory. Need to ensure path exists and is writable.
- **Project path guessing:** Relies on convention for finding projects. May need to expand search paths over time.
- **Promote requires discovery check:** Before starting `/discovery`, must verify no active discovery exists in target project.

## Testing Plan

1. **Capture in current project:** Run `/ideas capture` while in dev-toolkit, confirm file created in `.project/ideas/`
2. **Capture for other project:** Run `/ideas capture --project <other>`, confirm file created in other project's directory
3. **List:** Run `/ideas list`, confirm it shows existing ideas
4. **Promote:** Run `/ideas promote`, confirm picker appears, select an idea, confirm discovery starts

## Open Questions (to resolve during implementation)

1. Search paths for project lookup - start with:
   - `~/projects/<name>`
   - `~/projects/software/personal/<name>`
   - `/srv/dev/tools/dev-toolkit` (special case)

2. `/ideas list` status filter - defer to v2, keep v1 simple
