# Audit Toolkit Alignment

**Purpose:** Analyze project alignment with dev-toolkit standards. Write machine-readable report for `/migrate-toolkit`.

**This command makes NO changes.** Run `/migrate-toolkit` to apply fixes.

---

## What It Checks

1. **Directories** - Required dirs exist? Deprecated dirs removed?
2. **Commands** - Match current standards? (any difference = needs refresh)
3. **Files** - Required files present?
4. **Templates** - Match current versions?
5. **Schema version** - project.yaml schema_version matches current?

---

## Execution

### 1. Check Project Type

```
.project/project.yaml exists?
.claude/commands/ exists?
```

- **Both exist** → Standard audit
- **Either missing** → Legacy project analysis

---

### 2. Standard Audit

#### Directories

Check against `~/dev-toolkit/standards/project-structure.yaml`:

**Required:**
- `.project/plans`
- `.project/sessions`
- `.project/reviews`
- `.project/discoveries`
- `.claude/commands`
- `.claude/hooks`
- `.claude/templates`

**Deprecated:**
- `.project/checkpoints`

#### Commands

Compare every file in `~/dev-toolkit/standards/commands/` to `.claude/commands/`.

Any missing or mismatched file = needs refresh.

#### Files

Check these exist:
- `.project/project.yaml`
- `.project/session.yaml`
- `CLAUDE.md`
- `README.md`
- `.gitignore`

#### Templates

Check `.claude/templates/review-checklist.md`:
- Exists?
- Matches `~/dev-toolkit/docs/reference/code-review-checklist.md`?

#### Schema Version

```bash
current=$(cat ~/dev-toolkit/templates/CURRENT_SCHEMA_VERSION)
project=$(yq e '.schema_version' .project/project.yaml)
```

---

### 3. Write Report

Save to `.project/toolkit-audit.yaml`:

```yaml
type: standard
project: <name>
date: <timestamp>

directories:
  missing:
    - .claude/templates
  deprecated:
    - .project/checkpoints

commands: REFRESH  # or OK

files:
  missing:
    - .project/session.yaml

templates: UPDATE  # or OK or MISSING

schema:
  current: "1.0"
  project: "0.9"
  status: UPDATE  # or OK
```

If everything is OK:

```yaml
type: standard
project: <name>
date: <timestamp>

directories:
  missing: []
  deprecated: []

commands: OK

files:
  missing: []

templates: OK

schema:
  current: "1.0"
  project: "1.0"
  status: OK
```

---

### 4. Legacy Project Analysis

If project lacks dev-toolkit structure:

```yaml
type: legacy
project: <name>
date: <timestamp>

missing_structure:
  - .project/project.yaml
  - .claude/commands/

documents:
  discovery:
    - ARCHITECTURE.md
  plan:
    - ROADMAP.md
    - TODO.md
  hybrid:
    - NOTES.md
  other:
    - README.md
    - API.md
```

---

## Important

- **Read-only** - Makes no changes
- **Machine-readable** - YAML format for migrate-toolkit to parse
- **Report is the contract** - migrate-toolkit reads this exact format
