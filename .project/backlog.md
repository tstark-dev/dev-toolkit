# Implementation Backlog: Session Continuity v2

**Plan:** `.project/plans/session-continuity-v2.md`
**Created:** 2026-02-15

---

## Block 1: Kill session.yaml + Slim project.yaml (Changes B, C)

Remove session.yaml from the system. Slim project.yaml schema to identity-only.

- [ ] Task 1.1: Delete `standards/schemas/session.yaml`
- [ ] Task 1.2: Update `standards/schemas/project.yaml` — remove deployment section, bump to schema_version 2.0, keep only identity fields (name, type, service_name, created)
- [ ] Task 1.3: Update `bin/dev` — remove session.yaml creation from `cmd_init`, make deployment section optional in `cmd_deploy` with graceful error
- [ ] Task 1.4: Update `standards/project-structure.yaml` — remove session.yaml from required files, update directory structure to new layout
- [ ] Task 1.5: Update `templates/seed/.gitignore` — remove `.project/session.yaml` entry, add `.project/archive/sessions/`, `.project/archive/contexts/`, `.project/status.md`
- [ ] Task 1.6: Update `templates/seed/CLAUDE.md` — update Session Files section to reflect new `.project/` layout

## ~~Block 2: Reorganize .project/ structure + Update startup~~ — Complete

**Completed:** 2026-02-15

## ~~Block 3: Update checkpoint + Context tapes~~ — Complete

**Completed:** 2026-02-15

## ~~Block 4: Rewrite checkpoint hook~~ — Complete

**Completed:** 2026-02-15

---

## Completed Blocks

### Block 1: Kill session.yaml + Slim project.yaml - Complete

**Completed:** 2026-02-15

- [x] Task 1.1: Delete `standards/schemas/session.yaml`
- [x] Task 1.2: Update `standards/schemas/project.yaml`
- [x] Task 1.3: Update `bin/dev`
- [x] Task 1.4: Update `standards/project-structure.yaml`
- [x] Task 1.5: Update `templates/seed/.gitignore`
- [x] Task 1.6: Update `templates/seed/CLAUDE.md`
