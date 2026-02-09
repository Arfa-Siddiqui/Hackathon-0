---
id: 004
title: Generate CRUD Task Breakdown
stage: tasks
date: 2026-02-09
surface: agent
model: claude-opus-4-6
feature: 001-phase-i-crud
branch: 001-phase-i-crud
user: DELL
command: /sp.tasks
labels: ["tasks", "crud", "file-routing", "powershell", "task-breakdown"]
links:
  spec: specs/001-phase-i-crud/spec.md
  ticket: null
  adr: null
  pr: null
files:
  - specs/001-phase-i-crud/tasks.md
tests:
  - N/A
---

## Prompt

/sp.tasks — break implementation plan into small, actionable, prioritized tasks with owners, dependencies, and verification criteria for the core CRUD file routing system

## Response snapshot

Generated `specs/001-phase-i-crud/tasks.md` with 24 tasks across 8 phases:

- **Phase 1 Setup** (3 tasks): scripts dir, common.ps1 helpers, lock.ps1
- **Phase 2 Foundational** (3 tasks): init-vault.ps1, placeholder files, Move-VaultItem helper
- **Phase 3 US1** (1 task): init validation integration test
- **Phase 4 US2** (6 tasks): scan, classify, route, routing-plan, run-cycle, routing integration test
- **Phase 5 US3** (2 tasks): update-dashboard.ps1, wire into run-cycle
- **Phase 6 US4** (2 tasks): complete-item.ps1, completion test
- **Phase 7 US5** (3 tasks): route-to-approval.ps1, process-approval.ps1, approval flow test
- **Phase 8 Polish** (4 tasks): edge cases, stale lock detection, Company_Handbook placeholder, full E2E test

Key metrics: 24 total tasks, 5 parallelizable groups, MVP scope = T001-T013 (13 tasks covering US1+US2), critical path through setup → foundational → scan → classify → route → run-cycle → dashboard.

## Outcome

- Impact: Complete actionable task list ready for implementation
- Tests: Integration tests included per user story (T007, T013, T017, T020, T024)
- Files: specs/001-phase-i-crud/tasks.md
- Next prompts: /sp.implement to start executing tasks, or manually start with T001
- Reflection: 24 tasks is a good size — each maps 1:1 to a script or test file. The 10 OP contracts from plan.md translated cleanly into implementation tasks. MVP (13 tasks) covers the core routing loop.

## Evaluation notes (flywheel)

- Failure modes observed: None. All design docs were complete and consistent.
- Graders run and results (PASS/FAIL): Format validation PASS — all tasks have checkbox, ID, [P]/[Story] labels where needed, and file paths.
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Execute T001-T003 and validate the helper functions work before proceeding to foundational phase.
