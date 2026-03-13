# Project Status Command

Generate comprehensive project status report.

## Process

1. Check for active features (`.project/features/*/status`) with fallback to legacy paths
2. Read most recent completed discovery
3. Identify active plan
4. Check plan progress (git log vs plan implementation steps)
5. Check for ideas (`.project/archive/ideas/*.md`)
6. Check deployment status (limited to current project only)
7. Determine recommended next step

## Output Format

```markdown
## Project Status Report

### 1. Active Features

[If `.project/features/` exists:]
| Feature | Status | Todo Progress |
|---------|--------|---------------|
| <slug>  | in_progress | 3/7 |
| <slug>  | planned | — |

[If no features dir, fall back to legacy:]

**Active Discovery:** [Yes/No]

[If no active discovery:]
**Last completed discovery:**
- **Topic:** [Brief topic name]
- **Date:** [YYYY-MM-DD]
- **Coverage:**
  - [Key point 1]
  - [Key point 2]
  - ...

**Active plan:** [path to plan file, or "No plan found"]

**Plan progress:**
- **Status:** [In progress / Complete / Not started]
- **Summary:** [What's been implemented based on git log vs plan steps]

### 2. Ideas
[If ideas exist: List ideas]
[If no ideas: State "No ideas captured."]

[If plan complete and no ideas:]
**Currently nothing to do with the project** - all planned work is complete.

[If outstanding issues noted:]
*Note: [Description of remaining work]*

---

### Deployment Status ([project-name])

[If project is deployable service:]
**Dev Environment (machine_XX):**
- [service-name] - Port XXXX - [container status: running (healthy/unhealthy) | not running] - [routing: configured | not configured]

**Prod Environment (machine_XX):**
- [service-name] - Port XXXX - [container status] - [routing status]

[Status examples:]
- "Port 9000 - running (healthy) - routing configured"
- "Port 9000 - not running - routing configured"
- "Port 9000 - running (unhealthy) - routing configured"
- "Not tracked - running - routing not configured"

[If project is not deployable:]
**Not applicable** - [brief explanation]

---

### Recommended Next Step

[Contextual recommendation based on project state]
```

## Logic for Determining Sections

### Active Features (primary)

If `.project/features/` exists:
- Scan all `status` files in `.project/features/*/`
- For `in_progress` features, read `todo.md` and count checked/total items
- For `planned` features, note plan exists but work hasn't started
- For `discovered` features, note discovery exists but plan not yet created

### Active Features (legacy fallback)

If `.project/features/` does not exist:
- Check if `.project/discovery.md` exists
- If yes: State active discovery in progress, show status
- If no: Find most recent file in `.project/archive/discoveries/`
  - Extract topic from discovery file
  - Summarize key coverage points (3-6 bullet points)

### Active Plan (legacy)
- Check `.project/plans/` for `.md` files
- Show plan file path if found, otherwise state "No plan found"

### Plan Progress
- Read the plan file's Implementation Steps (from feature bundle or `.project/plans/`)
- Run `git log --oneline -20` to see what's been committed
- Cross-reference to estimate which steps are done
- State: Not started / In progress (N of M steps) / Complete

### Ideas
- Check if `.project/ideas/` exists and contains `.md` files
- If yes: List all ideas (bullet points — title and date from each file)
- If no: State "No ideas captured"
- If plan is complete AND no ideas: State "Currently nothing to do with the project"

### Deployment Status
- Check if a `./deploy` script exists at project root
- If yes: Note it exists and check if any containers are running for the project's service_name
- If no: State "No deploy script configured"
  4. If both present: Show container health status (healthy/unhealthy/starting)
- Show: service name, port, container status, routing status
- **Special case:** If project is not a deployable service (CLI tool, library, etc.), state "Not applicable" with brief explanation

### Recommended Next Step
Decision tree:
1. **`discovered` feature exists:** Enter plan mode to create implementation plan
2. **`planned` feature exists:** Review plan and start building
3. **`in_progress` feature exists:** Continue building
4. **`complete` feature exists:** Run `/checkpoint` to archive
5. **Legacy: Active discovery exists, no plan:** Enter plan mode to create implementation plan
6. **Legacy: Plan exists, work in progress:** Continue building
7. **Plan complete, uncommitted changes:** Recommend committing work
8. **Plan complete, ideas exist:** Ask which idea to work on
9. **Plan complete, no ideas, code review findings:** Recommend addressing review findings
10. **Everything complete:** Recommend `/discovery` for next feature

## Guidelines

- **Be concise** - Report format, not conversational
- **Data-driven** - Pull from actual files, don't infer
- **Project-scoped** - Deployment section shows ONLY current project
- **Actionable** - Recommended next step should be clear and specific
- **Consistent formatting** - Use markdown headers, bullets, bold consistently

## Example Scenarios

### Scenario 1: Feature in progress
- Active features: `workout-tracker` (in_progress, 3/7 todos)
- Ideas: None
- Deployment: Not applicable (toolkit)
- **Next step:** Continue building

### Scenario 2: Clean slate
- Active features: None
- Ideas: None
- Deployment: Multiple services running
- **Next step:** `/discovery` for next feature

### Scenario 3: Ideas pending
- Active features: None (last feature archived)
- Ideas: 3 items listed
- Deployment: Service running in dev
- **Next step:** Ask which idea to work on

### Scenario 4: Discovery started
- Active features: `new-api` (discovered)
- Ideas: N/A
- Deployment: N/A
- **Next step:** Enter plan mode for `new-api`
