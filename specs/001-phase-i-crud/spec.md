# Feature Specification: Core CRUD File Routing System

**Feature Branch**: `001-phase-i-crud`
**Created**: 2026-02-09
**Status**: Draft
**Input**: User description: "Specify the core CRUD file routing system — the Needs_Action → In_Progress → Done file-based handoff pattern that all agents depend on."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Initialize Vault Folder Structure (Priority: P1)

As a vault owner, I want the complete folder structure to be created
automatically so that all agents have the directories they need to
operate from day one.

**Why this priority**: Without the canonical folder structure, no agent
can route, classify, or process any work. This is the foundation
everything else depends on.

**Independent Test**: Drop a test file into `Needs_Action/emails/` and
confirm the directory exists and accepts files. Verify all 5 domain
subdirectories exist under both `Needs_Action/` and `In_Progress/`.

**Acceptance Scenarios**:

1. **Given** a fresh AI Employee Vault with no operational folders,
   **When** the initialization process runs,
   **Then** all canonical directories are created:
   `Needs_Action/{emails,whatsapp,finance,social,general}`,
   `In_Progress/{email-agent,whatsapp-agent,finance-agent,social-agent,general-agent}`,
   `Done/`, `Pending_Approval/`, `Plans/`, `Briefings/`, `Accounting/`.

2. **Given** a vault where some folders already exist,
   **When** the initialization process runs,
   **Then** missing folders are created without disturbing existing
   folders or their contents.

3. **Given** a completed initialization,
   **When** a user lists the vault root,
   **Then** `Company_Handbook.md` and `Dashboard.md` placeholder files
   exist (created if missing).

---

### User Story 2 - Classify and Route Incoming Files (Priority: P1)

As the orchestrator agent, I want to read each file in `Needs_Action/`,
determine its domain (email, whatsapp, finance, social, general), and
move it to the correct `In_Progress/<domain>-agent/` folder so that
domain-specific sub-agents can process it.

**Why this priority**: Classification and routing is the core
operational loop of the entire system. Without it, work items stagnate
in `Needs_Action/` and nothing gets processed.

**Independent Test**: Place 3 test files (one email, one invoice, one
WhatsApp message) in `Needs_Action/` subdirectories. Run the routing
process. Confirm each file arrives in the correct `In_Progress/` agent
folder and no files remain in `Needs_Action/`.

**Acceptance Scenarios**:

1. **Given** a file named `reply_to_client.md` in `Needs_Action/emails/`,
   **When** the orchestrator scans and classifies it,
   **Then** the file is moved to `In_Progress/email-agent/reply_to_client.md`
   and no copy remains in `Needs_Action/emails/`.

2. **Given** a file in `Needs_Action/finance/` containing invoice data,
   **When** the orchestrator processes it,
   **Then** the file is moved to `In_Progress/finance-agent/`.

3. **Given** a file in `Needs_Action/general/` with ambiguous content
   that could be email or WhatsApp,
   **When** the orchestrator cannot confidently classify it,
   **Then** the file remains in `In_Progress/general-agent/` AND a
   routing plan is created in `Plans/` documenting the ambiguity.

4. **Given** a file whose name already exists in the destination
   `In_Progress/` folder,
   **When** the orchestrator attempts to move it,
   **Then** the system appends a timestamp suffix to the filename
   (e.g., `reply_to_client_20260209T143000.md`) and completes the move
   without overwriting the existing file.

---

### User Story 3 - Update Dashboard After Routing (Priority: P2)

As the vault owner, I want `Dashboard.md` to reflect the current state
of all folders after every routing cycle so that I have a single source
of truth for what work is pending, in progress, and done.

**Why this priority**: The dashboard is the owner's visibility layer.
Without it, the owner cannot see what the system is doing and must
manually inspect folders.

**Independent Test**: Run a routing cycle with known files. Open
`Dashboard.md` and verify it shows correct counts per domain, lists
pending approval items, and shows a recent timestamp.

**Acceptance Scenarios**:

1. **Given** the orchestrator has just completed a routing cycle,
   **When** the dashboard update step runs,
   **Then** `Dashboard.md` contains a table with file counts per domain
   for `In_Progress/`, items in `Pending_Approval/`, and recently
   completed items from `Done/`.

2. **Given** no files exist anywhere in the vault,
   **When** the dashboard update runs,
   **Then** `Dashboard.md` shows all zeros and status `IDLE`.

3. **Given** items exist in `Pending_Approval/`,
   **When** the dashboard update runs,
   **Then** those items are listed prominently with an alert flag so
   the owner can take action.

---

### User Story 4 - Move Completed Work to Done (Priority: P2)

As a domain agent, after I finish processing a file in `In_Progress/`,
I want to move the completed work item to `Done/` so that the routing
system tracks completed work and the dashboard reflects progress.

**Why this priority**: Closing the loop — moving from In_Progress to
Done — is essential for the dashboard to show accurate state and for
the owner to see what has been accomplished.

**Independent Test**: Place a file in `In_Progress/email-agent/`, mark
it as complete (move to `Done/`), and verify the dashboard reflects
the change.

**Acceptance Scenarios**:

1. **Given** a processed file `invoice_xyz.md` in
   `In_Progress/finance-agent/`,
   **When** the agent marks it as done,
   **Then** the file is moved to `Done/invoice_xyz.md` and no longer
   appears in `In_Progress/finance-agent/`.

2. **Given** a file being moved to `Done/` where a file with the
   same name already exists,
   **When** the move is attempted,
   **Then** the system appends a timestamp suffix to avoid overwriting.

---

### User Story 5 - Route Drafts to Pending Approval (Priority: P3)

As a domain agent, when I generate an outbound item (email reply,
WhatsApp message, invoice, social post), I want to place it in
`Pending_Approval/` with the correct prefix so the vault owner can
review and approve it before it is sent.

**Why this priority**: This enforces the conservative autonomy
principle (Constitution VI). Without this, outbound actions could
happen without human oversight.

**Independent Test**: Trigger an agent to draft an email reply.
Confirm the draft appears in `Pending_Approval/EMAIL_*.md` and is
NOT sent or moved to `Done/` until explicitly approved.

**Acceptance Scenarios**:

1. **Given** the email agent drafts a reply,
   **When** the draft is ready,
   **Then** it is written to `Pending_Approval/EMAIL_reply_client_20260209.md`
   using the `EMAIL_` prefix convention.

2. **Given** the finance agent generates an invoice,
   **When** the invoice is ready,
   **Then** it is written to `Pending_Approval/INV_clientname_20260209.md`.

3. **Given** an item in `Pending_Approval/` is approved by the owner,
   **When** the approval is signaled,
   **Then** the item is executed (sent via MCP) and moved to `Done/`.

4. **Given** an item in `Pending_Approval/` is rejected by the owner,
   **When** the rejection is signaled,
   **Then** the item is moved to `Done/` with a `REJECTED_` prefix
   and is NOT sent.

---

### Edge Cases

- What happens when `Needs_Action/` contains a zero-byte or corrupted
  file? System MUST move it to `In_Progress/general-agent/` and create
  a routing plan noting the issue.
- What happens when a domain subfolder under `Needs_Action/` does not
  match any known domain? System MUST create the folder, log a warning,
  and route the file to `general-agent`.
- What happens when the filesystem runs out of disk space during a
  move? System MUST detect the failure, leave the source file intact,
  and log the error in `Dashboard.md`.
- What happens when the orchestrator is invoked while another
  orchestrator cycle is already running? System MUST use a lockfile
  to prevent concurrent routing cycles.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST create the complete canonical folder structure
  on first run (all `Needs_Action/`, `In_Progress/`, `Done/`,
  `Pending_Approval/`, `Plans/`, `Briefings/`, `Accounting/` directories).
- **FR-002**: System MUST scan every subdirectory under `Needs_Action/`
  and enumerate all files during each routing cycle.
- **FR-003**: System MUST classify each file into one of 5 domains:
  email, whatsapp, finance, social, general.
- **FR-004**: System MUST move (not copy) files from `Needs_Action/`
  subdirectories to the corresponding `In_Progress/<domain>-agent/`
  folder.
- **FR-005**: System MUST resolve filename collisions by appending an
  ISO 8601 timestamp suffix before the file extension.
- **FR-006**: System MUST never silently drop or skip a file. Every file
  is either routed or documented in a `Plans/` routing plan.
- **FR-007**: System MUST update `Dashboard.md` after every routing
  cycle with current file counts per domain, pending approval items,
  and recent completions.
- **FR-008**: System MUST support moving completed files from
  `In_Progress/` to `Done/`.
- **FR-009**: System MUST support routing draft outputs to
  `Pending_Approval/` with domain-specific prefixes (`EMAIL_`, `WA_`,
  `SOCIAL_`, `SUB_CANCEL_`, `INV_`).
- **FR-010**: System MUST create placeholder `Company_Handbook.md`
  and `Dashboard.md` if they do not exist during initialization.
- **FR-011**: System MUST preserve original file content exactly
  during all move operations. No content modification during routing.
- **FR-012**: System MUST use a lockfile mechanism to prevent
  concurrent orchestration cycles from corrupting state.

### Key Entities

- **Work Item**: A markdown file representing a task, message, invoice,
  or other unit of work. Key attributes: filename, domain classification,
  current lifecycle stage (needs_action, in_progress, done,
  pending_approval), content, timestamps.
- **Domain**: One of 5 categories (email, whatsapp, finance, social,
  general) that determines which agent processes the work item.
- **Routing Plan**: A markdown file in `Plans/` documenting an
  ambiguous classification decision, including the file name, original
  location, reasoning, and suggested domain.
- **Dashboard**: A single markdown file (`Dashboard.md`) at the vault
  root that provides a real-time summary of all work item counts,
  statuses, and alerts.
- **Lifecycle Stage**: The progression state of a work item:
  `Needs_Action` → `In_Progress` → `Done` (with optional side-route
  to `Pending_Approval` before completion).

### Assumptions

- The vault runs on a single local machine. No multi-user concurrency
  beyond the lockfile guard for sequential orchestrator invocations.
- All work items are markdown (`.md`) files. Binary attachments are
  referenced by path within markdown files, not routed directly.
- The orchestrator is the only process that moves files between
  top-level lifecycle folders. Domain agents only read from their
  `In_Progress/` folder and write outputs to `Pending_Approval/` or
  signal completion.
- Domain classification is based on: (a) the subdirectory the file was
  placed in under `Needs_Action/`, and (b) file content analysis as a
  secondary signal when the subdirectory is `general`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: All 5 domain subdirectories under both `Needs_Action/`
  and `In_Progress/` exist after initialization, plus `Done/`,
  `Pending_Approval/`, `Plans/`, `Briefings/`, and `Accounting/`.
- **SC-002**: 100% of files placed in `Needs_Action/` are either
  routed to `In_Progress/` or documented in a routing plan within a
  single orchestration cycle — zero silent drops.
- **SC-003**: `Dashboard.md` accurately reflects file counts within
  one orchestration cycle of any file movement.
- **SC-004**: No file content is modified during any move operation
  (byte-for-byte identical before and after).
- **SC-005**: Filename collisions are resolved without data loss in
  100% of cases.
- **SC-006**: All outbound drafts appear in `Pending_Approval/` with
  correct domain prefixes before any external action is taken.
