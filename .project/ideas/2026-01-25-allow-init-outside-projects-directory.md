# Idea: Allow init outside projects directory

**Captured:** 2026-01-25

## Context

Currently blocks creation if not in approved paths, but some projects (like cloud-hosted apps) don't belong in local project structure.

## Description

The dev-toolkit init command currently restricts project creation to specific approved directory paths. This causes friction when initializing projects that will be hosted in the cloud (AWS, Google Cloud, etc.) rather than deployed locally. These projects don't logically belong in the local projects directory structure but still benefit from the dev-toolkit workflow (discovery, planning, backlog management, etc.).

The system should allow initialization outside the standard project paths, possibly with a confirmation prompt or flag to acknowledge the non-standard location.
