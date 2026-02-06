# Project Status Command

Generate comprehensive project status report.

## Process

1. Check for active discovery (`.project/discovery.md`)
2. Read most recent completed discovery (`.project/discoveries/*.md`)
3. Identify related plan file (`.project/plans/*.md`)
4. Read backlog (`.project/backlog.md`) and calculate completion
5. Check for ideas file (`.project/ideas.md`)
6. Check deployment status (limited to current project only)
7. Determine recommended next step

## Output Format

```markdown
## Project Status Report

### 1. Active Discovery
[Status: Yes/No]

[If no active discovery:]
**Last completed discovery:**
- **Topic:** [Brief topic name]
- **Date:** [YYYY-MM-DD]
- **Coverage:**
  - [Key point 1]
  - [Key point 2]
  - ...

**Related plan:** [path to plan file]

**Completed backlog:**
- **Total:** X tasks across Y blocks
- **Status:** XX% complete
- **Blocks:**
  1. [Block name] - X tasks
  2. [Block name] - X tasks
  ...
- **Estimated:** Xh Ym
- **Actual:** Xh Ym
- **Velocity:** XXx

### 2. Ideas File
[If exists: List ideas]
[If not exists: State "No ideas file exists."]

[If backlog 100% complete and no ideas:]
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

### Active Discovery
- Check if `.project/discovery.md` exists
- If yes: State active discovery in progress, show status
- If no: Find most recent file in `.project/discoveries/`
  - Extract topic from discovery file
  - Summarize key coverage points (3-6 bullet points)

### Related Plan
- Check backlog header for `**Plan:**` reference (primary source)
- If no backlog, search plan files for discovery date/topic match
- Parse discovery file for related plan mentions
- Show plan file path if found, otherwise state "No related plan"

### Backlog Status
- Read `.project/backlog.md`
- Count total tasks (completed + outstanding)
- Calculate completion percentage
- List block names with task counts
- Sum estimated vs actual time
- Calculate average velocity

### Ideas File
- Check if `.project/ideas.md` exists
- If yes: List all ideas (bullet points)
- If no: State "No ideas file exists"
- If backlog is 100% complete AND no ideas file: State "Currently nothing to do with the project"

### Deployment Status
- **For dev-toolkit projects:** Check service registry (`registry/services.json`)
- **For other projects:** Read `.project/project.yaml` for service_name
- Filter registry to show only current project's deployments
- Group by environment (dev/prod) and machine
- **Status determination:**
  1. Check `docker ps` to verify container is running
  2. If in registry but container not running: "routing configured, service not running"
  3. If container running but not in registry: "service running but not tracked"
  4. If both present: Show container health status (healthy/unhealthy/starting)
- Show: service name, port, container status, routing status
- **Special case:** If project is not a deployable service (CLI tool, library, etc.), state "Not applicable" with brief explanation

### Recommended Next Step
Decision tree:
1. **Active discovery exists, no plan:** Recommend `/planning`
2. **Plan exists, backlog incomplete:** Recommend `/backlog fetch` or `/implement`
3. **Backlog complete, uncommitted changes:** Recommend committing work
4. **Backlog complete, ideas exist:** Ask which idea to work on
5. **Backlog complete, no ideas, code review findings:** Recommend addressing review findings
6. **Everything complete:** Recommend `/discovery` for next feature

## Guidelines

- **Be concise** - Report format, not conversational
- **Data-driven** - Pull from actual files, don't infer
- **Project-scoped** - Deployment section shows ONLY current project
- **Actionable** - Recommended next step should be clear and specific
- **Consistent formatting** - Use markdown headers, bullets, bold consistently

## Example Scenarios

### Scenario 1: Work in progress
- Active discovery: No
- Backlog: 50% complete
- Ideas: None
- Deployment: Not applicable (toolkit)
- **Next step:** Continue implementation via `/implement`

### Scenario 2: Clean slate
- Active discovery: No
- Backlog: 100% complete
- Ideas: None
- Deployment: Multiple services running
- **Next step:** `/discovery` for next feature

### Scenario 3: Ideas pending
- Active discovery: No
- Backlog: 100% complete
- Ideas: 3 items listed
- Deployment: Service running in dev
- **Next step:** Ask which idea to work on

### Scenario 4: Discovery started
- Active discovery: Yes (in progress)
- Backlog: N/A
- Ideas: N/A
- Deployment: N/A
- **Next step:** Complete discovery, then `/planning`
