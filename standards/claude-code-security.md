# Claude Code Security & Permissions

Reference document for the Claude Code permissions system across all projects.
Last updated: 2026-03-16

## Architecture

Three layers of defense:

1. **Global allow list** (`~/.claude/settings.json`) — auto-approves known-safe commands
2. **PreToolUse hooks** (`~/.claude/hooks/`) — intercept and block dangerous patterns before execution
3. **Immutable settings files** (`chattr +i`) — prevent "don't ask again" from accumulating junk rules

Additionally, **git hooks** (`~/.git-hooks/`) protect branches at the git level (applies to all git clients, not just Claude).

## File Locations

| File | Purpose |
|---|---|
| `~/.claude/settings.json` | Global allow list + hook wiring |
| `~/.claude/settings.local.json` | Locked empty (`{}`, immutable) |
| `~/.claude/CLAUDE.md` | Model instructions (hook rule summary, cp -n, use Glob) |
| `~/.claude/hooks/bash-guard.sh` | Shell syntax enforcement |
| `~/.claude/hooks/git-guard.sh` | Git workflow enforcement |
| `~/.claude/hooks/path-guard.sh` | Path containment for curl/yq/ruff |
| `~/.claude/hooks/test-hooks.sh` | Test suite (70 tests) |
| `~/.claude/hooks/run-tests.sh` | Test runner wrapper |
| `~/.git-hooks/pre-commit` | Block commits on main/master |
| `~/.git-hooks/pre-push` | Block pushes targeting main/master |
| `<project>/.claude/settings.json` | Per-project (all locked to `{}`) |
| `<project>/.claude/settings.local.json` | Per-project (all locked to `{}`) |

## Global Allow List

Commands that are auto-approved without prompting.

### Read-only / Safe utilities
- `Bash(ls *)`, `Bash(ls /srv/**)` — second pattern for paths outside project root
- `Bash(echo *)`, `Bash(test *)`, `Bash(wc -l *)`, `Bash(cp -n *)`
- `Bash(mkdir *)`, `Bash(basename *)`, `Bash(hostname *)`

### Development tools
- `Bash(git *)` — protected by git-guard hook
- `Bash(python *)`, `Bash(python3 *)` — arbitrary execution accepted (Claude writes the code anyway)
- `Bash(*pip *)` — wildcard prefix matches venv paths (e.g., `.venv/bin/pip`)
- `Bash(*pytest *)` — wildcard prefix matches venv paths
- `Bash(curl *)` — protected by path-guard hook for `-o` flag
- `Bash(yq *)` — protected by path-guard hook for `-i` flag
- `Bash(docker *)`

### Linters (all read-only)
- `Bash(*ruff check *)` — wildcard prefix matches venv paths; protected by path-guard for `--fix`
- `Bash(shellcheck *)`, `Bash(*mypy *)`, `Bash(pip-audit *)`, `Bash(hadolint *)`

### Project infrastructure
- `Bash(dev *)` — custom dev tool (must be on PATH via `.bashrc`)
- `Bash(rm .project/.checkpoint_state)` — exact command only
- `Bash(gh pr create *)` — GitHub CLI PR creation only; exempt from redirect checks in bash-guard

### File operations
- `Write(**)`, `Edit(**)`, `MultiEdit(**)` — scoped to project root + `additionalDirectories`
- Bare `Write`/`Edit` (no path) would be global — avoid. The `(**)` pattern respects directory scoping.

### Read access
- `Read(/srv/dev/tools/dev-toolkit/**)`
- `Read(/srv/homelab/infrastructure/data/traefik/**)`
- `Read(/mnt/nas/Photos/Screenshots/**)`

### Additional directories
- `/srv/dev/tools/dev-toolkit` — cross-project toolkit access
- `/srv` — allows `ls`, `Read`, and file operations across all project trees

## Hook: bash-guard.sh

Enforces shell syntax rules on every Bash command.

### Blocks
| Pattern | Reason |
|---|---|
| `&&` | Command chaining |
| `\|\|` | Command chaining |
| `;` | Command chaining |
| `>` | Output redirection (file overwrite) |
| `>>` | Output redirection (file append) |
| Pipe to unlisted command | Unsafe pipe target |

### Allows
- `2>&1` — stripped before checking (harmless stderr redirect)
- `git commit` — exempt from redirect/pipe checks (messages may contain `>`)
- `gh pr create` — exempt from redirect/pipe checks (body heredoc contains `>`)
- Pipes to: `grep`, `egrep`, `fgrep`, `tail`, `head`, `wc`, `sort`, `awk`, `cut`, `tr`, `uniq`, `less`, `cat`, `tee`, `column`, `fmt`, `nl`, `rev`, `fold`, `paste`, `expand`, `unexpand`

### Why this matters
If ANY command in a parallel tool batch is blocked, ALL commands in that batch are cancelled. One chained command kills 4+ valid parallel calls. CLAUDE.md instructs the model to follow these rules proactively.

## Hook: git-guard.sh

Enforces git workflow rules and blocks destructive operations.

### Project containment (blocks)
| Pattern | Reason |
|---|---|
| `git -C` | Targets different repository |
| `--git-dir` | Targets different repository |
| `--work-tree` | Targets different repository |
| `GIT_DIR=` | Targets different repository |
| `GIT_WORK_TREE=` | Targets different repository |

### Branch protection (blocks)
| Pattern | Reason |
|---|---|
| `git commit` on main/master | Must create feature branch first |
| `git merge` | Requires explicit user approval |

### Destructive operations (blocks)
| Pattern | Reason |
|---|---|
| `git reset --hard` | Destroys uncommitted changes |
| `git clean -f` | Permanently deletes untracked files |
| `git push --force` / `-f` | Overwrites remote history |
| `git branch -D` | Force-deletes branch (use `-d` for safe delete) |
| `git checkout -- .` | Discards all uncommitted changes |
| `git rebase` | Rewrites commit history |

### Allows
Everything else: `status`, `log`, `diff`, `add`, `fetch`, `pull`, `push`, `branch -d`, `checkout -b`, `stash`, etc.

### Guidance messages
Each block message tells Claude what to do instead (e.g., "Create a feature branch first: `git checkout -b feature/<description>`"). This enables self-correction without user intervention.

## Hook: path-guard.sh

Enforces path containment for commands that can write files via flags (not redirection).

### Protected commands
| Command | Dangerous flag | Rule |
|---|---|---|
| `curl` | `-o` / `--output` | Output path must be within project dir or `/tmp` |
| `yq` | `-i` / `--inplace` | Target file must be within project dir |
| `ruff` | `--fix` | Target path must be within project dir |

### Note
These commands are NOT in the auto-approve list — they always prompt the user. The hook is a safety net that hard-blocks even if the user accidentally approves a bad path.

## Git Hooks

Global git hooks at `~/.git-hooks/`, activated via `git config --global core.hooksPath ~/.git-hooks`.

### pre-commit
Blocks commits on `main` or `master` branch. Chains to project-local `.git-hooks/pre-commit` if it exists.

### pre-push
Blocks pushes targeting `refs/heads/main` or `refs/heads/master` on the remote. Chains to project-local `.git-hooks/pre-push` if it exists.

These apply to ALL git operations (manual, Claude, CI), not just Claude Code sessions.

## Immutable Settings Files

All `settings.json` and `settings.local.json` files are locked with `chattr +i` (immutable flag).

### Why
Claude Code's "don't ask again" feature writes rules to `settings.local.json`. Under alert exhaustion, users click this and accumulate dangerous rules (e.g., `Write(/)`, plaintext passwords in psql commands, `Bash(pkill:*)`).

### Locked files
- `~/.claude/settings.local.json` (global)
- `<project>/.claude/settings.json` (9 projects, all `{}`)
- `<project>/.claude/settings.local.json` (7 projects, all `{}`)

### Behavior
Claude Code handles the write failure gracefully — no crash, no error. The one-time approval still works; it just doesn't persist.

### Modifying locked files
```bash
# Unlock
sudo chattr -i /path/to/settings.json

# Edit...

# Re-lock
sudo chattr +i /path/to/settings.json
```

## Testing

72-test suite covering all three hooks.

```bash
# Run tests
~/.claude/hooks/run-tests.sh

# Or directly (may be blocked by bash-guard if run from Claude)
~/.claude/hooks/test-hooks.sh
```

### Coverage
- bash-guard: chaining, redirection, safe/unsafe pipes, git commit exemption, gh pr create exemption
- git-guard: branch protection, destructive ops, project containment, feature branch operations
- path-guard: curl -o, yq -i, ruff --fix (in-project, outside-project, /tmp)

### After modifying hooks
Always run the test suite. Add new tests for any new rules.

## Design Decisions

### Why this system exists
Claude Code's "don't ask again" permission prompt causes **alert exhaustion** — users reflexively click it to stop being interrupted, accumulating dangerous rules like `Write(/)`, `Bash(pkill:*)`, and commands with plaintext database passwords. The immutable files + curated allow list eliminates this problem entirely.

### Risk evaluation framework
When deciding whether to globally auto-approve a command, ask:
1. Can it destroy data or modify files **without** chaining or redirection? (If yes, needs hook protection or stays as "ask")
2. Is the risk mitigated by existing hooks? (e.g., `git *` is high-risk but git-guard blocks all destructive ops)
3. How frequently is it used? (Rare commands can stay as "ask" — alert exhaustion only matters for frequent commands)

### Commands accepted despite risk
| Command | Risk | Why accepted |
|---|---|---|
| `python *`, `python3 *` | Arbitrary code execution | Claude writes the code AND runs it — blocking execution while allowing file writes is security theater |
| `*pip *` | Install malicious packages | Core workflow tool; wildcard prefix needed to match venv paths |
| `git *` | Destructive subcommands | git-guard hook blocks all destructive operations; git hooks protect branches |
| `docker *` | Container manipulation, host mount | Needed for build/run/compose workflows across all projects |
| `curl *` | File write via `-o`, data exfiltration | path-guard enforces output stays in project dir; always prompts (not auto-approved for `-o`) |

### Commands explicitly rejected
| Command | Why rejected |
|---|---|
| `find *` | `-exec` and `-delete` flags can destroy files. Use Glob tool instead. |
| `chmod *` | Can break file permissions system-wide |
| `source *` | Executes arbitrary scripts |
| `sed *` | In-place file editing. Use the Edit tool instead. |
| `rm *` | Deletes anything. Only `rm .project/.checkpoint_state` is allowed (exact match). |
| `pkill *` | Kills arbitrary processes |
| `claude *` | Running Claude inside Claude — unpredictable behavior |

### Permission pattern gotchas

**Venv paths:** `Bash(pip *)` does NOT match `/path/to/.venv/bin/pip install`. Use `Bash(*pip *)` with a wildcard prefix for tools that may be invoked via venv full paths. Applies to: pip, pytest, mypy, ruff.

**Bare vs path-scoped tool permissions:**
- `"Edit"` (bare) — globally scoped, auto-approves edits anywhere on the filesystem
- `"Edit(**)"` — scoped to project root + `additionalDirectories`, prompts for paths outside
- `"Edit(/**)"` — relative to project root (single `/` is relative, not absolute)
- Always use `(**)` pattern for Write/Edit/MultiEdit to maintain directory scoping

**`additionalDirectories`:** Extends the project scope for all tool permissions. Adding a path means Read/Write/Edit/Bash all treat it as in-scope. Be deliberate about what you add here. **Changes require a session restart** — unlike permission `allow` list changes which take effect immediately.

**Tool name vs UI label:** The permission prompt may show "Update(file)" but the underlying tool is `Edit` or `MultiEdit`. The `Update` label is a UI display name, not a tool name for permission rules.

**`gh` CLI — allowlist approach:** `gh` has a massive surface area (repos, secrets, gists, SSH keys, workflows). Instead of `Bash(gh *)` + blocklist hook, auto-approve only specific subcommands (e.g., `Bash(gh pr create *)`). Everything else stays as "ask" — no hook needed.

### Hooks vs CLAUDE.md instructions
- **Hooks** = enforcement. They block commands regardless of what the model wants to do.
- **CLAUDE.md** = guidance. It tells the model the rules so it doesn't generate commands that hooks will block. This matters because one blocked command in a parallel batch cancels ALL sibling calls.
- Both are needed. Hooks alone cause cascade failures in parallel batches. CLAUDE.md alone is ignored when the model "forgets" mid-session.

### Immutable files vs hooks for "don't ask again"
We considered a PermissionRequest hook to intercept the "don't ask again" flow, but `chattr +i` is simpler and more reliable — it works at the filesystem level, can't be bypassed by Claude Code, and the write failure is handled gracefully (no crash, one-time approval still works).

## Maintenance

### Adding a new global command
1. Edit `~/.claude/settings.json` — add to the `permissions.allow` array
2. Consider if the command needs hook protection (dangerous flags, etc.)
3. Update CLAUDE.md if the command has restrictions the model should know about

### Adding a new project
1. Create `.claude/settings.json` with `{}` (or project-specific hooks)
2. Create `.claude/settings.local.json` with `{}`
3. Lock both: `sudo chattr +i .claude/settings.json .claude/settings.local.json`

### Modifying hook rules
1. `sudo chattr -i` if editing settings.json
2. Edit the hook script in `~/.claude/hooks/`
3. Run `~/.claude/hooks/run-tests.sh`
4. Update CLAUDE.md if the rule summary changed
5. `sudo chattr +i` if you unlocked settings.json

### Adding pipe targets to allowlist
Edit `bash-guard.sh`, update the `SAFE_PIPE_TARGETS` regex. Add a test case. Update CLAUDE.md.
