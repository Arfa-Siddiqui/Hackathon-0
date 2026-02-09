# Operations Contract: Core CRUD File Routing

**Feature**: 001-phase-i-crud
**Date**: 2026-02-09

These are internal operations exposed as PowerShell scripts or
agent-callable functions. Not REST APIs — this is a local file-based
system.

## OP-001: Initialize Vault

**Input**: Vault root path
**Output**: List of created directories (or confirmation all exist)
**Side effects**: Creates missing folders, creates placeholder
`Company_Handbook.md` and `Dashboard.md` if absent

**Contract**:
- MUST be idempotent (safe to run repeatedly)
- MUST NOT delete or modify existing folders/files
- MUST create all canonical directories per constitution

## OP-002: Scan Needs_Action

**Input**: Vault root path
**Output**: Inventory object `{ domain: [filepath, ...] }`
**Side effects**: None (read-only scan)

**Contract**:
- MUST enumerate every file in every subdirectory
- MUST NOT recurse beyond one level (domain subdirectories only)
- MUST report zero-byte files as valid items (classification handles them)

## OP-003: Classify Work Item

**Input**: File path, source subdirectory name
**Output**: `{ domain: string, confidence: "high" | "low" }`

**Contract**:
- If source subdirectory matches a known domain → `confidence: high`
- If source subdirectory is `general` → read content, apply keyword
  matching, return best-guess domain with `confidence: low`
- MUST return a domain in all cases (default: `general`)

## OP-004: Route Work Item

**Input**: Source file path, destination domain
**Output**: Destination file path (after move)

**Contract**:
- MUST move (not copy) the file
- MUST resolve filename collisions with timestamp suffix
- MUST preserve file content byte-for-byte
- MUST verify destination file exists after move
- MUST verify source file no longer exists after move
- On failure: leave source intact, return error

## OP-005: Create Routing Plan

**Input**: File path, reason for ambiguity, suggested domain
**Output**: Path to created routing plan in `Plans/`

**Contract**:
- Filename: `main_routing_<slug>_<timestamp>.md`
- MUST include: original file, location, reason, suggestion, date

## OP-006: Update Dashboard

**Input**: Vault root path
**Output**: Updated `Dashboard.md` content

**Contract**:
- MUST scan: In_Progress/, Pending_Approval/, Done/ (last 10)
- MUST produce markdown table with counts per domain
- MUST list Pending_Approval items as alerts
- MUST set status to IDLE if all folders empty, ACTIVE otherwise
- MUST include ISO 8601 timestamp

## OP-007: Complete Work Item

**Input**: File path in `In_Progress/`, target = `Done/`
**Output**: Destination file path

**Contract**:
- Same move semantics as OP-004 (collision resolution, verification)
- MUST NOT modify file content

## OP-008: Route to Pending Approval

**Input**: Draft content, domain prefix (EMAIL_, WA_, etc.), slug
**Output**: Path to created file in `Pending_Approval/`

**Contract**:
- Filename: `<PREFIX><slug>_<date>.md`
- MUST write content to Pending_Approval/
- MUST NOT send or execute the draft

## OP-009: Approve/Reject Pending Item

**Input**: File path in `Pending_Approval/`, action (approve|reject)
**Output**: Destination path in `Done/`

**Contract**:
- Approve: execute outbound action (MCP), move to Done/
- Reject: prepend `REJECTED_` to filename, move to Done/
- MUST NOT leave file in Pending_Approval/ after action

## OP-010: Acquire/Release Lock

**Input**: Vault root path
**Output**: Lock acquired (boolean), lock file path

**Contract**:
- Acquire: create `.vault-lock` with PID + timestamp; fail if exists
  and PID is still alive
- Release: delete `.vault-lock`
- Stale detection: if lock is >10 min old and PID is dead, auto-clean
