# Research: Core CRUD File Routing System

**Feature**: 001-phase-i-crud
**Date**: 2026-02-09

## R1: File Move Strategy on Windows (Local Filesystem)

**Decision**: Use PowerShell `Move-Item` (or Node.js `fs.rename`) for
atomic file moves within the same filesystem volume.

**Rationale**: The vault runs entirely on one local machine (Windows).
`fs.rename` is atomic on the same volume. For cross-volume scenarios
(unlikely), fall back to copy-then-delete with verification.

**Alternatives considered**:
- Shell `mv` command via Git Bash — works but adds a dependency on
  Git Bash being available. PowerShell is native.
- Copy + delete pattern — non-atomic, risk of duplicate or lost
  files. Only use as fallback for cross-volume moves.

## R2: Domain Classification Strategy

**Decision**: Two-tier classification: (1) subdirectory-based primary
classification (file in `Needs_Action/emails/` → email domain), and
(2) content-based secondary classification only for files in
`Needs_Action/general/`.

**Rationale**: The user or an intake process places files into named
subdirectories. This is the simplest, most reliable signal. Content
analysis adds complexity and should only be used as a tiebreaker for
the `general` catch-all folder.

**Alternatives considered**:
- Content-only classification (NLP/keyword matching) — fragile,
  requires prompt engineering, adds latency. Rejected for MVP.
- Filename-prefix classification (`EMAIL_*.md`) — couples routing to
  naming conventions at intake. Less flexible than subdirectory routing.

## R3: Lockfile Mechanism

**Decision**: Use a `.vault-lock` file at the vault root. Check for
existence before starting a routing cycle; create on start, delete on
completion. Include PID and timestamp in the lockfile for debugging.

**Rationale**: Simple, observable (visible in file explorer), and does
not require external dependencies. Stale locks (PID no longer running)
can be detected and cleaned up.

**Alternatives considered**:
- OS-level file locking (flock/LockFileEx) — platform-specific,
  harder to debug, and overkill for a single-user system.
- Database/SQLite lock — introduces a storage dependency that
  violates the local-first file-based principle.

## R4: Dashboard Generation Format

**Decision**: Generate `Dashboard.md` as a markdown file with tables
using the format already defined in the orchestrator agent prompt
(domain count table, pending approval list, recent completions).

**Rationale**: Markdown is readable in Obsidian, VS Code, GitHub, and
any text editor. The orchestrator agent already defines the exact
format — reuse it for consistency.

**Alternatives considered**:
- JSON dashboard — machine-readable but not human-friendly in
  Obsidian. Could be a secondary output if needed later.
- HTML dashboard — richer formatting but requires a browser. Not
  aligned with the local-first Obsidian workflow.

## R5: Timestamp Suffix Format for Collision Resolution

**Decision**: Use ISO 8601 compact format `_YYYYMMDDTHHmmss` inserted
before the file extension. Example: `invoice.md` →
`invoice_20260209T143022.md`.

**Rationale**: Lexicographically sortable, unambiguous, no special
characters that cause filesystem issues on Windows.

**Alternatives considered**:
- UUID suffix — not human-readable, makes it hard to find files.
- Incrementing counter (`_1`, `_2`) — requires scanning existing
  files, race-prone without a lock.

## R6: Company_Handbook.md Placeholder Content

**Decision**: Generate a minimal placeholder with section headers that
the user can fill in. Include: Business Rules, Domain Definitions,
Agent Assignments, Folder Structure, Approval Thresholds.

**Rationale**: The constitution requires Company_Handbook.md to exist
(Principle VIII). A placeholder unblocks the system while signaling to
the user what needs to be filled in.

**Alternatives considered**:
- Generate a fully-populated handbook from constitution — would
  duplicate content and create a sync burden. Better to keep them
  separate per Principle VIII rationale.
