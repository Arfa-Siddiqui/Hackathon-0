# Data Model: Core CRUD File Routing System

**Feature**: 001-phase-i-crud
**Date**: 2026-02-09

## Entities

### Work Item

A markdown file that flows through the routing lifecycle.

| Attribute | Description |
|-----------|-------------|
| filename | Original filename (e.g., `reply_to_client.md`) |
| domain | Classified domain: email, whatsapp, finance, social, general |
| stage | Current lifecycle stage: needs_action, in_progress, done, pending_approval |
| source_path | Full path where the file currently resides |
| content | Raw markdown content (preserved byte-for-byte across moves) |
| created_at | Filesystem creation timestamp |
| moved_at | Timestamp of last move operation |

**State Transitions**:

```
needs_action --> in_progress   (orchestrator routes to domain agent)
in_progress  --> done          (domain agent marks complete)
in_progress  --> pending_approval (domain agent creates outbound draft)
pending_approval --> done      (owner approves; item executed and archived)
pending_approval --> done      (owner rejects; item archived with REJECTED_ prefix)
```

### Domain

One of 5 fixed categories that determines routing destination.

| Domain | Needs_Action Subfolder | In_Progress Agent Folder |
|--------|----------------------|------------------------|
| email | Needs_Action/emails/ | In_Progress/email-agent/ |
| whatsapp | Needs_Action/whatsapp/ | In_Progress/whatsapp-agent/ |
| finance | Needs_Action/finance/ | In_Progress/finance-agent/ |
| social | Needs_Action/social/ | In_Progress/social-agent/ |
| general | Needs_Action/general/ | In_Progress/general-agent/ |

### Routing Plan

Created when classification is ambiguous.

| Attribute | Description |
|-----------|-------------|
| filename | Generated: `main_routing_<slug>.md` |
| location | `Plans/` directory |
| original_file | Filename and path of the ambiguous work item |
| reason | Why classification was uncertain |
| suggested_domain | Best-guess domain with reasoning |
| action_needed | What human input is required |
| created_at | ISO 8601 timestamp |

### Dashboard

Singleton file at vault root.

| Section | Content |
|---------|---------|
| Last Updated | ISO 8601 timestamp |
| Pending Tasks by Domain | Table: domain, count, file list |
| Recently Completed | Last 10 items from Done/ |
| Pending Approval Alerts | Items in Pending_Approval/ |
| Routing Plans | New plans from current cycle |
| Status | ACTIVE or IDLE |

### Lockfile

Concurrency guard at vault root.

| Attribute | Description |
|-----------|-------------|
| filename | `.vault-lock` |
| location | Vault root |
| pid | Process ID of the owning orchestrator |
| started_at | ISO 8601 timestamp of lock acquisition |
| stale_threshold | 10 minutes (if lock older + PID dead, auto-clean) |

## Relationships

```
Work Item --[classified as]--> Domain
Work Item --[documented by]--> Routing Plan (only when ambiguous)
Domain    --[maps to]-------> Needs_Action subfolder + In_Progress agent folder
Dashboard --[aggregates]----> Work Items across all stages
Lockfile  --[guards]--------> Orchestration cycle (one at a time)
```
