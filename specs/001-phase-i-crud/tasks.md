# Tasks: Core CRUD File Routing System

**Input**: Design documents from `/specs/001-phase-i-crud/`
**Prerequisites**: plan.md (required), spec.md (required), research.md, data-model.md, contracts/operations.md

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (US1, US2, US3, US4, US5)
- Include exact file paths in descriptions

---

## Phase 1: Setup

**Purpose**: Create project structure and shared helper scripts

- [x] T001 Create `scripts/` directory and `tests/unit/` and `tests/integration/` directories at vault root
- [x] T002 [P] Implement vault root detection helper function in `scripts/common.ps1` — accepts `-VaultRoot` param or auto-detects by searching for `.claude/` marker up from `$PSScriptRoot`. All other scripts source this file.
- [x] T003 [P] Implement `scripts/lock.ps1` with `-Acquire` and `-Release` switches per OP-010 contract in `scripts/lock.ps1` — create `.vault-lock` with PID + ISO 8601 timestamp on acquire; delete on release; detect stale locks (>10 min, dead PID) and auto-clean; return JSON `{ acquired: bool, lockFile: path }`

**Checkpoint**: Project structure exists, lock mechanism works

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Vault initialization that MUST complete before any routing can happen

**CRITICAL**: No user story work can begin until this phase is complete

- [x] T004 Implement `scripts/init-vault.ps1` per OP-001 contract — create all 17 canonical directories: `Needs_Action/{emails,whatsapp,finance,social,general}`, `In_Progress/{email-agent,whatsapp-agent,finance-agent,social-agent,general-agent}`, `Done/`, `Pending_Approval/`, `Plans/`, `Briefings/`, `Accounting/`. Must be idempotent. Source `scripts/common.ps1` for vault root.
- [x] T005 [P] Add placeholder file creation to `scripts/init-vault.ps1` — generate `Company_Handbook.md` (with section headers: Business Rules, Domain Definitions, Agent Assignments, Approval Thresholds) and `Dashboard.md` (with empty table structure per data-model.md Dashboard entity) if they do not exist. MUST NOT overwrite existing files.
- [x] T006 [P] Implement collision-safe move helper function `Move-VaultItem` in `scripts/common.ps1` — accepts source path and destination directory; if destination file exists, append `_YYYYMMDDTHHmmss` suffix before extension (per research.md R5); verify destination exists after move and source does not; return destination path. Used by route-item, complete-item, and process-approval scripts.

**Checkpoint**: Foundation ready — `init-vault.ps1` creates all folders, `common.ps1` has shared helpers

---

## Phase 3: User Story 1 — Initialize Vault Folder Structure (Priority: P1)

**Goal**: Vault owner runs init and gets a complete, verified folder structure ready for all agents.

**Independent Test**: Run `scripts/init-vault.ps1`, then verify all 17 directories exist and placeholder files are present. Run it again to confirm idempotency (no errors, no duplicates).

### Implementation for User Story 1

- [x] T007 [US1] Create end-to-end init validation script at `tests/integration/init-vault-validate.ps1` — run `init-vault.ps1` on a temp directory, assert all 17 directories exist, assert `Company_Handbook.md` and `Dashboard.md` exist with expected headers, run `init-vault.ps1` again and assert no errors (idempotency check), clean up temp directory.

**Checkpoint**: User Story 1 is fully functional — vault initializes correctly and passes validation

---

## Phase 4: User Story 2 — Classify and Route Incoming Files (Priority: P1)

**Goal**: Files dropped into `Needs_Action/` subdirectories are scanned, classified by domain, and moved to the correct `In_Progress/<domain>-agent/` folder.

**Independent Test**: Place test files in `Needs_Action/emails/`, `Needs_Action/finance/`, and `Needs_Action/general/`. Run the routing cycle. Verify each file arrived in the correct agent folder and `Needs_Action/` is empty.

### Implementation for User Story 2

- [x] T008 [P] [US2] Implement `scripts/scan-needs-action.ps1` per OP-002 contract — accept `-VaultRoot` param, enumerate every file in every subdirectory under `Needs_Action/` (one level deep only), return JSON inventory `{ "emails": ["file1.md", ...], "whatsapp": [...], ... }`. Include zero-byte files. Source `scripts/common.ps1`.
- [x] T009 [P] [US2] Implement `scripts/classify-item.ps1` per OP-003 contract — accept `-FilePath` and `-SourceSubdirectory` params. Domain map: `emails→email`, `whatsapp→whatsapp`, `finance→finance`, `social→social`, `general→general`. If subdirectory matches known domain, return `{ domain: "X", confidence: "high" }`. If subdirectory is `general`, read file content and apply keyword matching (keywords: "invoice/payment/receipt"→finance, "email/subject/from"→email, "whatsapp/chat/message"→whatsapp, "post/tweet/linkedin"→social) and return `{ domain: "X", confidence: "low" }`. Default to `general` if no match. Return JSON.
- [x] T010 [US2] Implement `scripts/route-item.ps1` per OP-004 contract — accept `-SourcePath` and `-Domain` params. Use `Move-VaultItem` from `common.ps1` to move file to `In_Progress/<domain>-agent/`. Verify move succeeded (destination exists, source gone). Return JSON `{ destination: "path", collision: false }`. On failure, leave source intact and return error JSON.
- [x] T011 [US2] Implement `scripts/create-routing-plan.ps1` per OP-005 contract — accept `-FilePath`, `-Reason`, `-SuggestedDomain` params. Generate markdown file at `Plans/main_routing_<slug>_<timestamp>.md` with: original file path, reason for ambiguity, suggested domain, date, action needed. Return path to created plan.
- [x] T012 [US2] Implement `scripts/run-cycle.ps1` (initial version) — source `common.ps1`; acquire lock (T003); call `init-vault.ps1` (T004); call `scan-needs-action.ps1` (T008); for each file: call `classify-item.ps1` (T009), if confidence=high call `route-item.ps1` (T010), if confidence=low call `route-item.ps1` AND `create-routing-plan.ps1` (T011); release lock. Output summary JSON of routed files count.
- [x] T013 [US2] Create routing integration test at `tests/integration/routing-cycle.tests.ps1` — init vault in temp dir, place 3 test files (email in emails/, invoice in finance/, ambiguous in general/), run `run-cycle.ps1`, assert: email file in `In_Progress/email-agent/`, invoice file in `In_Progress/finance-agent/`, ambiguous file in `In_Progress/general-agent/`, routing plan exists in `Plans/`, `Needs_Action/` subdirectories are empty.

**Checkpoint**: User Story 2 is fully functional — files route from Needs_Action to In_Progress correctly

---

## Phase 5: User Story 3 — Update Dashboard After Routing (Priority: P2)

**Goal**: `Dashboard.md` shows accurate file counts per domain, pending approval alerts, and recent completions after every routing cycle.

**Independent Test**: Run a routing cycle with known files. Read `Dashboard.md` and verify counts match actual folder contents.

### Implementation for User Story 3

- [x] T014 [US3] Implement `scripts/update-dashboard.ps1` per OP-006 contract — accept `-VaultRoot` param. Scan `In_Progress/` (count files per agent folder), `Pending_Approval/` (list all files), `Done/` (last 10 files by modified date). Generate markdown with: ISO 8601 timestamp, domain count table, pending approval alerts, recently completed list, routing plans from current cycle, ACTIVE/IDLE status. Write to `Dashboard.md` at vault root. Source `scripts/common.ps1`.
- [x] T015 [US3] Integrate dashboard update into `scripts/run-cycle.ps1` — after all routing is complete and before lock release, call `update-dashboard.ps1`. Dashboard MUST reflect the state after routing, not before.

**Checkpoint**: User Story 3 is fully functional — Dashboard.md is always up-to-date after routing

---

## Phase 6: User Story 4 — Move Completed Work to Done (Priority: P2)

**Goal**: Domain agents can move processed files from `In_Progress/` to `Done/` with collision safety.

**Independent Test**: Place a file in `In_Progress/email-agent/`, run `complete-item.ps1`, verify file is in `Done/` and not in `In_Progress/`.

### Implementation for User Story 4

- [x] T016 [US4] Implement `scripts/complete-item.ps1` per OP-007 contract — accept `-FilePath` param (must be under `In_Progress/`). Use `Move-VaultItem` from `common.ps1` to move to `Done/`. Verify move. Return JSON `{ destination: "path" }`. Reject if source is not under `In_Progress/`.
- [x] T017 [US4] Create completion test at `tests/integration/complete-item.tests.ps1` — init vault in temp dir, place test file in `In_Progress/email-agent/test.md`, run `complete-item.ps1`, assert file exists in `Done/test.md` and not in `In_Progress/`. Place second file with same name, run complete, assert collision resolution produces timestamped filename.

**Checkpoint**: User Story 4 is fully functional — files move from In_Progress to Done

---

## Phase 7: User Story 5 — Route Drafts to Pending Approval (Priority: P3)

**Goal**: Domain agents write outbound drafts to `Pending_Approval/` with prefix conventions. Owner can approve or reject.

**Independent Test**: Call `route-to-approval.ps1` with email draft content. Verify file appears in `Pending_Approval/EMAIL_*.md`. Call `process-approval.ps1 -Approve`, verify file moves to `Done/`. Call with `-Reject`, verify `REJECTED_` prefix.

### Implementation for User Story 5

- [x] T018 [P] [US5] Implement `scripts/route-to-approval.ps1` per OP-008 contract — accept `-Content`, `-Prefix` (one of: EMAIL_, WA_, SOCIAL_, SUB_CANCEL_, INV_), `-Slug` params. Write content to `Pending_Approval/<Prefix><Slug>_<YYYYMMDD>.md`. Return path to created file. Validate prefix is one of the allowed values.
- [x] T019 [P] [US5] Implement `scripts/process-approval.ps1` per OP-009 contract — accept `-FilePath` (must be under `Pending_Approval/`) and `-Action` (approve|reject). On approve: move file to `Done/` using `Move-VaultItem`. On reject: rename file with `REJECTED_` prefix, then move to `Done/`. Return JSON `{ action: "approved|rejected", destination: "path" }`. MUST NOT leave file in `Pending_Approval/` after action.
- [x] T020 [US5] Create approval flow test at `tests/integration/approval-flow.tests.ps1` — init vault in temp dir, call `route-to-approval.ps1` with test email content and EMAIL_ prefix, assert file exists in `Pending_Approval/EMAIL_*.md`. Call `process-approval.ps1 -Approve`, assert file in `Done/`. Create another draft, call `process-approval.ps1 -Reject`, assert `REJECTED_` prefixed file in `Done/`.

**Checkpoint**: User Story 5 is fully functional — approval/reject flow works end-to-end

---

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: Edge cases, full integration, and Company_Handbook content

- [x] T021 [P] Add edge case handling to `scripts/run-cycle.ps1` — handle zero-byte files (route to general-agent + routing plan), unknown subdirectories under `Needs_Action/` (route to general-agent + warning), disk space errors during move (catch, leave source intact, log to dashboard)
- [x] T022 [P] Add stale lock detection to `scripts/lock.ps1` — if `.vault-lock` exists, read PID, check if process is alive (`Get-Process -Id $pid -ErrorAction SilentlyContinue`), if dead and lock >10 min old, auto-clean and log warning
- [x] T023 [P] Write `Company_Handbook.md` placeholder content — section headers with TODO markers: Business Rules, Domain Definitions (email, whatsapp, finance, social, general), Agent Assignments, Folder Structure reference, Approval Thresholds (PKR 10,000 payment, PKR 50,000 invoice), Communication Language defaults
- [x] T024 Create full end-to-end integration test at `tests/integration/full-cycle.tests.ps1` — init vault, drop files in multiple Needs_Action/ domains, run full cycle, verify all files routed, dashboard updated, create a draft via route-to-approval, approve it, verify Done/, run cycle again to confirm dashboard reflects completion, verify idempotent re-run produces no errors

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately
- **Foundational (Phase 2)**: Depends on Setup (T001 complete for directories, T002/T003 for helpers)
- **User Story 1 (Phase 3)**: Depends on Foundational (T004, T005)
- **User Story 2 (Phase 4)**: Depends on Foundational (T004, T005, T006)
- **User Story 3 (Phase 5)**: Depends on User Story 2 (T012 run-cycle exists to integrate into)
- **User Story 4 (Phase 6)**: Depends on Foundational (T006 for Move-VaultItem)
- **User Story 5 (Phase 7)**: Depends on Foundational (T006 for Move-VaultItem)
- **Polish (Phase 8)**: Depends on all user stories complete

### User Story Dependencies

- **US1 (P1)**: Independent after Foundational — init only
- **US2 (P1)**: Independent after Foundational — scan/classify/route
- **US3 (P2)**: Depends on US2 (integrates into run-cycle.ps1)
- **US4 (P2)**: Independent after Foundational — uses Move-VaultItem only
- **US5 (P3)**: Independent after Foundational — uses Move-VaultItem only

### Within Each User Story

- Models/helpers before services
- Core scripts before orchestration wiring
- Implementation before integration tests
- Story complete before moving to next priority

### Parallel Opportunities

- T002 and T003 can run in parallel (different files)
- T005 and T006 can run in parallel (different files)
- T008 and T009 can run in parallel (different scripts)
- US4 and US5 can run in parallel (independent after Foundational)
- T018 and T019 can run in parallel (different scripts)
- T021, T022, and T023 can run in parallel (different concerns)

---

## Parallel Example: User Story 2

```bash
# Launch scan and classify in parallel (different files):
Task: "Implement scan-needs-action.ps1 in scripts/scan-needs-action.ps1"
Task: "Implement classify-item.ps1 in scripts/classify-item.ps1"

# Then sequentially (route depends on classify):
Task: "Implement route-item.ps1 in scripts/route-item.ps1"
Task: "Implement create-routing-plan.ps1 in scripts/create-routing-plan.ps1"
Task: "Wire into run-cycle.ps1 in scripts/run-cycle.ps1"
```

---

## Implementation Strategy

### MVP First (User Stories 1 & 2 Only)

1. Complete Phase 1: Setup (T001–T003)
2. Complete Phase 2: Foundational (T004–T006)
3. Complete Phase 3: User Story 1 (T007)
4. Complete Phase 4: User Story 2 (T008–T013)
5. **STOP and VALIDATE**: Run `tests/integration/routing-cycle.tests.ps1`
6. MVP is functional: vault inits and routes files

### Incremental Delivery

1. Setup + Foundational → Foundation ready
2. Add US1 → Vault initializes correctly (MVP increment 1)
3. Add US2 → Files route from Needs_Action to In_Progress (MVP!)
4. Add US3 → Dashboard shows live state
5. Add US4 → Completed work tracked in Done/
6. Add US5 → Approval flow for outbound drafts
7. Polish → Edge cases, full integration test

---

## Critical Path

T001 → T002/T003 → T004 → T005/T006 → T008/T009 → T010 → T012 → T014 → T015

The critical path runs through setup, foundational, and then US2 (scan → classify → route → run-cycle) into US3 (dashboard integration).

## Parallelizable Tasks

| Group | Tasks | Reason |
|-------|-------|--------|
| Setup helpers | T002, T003 | Different files (common.ps1, lock.ps1) |
| Foundational | T005, T006 | Different files (init-vault.ps1, common.ps1) |
| US2 scan+classify | T008, T009 | Different scripts, no data dependency |
| US4 + US5 | T016–T017, T018–T020 | Independent stories after Foundational |
| Polish | T021, T022, T023 | Different concerns (edge cases, locks, handbook) |

## HITL Required Tasks

| Task | Reason |
|------|--------|
| T023 | Company_Handbook.md content should be reviewed by owner for business rule accuracy |
| T020 | Approval/reject flow test validates HITL mechanism — owner should verify behavior matches expectations |

---

## Summary

| Metric | Value |
|--------|-------|
| Total tasks | 24 |
| Setup tasks | 3 (T001–T003) |
| Foundational tasks | 3 (T004–T006) |
| US1 tasks | 1 (T007) |
| US2 tasks | 6 (T008–T013) |
| US3 tasks | 2 (T014–T015) |
| US4 tasks | 2 (T016–T017) |
| US5 tasks | 3 (T018–T020) |
| Polish tasks | 4 (T021–T024) |
| Parallelizable groups | 5 |
| MVP scope | T001–T013 (13 tasks) |

Tasks ready. You can now start Ralph Wiggum on high-priority tasks or run `/sp.implement` for code gen.
