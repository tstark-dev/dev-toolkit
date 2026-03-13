# Generate Docs Command

Generate documentation. Dispatches to doc-type specs in dev-toolkit.

## Usage

```
/generate-docs <type> [args...]
```

## Available Types

- **all** - Generate core docs in optimal order: codebase → overview full → overview mini
- **codebase** - Generate `docs/codebase-overview.md` (technical deep dive)
- **overview** - Generate project overview docs
  - `overview full` - `docs/project-overview.md` (what/why)
  - `overview mini` - `docs/mini-overview.md` (compressed context)
  - `overview` (no arg) - Show these options
- **wiki** - Generate wiki pages (`wiki` or `wiki deploy`) - standalone only

## Dependency Chain

Docs build on each other for best quality:

```
codebase → overview full → overview mini

codebase + overview full → wiki (standalone)
```

- **overview full** benefits from codebase doc
- **overview mini** compresses overview full
- **wiki** uses both codebase and overview full (run separately with `/generate-docs wiki`)

Running individual commands works but may produce lower quality if dependencies are missing.

## Process

### If type is "all"

Generate all documentation in optimal order using subagents with cost-optimized models.

**Execution flow:**

1. **Spawn codebase agent** (model: sonnet) → wait for completion
   - Writes `docs/codebase-overview.md`

2. **Spawn overview full agent** (model: opus) → wait for completion
   - Reads codebase doc from disk
   - Writes `docs/project-overview.md`

3. **Spawn overview mini agent** (model: sonnet) → wait for completion
   - Reads overview full from disk
   - Writes `docs/mini-overview.md`

4. **Report results:**
   - List all generated files with sizes
   - Total token usage estimate
   - Note: Run `/generate-docs wiki` separately to generate wiki pages

**Agent prompts:**

Each agent receives:
- Project name and path
- Which doc to generate
- Which prerequisite docs to read from disk
- The full spec from dev-toolkit

### If type is individual (codebase, overview, wiki)

1. **Check model:** If current model is Opus, warn:
   ```
   Note: This doc type runs efficiently on Sonnet.
   Consider `/model sonnet` or use `/generate-docs all` for optimized model selection.
   ```
   Proceed after warning.

2. **Check dependencies:** If prerequisite docs are missing, warn:
   ```
   Note: {doc} benefits from {prerequisite}.
   Consider running `/generate-docs {prerequisite}` first, or use `/generate-docs all`.
   ```
   Proceed after warning.

3. **Read spec:** `/srv/dev/tools/dev-toolkit/standards/doc-types/{type}.md`

4. **Execute** the Process section from that spec, passing any remaining args

## Dependency Map

| Doc Type | Prerequisites | Warns If Missing |
|----------|---------------|------------------|
| codebase | (none) | - |
| overview full | codebase | `docs/codebase-overview.md` |
| overview mini | overview full | `docs/project-overview.md` |
| wiki | codebase, overview full | both docs |
