# Project Overview Generation

Generate conversational project documentation.

## Purpose

Create `docs/project-overview.md` - a human-friendly explanation of what the project is, why it exists, and how it works at a high level. Written for someone who wants to understand the project without diving into code.

**Scope:** Document **this project only**. Do not document:
- Dev-toolkit (that's infrastructure, not the project)
- Deployment details (machines, ports, hostnames, Traefik)
- Infrastructure configuration

Focus on: what the project does, why it exists, how it works, design decisions.

## When to Use

- After initial implementation is complete
- When onboarding new contributors
- When project purpose or scope changes significantly

## Prerequisite

This doc benefits from `docs/codebase-overview.md` for technical context.

**Recommended:** Use `/generate-docs all` which handles ordering automatically.

## Process

### 0. Pre-flight Checks

**Model check:** If current model is Opus, this is expected - overview full benefits from Opus-level synthesis. No warning needed.

**Dependency check:** If `docs/codebase-overview.md` does not exist, warn:
```
Note: overview full benefits from codebase doc for technical context.
`docs/codebase-overview.md` not found.
Consider running `/generate-docs codebase` first, or use `/generate-docs all`.
```
Proceed after warning.

### 1. Gather Context

Read these files (if they exist):
- `docs/codebase-overview.md` - Technical architecture (primary technical source)
- `.project/discovery.md` - Original requirements, decisions
- `.project/project.yaml` - Project metadata
- `README.md` - User-facing overview
- `CLAUDE.md` - Project instructions

### 2. Understand the Project

Answer these questions:
- What problem does this solve?
- Who is it for?
- What are the main features/capabilities?
- How does it fit into the broader ecosystem?
- What design decisions were made and why?

### 3. Generate Project Overview

Write to `docs/project-overview.md`:

```markdown
# {Project Name}

## What It Is

{1-2 paragraphs explaining what this project does in plain language}

## Why It Exists

{The problem it solves, the motivation, the context}

## Key Features

- {Feature 1} - {brief description}
- {Feature 2} - {brief description}
- {Feature 3} - {brief description}

## How It Works

{High-level explanation of the approach, no code details}

## Design Decisions

### {Decision 1}
{What was decided and why}

### {Decision 2}
{What was decided and why}

## What It's Not

{Clarify scope - what this project deliberately doesn't do}

## Related Projects

- {Project} - {relationship}

## Current Status

{Where the project is in its lifecycle}
```

## Output

`docs/project-overview.md` - Target size: 200-400 lines.

## Guidelines

- Conversational tone, not technical documentation
- Explain the "why" not just the "what"
- Assume reader is technical but unfamiliar with this project
- Include context about decisions and trade-offs
- No code snippets (that's for codebase-overview.md)

## Edge Cases

**File already exists:**
If `docs/project-overview.md` already exists, ask: "File exists. Overwrite? (yes/no)"
