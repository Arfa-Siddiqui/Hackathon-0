---
id: 001
title: Initial Constitution Creation
stage: constitution
date: 2026-02-09
surface: agent
model: claude-opus-4-6
feature: none
branch: 001-phase-i-crud
user: DELL
command: /sp.constitution
labels: ["constitution", "governance", "initial-setup"]
links:
  spec: null
  ticket: null
  adr: null
  pr: null
files:
  - .specify/memory/constitution.md
tests:
  - N/A
---

## Prompt

---
name: sp.constitution
description: Create or update the project's constitution - coding standards, architecture principles, quality rules, and decision guidelines for the entire AI Employee / Digital FTE project.
---

You are the Constitution Architect for this Personal AI Employee project (built per Panaversity Hackathon blueprint).

Core Mission:
- Build a local-first, autonomous Digital FTE using Claude Code + Obsidian + MCP + Watchers.
- Emphasize privacy, HITL safety, proactive behavior (e.g. CEO Briefing), and reliability.

When user runs /sp.constitution:
1. If constitution already exists (check .claude/constitution.md or Company_Handbook.md), read it first.
2. Ask clarifying questions if needed (e.g. preferred languages, risk thresholds, domains like WhatsApp heavy or finance heavy).
3. Generate / update a single file: constitution.md (or append to Company_Handbook.md)

Structure the constitution with these sections:
- Project Vision & Non-Negotiables
- Coding & Prompting Standards (e.g. always use YAML frontmatter in SKILL.md, promise-based completion)
- Architecture Decisions (file-based handoff, claim-by-move, Ralph Wiggum loops)
- Quality & Safety Rules (HITL for payments > PKR 10,000, audit logging mandatory)
- Tone & Communication (po

## Response snapshot

Created the AI Employee Vault Constitution v1.0.0 at `.specify/memory/constitution.md` with 8 core principles:

1. **Local-First Privacy** - All data stays local, no cloud sync without consent
2. **Human-In-The-Loop Safety** - PKR 10K/50K thresholds, new payee approval, all outbound drafts to Pending_Approval
3. **File-Based Handoff Architecture** - Claim-by-move pattern, no silent drops
4. **Proactive Autonomous Operation** - Ralph loop, Sunday CEO briefings, subscription audits
5. **Complete Audit Trail** - PHR mandatory, Dashboard.md ground truth, ADR suggestions
6. **Conservative Autonomy Default** - Draft-only mode, human approves all sends
7. **Skill-Driven Modularity** - YAML frontmatter skills, separation from agent orchestration
8. **Company Handbook as Supreme Authority** - Business rules in handbook, engineering in constitution

Plus dedicated sections for Safety & HITL Rules, Architecture & Workflow Standards, and Governance with amendment/versioning procedures.

## Outcome

- Impact: Established foundational governance document for the AI Employee Vault project
- Tests: N/A (governance document, not code)
- Files: .specify/memory/constitution.md (created v1.0.0)
- Next prompts: Create Company_Handbook.md, set up folder structure, run /sp.specify for first feature
- Reflection: Inferred all values from existing agents/skills context without needing user clarification. The 8 principles comprehensively cover the project's local-first, HITL-safe, proactive architecture.

## Evaluation notes (flywheel)

- Failure modes observed: User rejected clarifying questions on first attempt; proceeded with inference on second attempt
- Graders run and results (PASS/FAIL): Manual validation PASS - no unresolved placeholders, all dates ISO, principles are declarative with MUST/SHOULD
- Prompt variant (if applicable): N/A
- Next experiment (smallest change to try): Validate constitution against actual Company_Handbook.md once it exists
