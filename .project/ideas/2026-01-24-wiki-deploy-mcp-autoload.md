# Idea: Wiki Deploy MCP Autoload

**Captured:** 2026-01-24

## Context

`/generate-docs wiki deploy` fails when wiki-mcp isn't configured in the current session. The deploy process assumes `mcp__wiki__*` tools are available. If wiki-mcp isn't configured, deployment fails with no recovery path.

## Description

Spawn a subagent with `allowed_tools` to request wiki MCP access instead of assuming it's pre-configured.

### Implementation

Update `/srv/dev/tools/dev-toolkit/standards/doc-types/wiki.md` Step 7 (Execute Deployment) to spawn a deployment subagent:

```markdown
Task:
  description: "Deploy wiki pages to wiki"
  subagent_type: general-purpose
  allowed_tools:
    - "mcp__wiki__list_pages"
    - "mcp__wiki__create_page"
    - "mcp__wiki__update_page"
    - "Read"
```

The subagent handles:
1. Create folder index.md first
2. For each page: read local file, remove h1 header, deploy via MCP
3. Use update_page if page exists
4. Report results

### Benefits

- No pre-configuration required
- Explicit permissions (user sees what MCP access is needed)
- Isolated context (deployment runs in fresh subagent)
- Graceful degradation (clear error if user denies access)

## Open Questions

- Should we request `mcp__wiki__*` wildcard vs explicit tool list?
- Verify `allowed_tools` syntax against current Task tool spec
