# Mini Overview Generation

Generate compressed project context for Claude consumption.

## Purpose

Create `docs/mini-overview.md` - an ultra-dense context snapshot that lets Claude quickly understand a project. Reads existing documentation and compresses it into essential facts.

**Scope:** Document **this project only**. Do not document:
- Dev-toolkit (that's infrastructure, not the project)
- Deployment details (machines, ports, hostnames, Traefik)
- Infrastructure configuration

Focus on: tech stack, architecture, key files, external dependencies the project uses.

## When to Use

- When another project needs to understand this project
- Before long gaps in development
- After significant changes to architecture or scope

## Prerequisite

This doc compresses `docs/project-overview.md`. For best results, generate overview full first.

**Recommended:** Use `/generate-docs all` which handles ordering automatically.

## Process

### 0. Pre-flight Checks

**Model check:** If current model is Opus, warn:
```
Note: This doc type runs efficiently on Sonnet.
Consider `/model sonnet` or use `/generate-docs all` for optimized model selection.
```
Proceed after warning.

**Dependency check:** If `docs/project-overview.md` does not exist, warn:
```
Note: overview mini compresses overview full for best quality.
`docs/project-overview.md` not found.
Consider running `/generate-docs overview full` first, or use `/generate-docs all`.
```
Proceed after warning.

### 1. Read Existing Documentation

Read these files (if they exist):
- `docs/project-overview.md` - What it is, why it exists (primary source)
- `docs/codebase-overview.md` - Technical details
- `README.md` - User-facing overview
- `.project/project.yaml` - Project metadata

### 2. Extract Essential Facts

Compress into categories:
- **Identity**: Name, type, one-sentence purpose
- **Tech stack**: Languages, frameworks, key dependencies
- **Architecture**: Core components, how they connect (2-3 sentences max)
- **Key files**: Entry points, main modules, config locations
- **External dependencies**: APIs, services, databases
- **Current state**: What's complete, what's in progress

### 3. Generate Mini Overview

Write to `docs/mini-overview.md`:

```markdown
# {Project Name} - Mini Overview

**Type:** {project type}
**Purpose:** {one sentence}

## Tech Stack
- {language/framework}
- {key dependencies}

## Architecture
{2-3 sentences on how it works}

## Key Files
- `{path}` - {purpose}
- `{path}` - {purpose}

## External Dependencies
- {service/API} - {what for}

## Current State
{what's done, what's not}

---
*Generated: {date} | Full docs: docs/project-overview.md, docs/codebase-overview.md*
```

## Output

`docs/mini-overview.md` - Target size: 50-150 lines max.

## Guidelines

- Dense, no fluff
- Facts only, no explanations of why
- Assume reader is Claude with full filesystem access
- Cross-reference full docs for details
- Code paths over descriptions where possible

## Example

For wiki-mcp:

```markdown
# wiki-mcp - Mini Overview

**Type:** MCP server
**Purpose:** Manage Quartz wiki pages via MCP tools

## Tech Stack
- Python 3.13
- mcp SDK
- Quartz (static site generator)

## Architecture
MCP server exposes 6 tools (create, read, update, delete, list, search) that operate on markdown files in Quartz content directory via SMB mount.

## Key Files
- `src/wiki_mcp/server.py` - MCP server, tool registration
- `src/wiki_mcp/tools.py` - Tool implementations
- `src/wiki_mcp/wiki.py` - File operations
- `src/config.py` - Path configuration

## External Dependencies
- SMB mount to machine11 at `/mnt/machine11/mycloud/apps/quartz/`
- Quartz running on machine11

## Current State
Complete. All 6 tools implemented and tested.

---
*Generated: 2026-01-21 | Full docs: docs/project-overview.md, docs/codebase-overview.md*
```

## Edge Cases

**File already exists:**
If `docs/mini-overview.md` already exists, ask: "File exists. Overwrite? (yes/no)"
