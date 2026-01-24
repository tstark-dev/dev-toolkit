# Idea: Wiki Deploy MCP Autoload

**Problem:** `/generate-docs wiki deploy` fails when wiki-mcp isn't configured in the current session.

**Solution:** Spawn a subagent with `allowed_tools` to request wiki MCP access.

---

## Current Behavior

The deploy process assumes `mcp__wiki__*` tools are available in the current session. If wiki-mcp isn't configured, deployment fails with no recovery path.

## Desired Behavior

Deploy command spawns a subagent that explicitly requests wiki MCP tools via `allowed_tools`. User gets prompted to approve MCP access if not already allowed. Deployment proceeds without requiring wiki-mcp to be pre-configured.

---

## Implementation

### Location

`~/dev-toolkit/standards/doc-types/wiki.md`

### Change

Replace the current "Execute Deployment" section (Step 7) with a subagent-based approach.

### Current Step 7 (to replace)

```markdown
**7. Execute Deployment**

**7.1 Create folder index.md first:**
...
**7.2 Deploy pages with Quartz naming:**
...
```

### New Step 7

```markdown
**7. Execute Deployment**

Spawn a deployment subagent with wiki MCP access:

Task:
  description: "Deploy wiki pages to wiki"
  subagent_type: general-purpose
  allowed_tools:
    - "mcp__wiki__list_pages"
    - "mcp__wiki__create_page"
    - "mcp__wiki__update_page"
    - "Read"
  prompt: |
    Deploy wiki pages to the wiki.

    **Project:** {project_name}
    **Source:** {project_path}/docs/wiki/
    **Target:** {target_path} (e.g., projects/personal/pao/)

    **Pages to deploy:**
    {list of pages from docs/wiki/}

    **Process:**

    1. Create folder index.md first:
       - Path: {target_path}/index.md
       - Content:
         ```markdown
         ---
         title: "{Project-Name}"
         ---
         ```
       - Use mcp__wiki__create_page()

    2. For each page in docs/wiki/:
       a. Read local file content
       b. Remove any # h1 header (Quartz uses filename as title)
       c. Convert filename to Capitalized format if needed
       d. Deploy via mcp__wiki__create_page(path, title, content)
       e. Track success/failure

    3. Report results:
       - Pages deployed successfully
       - Any failures with error messages

    **If page already exists:**
    - Use mcp__wiki__update_page() instead
    - Note: "(updated)" in report

The `allowed_tools` parameter requests wiki MCP access. User will be prompted to approve if not already allowed.

**Error handling:**
- If user denies MCP access: "Wiki deployment requires wiki-mcp access. Skipping deployment."
- If MCP tools fail: Report which pages failed and why
```

---

## Benefits

1. **No pre-configuration required** - Wiki-mcp doesn't need to be in session config
2. **Explicit permissions** - User sees exactly what MCP access is needed
3. **Isolated context** - Deployment logic runs in fresh subagent, no context pressure
4. **Graceful degradation** - Clear error if user denies access

---

## Testing

1. Start session WITHOUT wiki-mcp configured
2. Run `/generate-docs wiki` to generate pages
3. Run `/generate-docs wiki deploy`
4. Expect: Permission prompt for wiki MCP tools
5. Approve: Deployment proceeds
6. Deny: Clear message, no deployment

---

## Notes

- The `allowed_tools` syntax may need verification against current Task tool spec
- Consider whether to request `mcp__wiki__*` wildcard vs explicit tool list
- Subagent approach also helps with context management for large page sets
