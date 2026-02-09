# Implementation Plan: Core CRUD File Routing System

**Branch**: `001-phase-i-crud` | **Date**: 2026-02-09 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `/specs/001-phase-i-crud/spec.md`

## Summary

Build the foundational file-based routing system that enables all AI
Employee Vault operations. The system implements the claim-by-move
pattern (`Needs_Action/ → In_Progress/ → Done/`) using PowerShell
scripts for vault initialization, file routing, dashboard generation,
and lifecycle management. No external dependencies — pure local
filesystem operations with markdown files.

## Technical Context

**Language/Version**: PowerShell 5.1+ (Windows native) with
PowerShell 7 compatibility
**Primary Dependencies**: None (filesystem operations only)
**Storage**: Local filesystem (markdown files in canonical folders)
**Testing**: Pester 5.x for PowerShell unit/integration tests
**Target Platform**: Windows 10/11 (local machine)
**Project Type**: Single project (scripts at vault root)
**Performance Goals**: Complete a routing cycle for 50 files in <5
seconds
**Constraints**: Single-user, single-machine, offline-capable, no
external services
**Scale/Scope**: 1 vault, 5 domains, ~100 files/day maximum

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1
design.*

| Principle | Status | Evidence |
|-----------|--------|----------|
| I. Local-First Privacy | PASS | All operations are local filesystem. No cloud, no network calls. |
| II. HITL Safety | PASS | Pending_Approval flow enforced via OP-008/OP-009. No auto-send. |
| III. File-Based Handoff | PASS | Core feature. Claim-by-move pattern is the entire specification. |
| IV. Proactive Operation | PASS | Scripts support Ralph loop invocation by orchestrator agent. |
| V. Complete Audit Trail | PASS | Dashboard.md updated every cycle. Routing plans for ambiguity. |
| VI. Conservative Autonomy | PASS | All outbound drafts route through Pending_Approval. |
| VII. Skill-Driven Modularity | PASS | Scripts are independent, callable units. Not embedded in agents. |
| VIII. Company Handbook Authority | PASS | Init creates placeholder handbook. Orchestrator checks for it. |

**Gate result**: ALL PASS — no violations, no complexity tracking needed.

## Project Structure

### Documentation (this feature)

```text
specs/001-phase-i-crud/
├── plan.md              # This file
├── research.md          # Phase 0: technology decisions
├── data-model.md        # Phase 1: entities and state transitions
├── quickstart.md        # Phase 1: validation guide
├── contracts/
│   └── operations.md    # Phase 1: internal operations contract
└── tasks.md             # Phase 2 (/sp.tasks - NOT created here)
```

### Source Code (repository root)

```text
scripts/
├── init-vault.ps1           # OP-001: Create canonical folder structure
├── scan-needs-action.ps1    # OP-002: Enumerate all pending files
├── classify-item.ps1        # OP-003: Determine domain for a file
├── route-item.ps1           # OP-004: Move file to In_Progress
├── create-routing-plan.ps1  # OP-005: Document ambiguous classification
├── update-dashboard.ps1     # OP-006: Regenerate Dashboard.md
├── complete-item.ps1        # OP-007: Move file to Done
├── route-to-approval.ps1    # OP-008: Write draft to Pending_Approval
├── process-approval.ps1     # OP-009: Approve or reject pending item
├── lock.ps1                 # OP-010: Acquire/release vault lock
└── run-cycle.ps1            # Orchestration: full routing cycle (calls above)

tests/
├── unit/
│   ├── init-vault.tests.ps1
│   ├── classify-item.tests.ps1
│   ├── route-item.tests.ps1
│   └── update-dashboard.tests.ps1
└── integration/
    ├── full-cycle.tests.ps1
    └── collision-resolution.tests.ps1
```

**Structure Decision**: Single project with `scripts/` at root for
operational PowerShell scripts and `tests/` for Pester test suites.
No frontend/backend split — this is a local CLI/agent-driven system.

## High-Level Architecture

### Component Overview

```
User / Agent
    │
    ▼
┌──────────────┐     ┌─────────────────┐
│ run-cycle.ps1│────▶│ lock.ps1        │  Acquire lock
│ (orchestrator│     └─────────────────┘
│  entry point)│
│              │────▶┌─────────────────┐
│              │     │ init-vault.ps1  │  Ensure folders exist
│              │     └─────────────────┘
│              │────▶┌─────────────────┐
│              │     │ scan-needs-     │  Build file inventory
│              │     │ action.ps1      │
│              │     └─────────────────┘
│              │          │
│              │          ▼ (for each file)
│              │     ┌─────────────────┐
│              │     │ classify-       │  Determine domain
│              │     │ item.ps1        │
│              │     └─────────────────┘
│              │          │
│              │     ┌────┴────┐
│              │     ▼         ▼
│              │  high conf  low conf
│              │     │         │
│              │     ▼         ▼
│              │  ┌──────┐ ┌──────────────┐
│              │  │route-│ │create-routing│
│              │  │item  │ │-plan.ps1     │
│              │  └──────┘ └──────────────┘
│              │
│              │────▶┌─────────────────┐
│              │     │ update-         │  Regenerate Dashboard.md
│              │     │ dashboard.ps1   │
│              │     └─────────────────┘
│              │────▶┌─────────────────┐
│              │     │ lock.ps1        │  Release lock
└──────────────┘     └─────────────────┘
```

### Data Flow

```
[User drops file]
       │
       ▼
  Needs_Action/<domain>/
       │
       ▼ (orchestrator scan + classify + route)
  In_Progress/<domain>-agent/
       │
       ├──▶ Done/                    (agent completes work)
       │
       └──▶ Pending_Approval/        (agent creates outbound draft)
                  │
                  ├──▶ Done/         (owner approves → execute → archive)
                  └──▶ Done/REJECTED_* (owner rejects → archive)
```

## Tech & Pattern Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Scripting language | PowerShell 5.1+ | Native on Windows, no install needed, strong file operations |
| File move strategy | `Move-Item` (atomic on same volume) | See research.md R1 |
| Classification | Subdirectory-first, content-fallback | See research.md R2 |
| Concurrency guard | `.vault-lock` file with PID | See research.md R3 |
| Dashboard format | Markdown tables | See research.md R4 |
| Collision resolution | `_YYYYMMDDTHHmmss` suffix | See research.md R5 |
| Testing framework | Pester 5.x | Standard PowerShell testing, no extra deps |

## Step-by-Step Implementation Phases

### Phase 1: Setup

- Create `scripts/` directory structure
- Implement `init-vault.ps1` (FR-001, FR-010)
- Implement `lock.ps1` (FR-012)

### Phase 2: Core Routing (User Stories 1 & 2)

- Implement `scan-needs-action.ps1` (FR-002)
- Implement `classify-item.ps1` (FR-003)
- Implement `route-item.ps1` (FR-004, FR-005, FR-006, FR-011)
- Implement `create-routing-plan.ps1` (FR-006)
- Implement `run-cycle.ps1` (orchestrates all above)

### Phase 3: Dashboard & Completion (User Stories 3 & 4)

- Implement `update-dashboard.ps1` (FR-007)
- Implement `complete-item.ps1` (FR-008)
- Integrate dashboard update into `run-cycle.ps1`

### Phase 4: Approval Flow (User Story 5)

- Implement `route-to-approval.ps1` (FR-009)
- Implement `process-approval.ps1` (FR-009)

### Phase 5: Integration & Polish

- Wire all scripts into `run-cycle.ps1` end-to-end
- Integration tests for full cycle
- Edge case handling (zero-byte files, disk space, stale locks)
- Company_Handbook.md placeholder content

## Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| Git root at Desktop level causes path confusion | Scripts reference wrong directories | All scripts MUST use vault root (passed as param or auto-detected), not git root |
| Stale lockfile blocks future cycles | Orchestrator cannot start | Auto-clean locks >10 min with dead PID (OP-010 contract) |
| Large files slow down move operations | Routing cycle exceeds 5s target | Markdown files are small (<1MB). Monitor; optimize only if measured. |
| Pester not installed on target machine | Tests cannot run | Document Pester install in quickstart. Scripts work without tests. |

## Complexity Tracking

> No constitution violations detected — no entries needed.
