# Command Audit

Audit command specs for drift, gaps, repetition, and contradictions.

## Usage

```
/command-audit                    # List auditable commands
/command-audit <command>          # Audit specific command
/command-audit all                # Audit all commands (uses subagents)
```

## Auditable Commands

Commands with doc-type specs in `/home/tyler/dev-toolkit/standards/`:

- **generate-docs** - Dispatcher + doc-types (wiki, overview, codebase)
- **discovery** - Project discovery process
- **planning** - Implementation planning
- **implement** - Task implementation
- **backlog** - Backlog management
- **checkpoint** - Session checkpointing
- **startup** - Session startup
- **code-review** - Code review process
- **audit-toolkit** - Toolkit alignment audit
- **migrate-toolkit** - Toolkit migration

## Process

### No args: List commands

Show this usage info with list of auditable commands.

### Single command: Direct audit

Read all related spec files and analyze for issues.

**For generate-docs, read:**
- `standards/commands/generate-docs.md` (if exists)
- `standards/doc-types/wiki.md`
- `standards/doc-types/overview.md`
- `standards/doc-types/overview-mini.md`
- `standards/doc-types/overview-full.md`
- `standards/doc-types/codebase.md`

**For other commands, read:**
- `standards/commands/{command}.md`

**Check for:**

1. **Drift**
   - Does dispatcher description match spec behavior?
   - Are referenced paths/tools correct?
   - Do examples match current syntax?

2. **Gaps**
   - Missing edge cases?
   - Undefined behavior for common scenarios?
   - Missing error handling instructions?

3. **Repetition**
   - Same instructions duplicated across specs?
   - Boilerplate that could be consolidated?

4. **Contradictions**
   - Conflicting instructions between specs?
   - Inconsistent terminology?
   - Different behavior for same scenario?

5. **Stale References**
   - Old command names (e.g., `/generate-wiki` vs `/generate-docs wiki`)
   - Wrong tool names (e.g., `mcp__mkdocs__` vs `mcp__wiki__`)
   - Outdated paths or file locations

**Output report:**

```markdown
# Command Audit: {command}

## Files Analyzed
- {path} ({lines} lines)
- ...

## Findings

### Drift
- [ ] {finding with file:line reference}

### Gaps
- [ ] {finding}

### Repetition
- [ ] {finding}

### Contradictions
- [ ] {finding}

### Stale References
- [ ] {finding}

## Summary
{X} issues found: {breakdown by category}

## Suggested Fixes
1. {specific fix with file and change}
```

### "all": Subagent audit

Spawn parallel Task agents to audit each command family:

**Spawn these agents (`subagent_type: "general-purpose"`):**

```
Agent 1: Audit generate-docs
Task: Audit the generate-docs command family for drift, gaps, repetition, contradictions, and stale references.

Read these files:
- /home/tyler/dev-toolkit/standards/doc-types/wiki.md
- /home/tyler/dev-toolkit/standards/doc-types/overview.md
- /home/tyler/dev-toolkit/standards/doc-types/overview-mini.md
- /home/tyler/dev-toolkit/standards/doc-types/overview-full.md
- /home/tyler/dev-toolkit/standards/doc-types/codebase.md

Check for: drift, gaps, repetition, contradictions, stale references.
Write findings to: /tmp/audit-generate-docs.md
```

```
Agent 2: Audit workflow commands
Task: Audit workflow commands (discovery, planning, implement, backlog) for consistency.

Read these files:
- /home/tyler/dev-toolkit/standards/commands/discovery.md
- /home/tyler/dev-toolkit/standards/commands/planning.md
- /home/tyler/dev-toolkit/standards/commands/implement.md
- /home/tyler/dev-toolkit/standards/commands/backlog.md

Check for: drift, gaps, repetition, contradictions, stale references.
Also check: Do they reference each other correctly? Is workflow sequence clear?
Write findings to: /tmp/audit-workflow.md
```

```
Agent 3: Audit session commands
Task: Audit session commands (startup, checkpoint, code-review) for consistency.

Read these files:
- /home/tyler/dev-toolkit/standards/commands/startup.md
- /home/tyler/dev-toolkit/standards/commands/checkpoint.md
- /home/tyler/dev-toolkit/standards/commands/code-review.md

Check for: drift, gaps, repetition, contradictions, stale references.
Write findings to: /tmp/audit-session.md
```

```
Agent 4: Audit toolkit commands
Task: Audit toolkit maintenance commands for consistency.

Read these files:
- /home/tyler/dev-toolkit/standards/commands/audit-toolkit.md
- /home/tyler/dev-toolkit/standards/commands/migrate-toolkit.md

Check for: drift, gaps, repetition, contradictions, stale references.
Write findings to: /tmp/audit-toolkit.md
```

**After all agents complete:**

1. Read all `/tmp/audit-*.md` files
2. Consolidate into single report
3. Output combined findings with summary
4. Delete temp files

## Notes

- This command is dev-toolkit specific, not copied to projects
- Run periodically to maintain spec quality
- After major spec changes, run targeted audit on affected commands
