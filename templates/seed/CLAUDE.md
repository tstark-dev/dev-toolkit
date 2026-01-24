# {{PROJECT_NAME}}

**Project type not yet determined.** Run `/discovery` to explore what you're building.

## Available Commands
- `/startup` - Load context and resume work
- `/discovery` - Freeform conversation to explore your idea
- `/planning` - Create detailed implementation plan (after discovery)
- `/backlog` - Fetch next task block or check status
- `/implement` - Build features (after planning)
- `/checkpoint` - Archive conversation and create summary for continuity
- `/code-review` - Comprehensive code review against discovery and best practices
- `/project-status` - Generate comprehensive project status report
- `/generate-onboarding` - Create CLAUDE_START_HERE.md with complete project context
- `/audit-toolkit` - Analyze drift between project and dev-toolkit standards
- `/migrate-toolkit` - Interactively update project to current toolkit standards

## Workflow
1. `/discovery` - Tell your story, explore the idea
2. `/planning` - Create concrete implementation plan
3. `/implement` - Execute the plan

## Session Files
- `.project/discovery.md` - Active discovery conversation
- `.project/discoveries/` - Archived discovery documents
- `.project/project.yaml` - Project metadata
- `.project/plans/` - Implementation plans
- `.project/sessions/` - Conversation archives and summaries
- `.project/reviews/` - Code review reports
- `.project/status.md` - Current work in progress (created by /backlog)
- `.project/backlog.md` - Remaining work queue (created by /planning)

## Standards Location
Standards and command definitions: `{{TOOLKIT_PATH}}/standards/`
