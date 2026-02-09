<!--
  === Sync Impact Report ===
  Version change: 0.0.0 (template) -> 1.0.0
  Modified principles: N/A (initial fill from template)
  Added sections:
    - 8 Core Principles (I through VIII)
    - Safety & Human-In-The-Loop Rules
    - Architecture & Workflow Standards
    - Governance
  Removed sections: None
  Templates requiring updates:
    - .specify/templates/plan-template.md — ⚠ pending (Constitution Check
      section references generic gates; update to reference these 8 principles)
    - .specify/templates/spec-template.md — ✅ no changes needed
    - .specify/templates/tasks-template.md — ✅ no changes needed
  Deferred TODOs: None
-->

# AI Employee Vault Constitution

## Core Principles

### I. Local-First Privacy

- All data MUST remain on the local machine by default. No cloud
  sync, external API calls, or third-party data sharing without
  explicit user consent.
- Secrets and tokens MUST use `.env` files. NEVER hardcode
  credentials in skill files, agent prompts, or markdown artifacts.
- MCP servers run locally. External MCP connections MUST be
  documented in Company_Handbook.md with justification.
- Rationale: The AI Employee handles sensitive business data
  (finances, client messages, invoices). Privacy is non-negotiable.

### II. Human-In-The-Loop Safety (NON-NEGOTIABLE)

- Financial transactions above PKR 10,000 MUST require human
  approval before execution.
- Invoices above PKR 50,000 MUST NOT be sent without human
  sign-off (per invoice-generator skill).
- Payments to new/unknown payees MUST always require approval
  regardless of amount.
- All outbound communication (emails, WhatsApp messages, social
  posts) MUST be drafted first and placed in `Pending_Approval/`
  before sending.
- Rationale: Autonomous agents can misroute, miscalculate, or
  misinterpret. The human remains the final authority on all
  externally-visible actions.

### III. File-Based Handoff Architecture

- All inter-agent communication MUST use the folder-based
  claim-by-move pattern:
  `Needs_Action/ -> In_Progress/ -> Done/`
- Files MUST NOT be deleted from `Needs_Action/`; they are moved.
- Filename collisions in `In_Progress/` MUST be resolved by
  appending a timestamp suffix. NEVER overwrite.
- Every file MUST be either routed to a domain agent folder or
  documented in a routing plan under `Plans/`.
- No file may be silently skipped or dropped.
- Rationale: File-based handoff is observable, debuggable, and
  works without databases or network services.

### IV. Proactive Autonomous Operation (Ralph Loop)

- The orchestrator agent MUST operate with a Ralph loop mindset:
  scan, classify, route, update, re-check, idle only when empty.
- CEO Briefings MUST be generated every Sunday evening
  automatically (ceo-briefing-generator skill).
- Subscription audits MUST flag inactive services (>30 days no
  activity) proactively during weekly cycles.
- The system MUST NOT exit prematurely or assume folder emptiness
  without scanning.
- Rationale: A Digital FTE that waits for instructions is not an
  employee. Proactive behavior delivers the core value proposition.

### V. Complete Audit Trail

- Every user interaction MUST produce a Prompt History Record
  (PHR) routed to `history/prompts/` by stage.
- Dashboard.md MUST reflect ground truth after every orchestration
  cycle. Stale dashboards are a defect.
- All routing decisions MUST be logged (file moved from X to Y).
- Architecturally significant decisions MUST be surfaced for ADR
  documentation (never auto-created; user consent required).
- Rationale: Traceability enables debugging, accountability, and
  continuous improvement of the AI Employee.

### VI. Conservative Autonomy Default

- The default operating mode is **draft-only**: the system drafts
  replies, invoices, posts, and plans but NEVER sends or executes
  without human approval.
- Approved items are moved from `Pending_Approval/` to execution
  only after explicit user sign-off.
- Auto-acknowledgment of low-risk items (read receipts, simple
  "thank you" replies) MAY be enabled only if explicitly
  configured in Company_Handbook.md.
- Rationale: Trust is built incrementally. The system earns
  autonomy by demonstrating reliability over time.

### VII. Skill-Driven Modularity

- Every reusable capability MUST be encoded as a Skill file in
  `.claude/Skills/` with YAML frontmatter (`name`, `description`).
- Skills MUST be self-contained: each skill file documents its
  rules, step-by-step process, and output location.
- Agent prompts in `.claude/agents/` define orchestration behavior;
  skills define domain execution. These concerns MUST NOT be mixed.
- New capabilities MUST be added as new skill files, not by
  expanding existing agent prompts.
- Rationale: Modularity enables independent testing, replacement,
  and scaling of capabilities without cascading changes.

### VIII. Company Handbook as Supreme Authority

- `Company_Handbook.md` is the authoritative source for all
  business rules, domain definitions, folder structures, routing
  logic, and agent assignments.
- When Company_Handbook.md conflicts with agent prompts, skill
  files, or this constitution on business-specific rules,
  Company_Handbook.md wins.
- This constitution governs engineering principles and system
  architecture. Company_Handbook.md governs business operations.
- If Company_Handbook.md is missing or unreadable, the orchestrator
  MUST halt and report the error immediately.
- Rationale: Separation of engineering governance (constitution)
  from business operations (handbook) prevents coupling and allows
  each to evolve independently.

## Safety & Human-In-The-Loop Rules

- **Payment thresholds**: PKR 10,000 general; PKR 50,000 invoice
  send. All new payees require approval regardless of amount.
- **Communication approval**: All outbound emails, WhatsApp
  messages, and social media posts route through
  `Pending_Approval/` with prefix conventions:
  - `EMAIL_*.md` for email drafts
  - `WA_*.md` for WhatsApp drafts
  - `SOCIAL_*.md` for social media drafts
  - `SUB_CANCEL_*.md` for subscription cancellations
  - `INV_*.md` for invoice sends
- **Escalation path**: When classification is ambiguous, route to
  `Needs_Action/general/` and create a routing plan in `Plans/`.
  NEVER guess a domain when uncertain.
- **Currency rules**: PKR for Pakistan-based clients; USD for
  international. GST at 17% applies to Pakistan clients only.
- **Language default**: Professional English for all client
  communication. Switch to Urdu only if the client initiates in
  Urdu. Never mix languages in a single message.

## Architecture & Workflow Standards

- **Folder structure** (canonical):
  ```
  AI_Employee_Vault/
  ├── Company_Handbook.md          # Business rules (supreme)
  ├── Dashboard.md                 # Live operational status
  ├── Needs_Action/                # Incoming work items
  │   ├── emails/
  │   ├── whatsapp/
  │   ├── finance/
  │   ├── social/
  │   └── general/
  ├── In_Progress/                 # Claimed by domain agents
  │   ├── email-agent/
  │   ├── whatsapp-agent/
  │   ├── finance-agent/
  │   ├── social-agent/
  │   └── general-agent/
  ├── Done/                        # Completed work
  ├── Pending_Approval/            # Awaiting human sign-off
  ├── Plans/                       # Routing plans, drafts
  ├── Briefings/                   # CEO briefings
  ├── Accounting/                  # Rates, transactions
  ├── .claude/
  │   ├── agents/                  # Agent definitions
  │   ├── Skills/                  # Skill files (YAML+MD)
  │   └── commands/                # Slash commands
  ├── .specify/
  │   ├── memory/constitution.md   # This file
  │   └── templates/               # SDD templates
  └── history/
      └── prompts/                 # PHR records
          ├── constitution/
          ├── general/
          └── <feature-name>/
  ```
- **Agent hierarchy**: main-orchestrator-ceo at top; domain agents
  (email, whatsapp, finance, social) as sub-agents. Orchestrator
  delegates by moving files; sub-agents process and complete.
- **Coding standards for skill files**:
  - MUST include YAML frontmatter with `name` and `description`
  - MUST document step-by-step process
  - MUST specify output file location and naming convention
  - MUST reference source data files (e.g., Rates.md, Bank_Transactions.md)
- **Coding standards for agent files**:
  - MUST include YAML frontmatter with `name`, `description`, `model`
  - MUST define operational loop or decision framework
  - MUST specify memory persistence path
  - MUST reference Company_Handbook.md as authority
- **Smallest viable diff**: Changes MUST be minimal and focused.
  Do not refactor unrelated code. Do not add features beyond scope.

## Governance

- This constitution governs all engineering and architectural
  decisions for the AI Employee Vault project.
- **Amendment procedure**: Any principle change MUST be documented
  via `/sp.constitution` with version bump. MAJOR for principle
  removal/redefinition, MINOR for additions, PATCH for wording.
- **Compliance review**: Every PR and agent change MUST verify
  alignment with these principles. The plan-template.md
  "Constitution Check" gate enforces this during planning.
- **Conflict resolution**: Engineering questions defer to this
  constitution. Business operation questions defer to
  Company_Handbook.md. When both are silent, ask the user.
- **PHR requirement**: Every user interaction MUST produce a PHR.
  Failure to create a PHR is a process defect, not a blocker.
- **ADR suggestions**: When architecturally significant decisions
  are detected (impact + alternatives + cross-cutting scope),
  suggest documentation via `/sp.adr`. NEVER auto-create ADRs.

**Version**: 1.0.0 | **Ratified**: 2026-02-09 | **Last Amended**: 2026-02-09
