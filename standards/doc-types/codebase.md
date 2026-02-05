# Codebase Overview Generation

Generate technical codebase documentation.

## Purpose

Create `docs/codebase-overview.md` - a comprehensive technical reference for the codebase. Written for developers who need to understand the implementation details, modify the code, or debug issues.

**Scope:** Document **this project's codebase only**. Do not document:
- Dev-toolkit (that's infrastructure, not the project)
- Deployment details (machines, ports, hostnames, Traefik)
- Infrastructure configuration

Focus on: source code, architecture, components, data flow, dependencies, testing.

## When to Use

- After initial implementation is complete
- After major refactoring
- When architecture changes significantly

## Prerequisite

No prerequisites. This is the foundation doc that other docs build upon.

**Recommended:** Use `/generate-docs all` which generates this first, then builds dependent docs.

## Process

### 0. Pre-flight Checks

**Model check:** If current model is Opus, warn:
```
Note: This doc type runs efficiently on Sonnet.
Consider `/model sonnet` or use `/generate-docs all` for optimized model selection.
```
Proceed after warning.

### 1. Assess Codebase Size

Count source files and lines of code to determine approach:

```bash
# Count source files (adjust extensions for project type)
find src -name "*.py" -o -name "*.ts" -o -name "*.go" | wc -l

# Count lines of code
find src -name "*.py" -o -name "*.ts" -o -name "*.go" | xargs wc -l
```

**Decision:**
- **Small codebase** (<10 source files OR <2000 LOC): Use single-agent approach (Step 2a)
- **Large codebase** (≥10 source files OR ≥2000 LOC): Use subagent approach (Step 2b)

---

### 2a. Single-Agent Approach (Small Codebases)

For small projects, generate the entire doc in one pass:

1. **Analyze structure** - Directory layout, entry points, key modules
2. **Trace data flow** - How components communicate
3. **Document components** - Purpose, interfaces, implementation notes
4. **Write doc** - Generate complete `docs/codebase-overview.md`

Skip to Step 3.

---

### 2b. Subagent Approach (Large Codebases)

For large projects, spawn parallel subagents by section to avoid context pressure.

#### 2b.1 Prepare Context Summary

Create a brief context summary for subagents:
- Project name and type
- Source directory structure (just the tree, no content)
- Tech stack
- Entry points identified

#### 2b.2 Spawn Section Agents

Spawn these Task agents in parallel (`subagent_type: "general-purpose"`):

**Agent 1: Structure & Entry Points**
```
Task: Document directory structure and entry points

Context: {context summary}

Instructions:
1. Map complete directory structure with annotations
2. Identify and document all entry points
3. Write to docs/wiki/_codebase-structure.md

Output format:
## Directory Structure
{annotated tree}

## Entry Points
- `{path}` - {purpose}
```

**Agent 2: Core Components**
```
Task: Document core components and their relationships

Context: {context summary}

Instructions:
1. Read all source files in {src directory}
2. For each major component, document:
   - Purpose
   - Key files
   - Public interfaces (functions, classes, methods)
   - Implementation notes
   - Dependencies on other components
3. Write to docs/wiki/_codebase-components.md

Output format:
## Core Components

### {Component Name}
**Files:** `{paths}`
**Purpose:** {description}
**Key Functions/Classes:**
- `{name}` - {purpose}
**Implementation Notes:** {details}
```

**Agent 3: Data Flow & Configuration**
```
Task: Document data flow and configuration

Context: {context summary}

Instructions:
1. Trace how data enters and flows through the system
2. Document all configuration options
3. Create ASCII diagram if helpful
4. Write to docs/wiki/_codebase-dataflow.md

Output format:
## Data Flow
{description}
{ASCII diagram if applicable}

## Configuration
| Variable | Purpose | Default |
|----------|---------|---------|
```

**Agent 4: Dependencies, Testing & Tasks**
```
Task: Document dependencies, testing, and common tasks

Context: {context summary}

Instructions:
1. Document runtime and dev dependencies
2. Document test structure and how to run tests
3. Document common development tasks
4. Note any gotchas or known issues
5. Write to docs/wiki/_codebase-ops.md

Output format:
## Dependencies
### Runtime
### Development

## Testing

## Common Tasks

## Gotchas / Known Issues
```

#### 2b.3 Consolidate Sections

After all agents complete:

1. Read the four partial files:
   - `docs/wiki/_codebase-structure.md`
   - `docs/wiki/_codebase-components.md`
   - `docs/wiki/_codebase-dataflow.md`
   - `docs/wiki/_codebase-ops.md`

2. Concatenate into single doc with header:
   ```markdown
   # {Project Name} - Codebase Overview

   {content from structure}
   {content from components}
   {content from dataflow}
   {content from ops}
   ```

3. Write to `docs/codebase-overview.md`

4. Delete the partial files (`_codebase-*.md`)

---

### 3. Summary

Output:
- File location and size
- Sections included
- Any sections skipped and why

## Output

`docs/codebase-overview.md` - Target size: 500-1500 lines depending on project complexity.

## Guidelines

- Code-heavy with examples
- Include actual file paths
- Document non-obvious behavior
- Explain "why" for unusual patterns
- Include commands for common tasks
- Assume reader has the codebase open

## Edge Cases

**File already exists:**
If `docs/codebase-overview.md` already exists, ask: "File exists. Overwrite? (yes/no)"

**Very large codebase (>50 files):**
Consider further subdivision of Agent 2 (Core Components) into multiple agents by directory or module.
