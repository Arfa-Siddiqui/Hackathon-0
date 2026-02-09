# Quickstart: Core CRUD File Routing System

**Feature**: 001-phase-i-crud
**Date**: 2026-02-09

## Prerequisites

- Windows 10/11 with PowerShell 5.1+ (or PowerShell 7)
- Claude Code CLI installed
- AI Employee Vault repository cloned

## Step 1: Initialize the Vault

Run the vault initialization to create the folder structure:

```powershell
# From the AI_Employee_Vault root
.\scripts\init-vault.ps1
```

Expected output: all canonical directories created, placeholder
`Company_Handbook.md` and `Dashboard.md` generated.

**Verify**:
- `Needs_Action/` has 5 subdirectories (emails, whatsapp, finance,
  social, general)
- `In_Progress/` has 5 agent subdirectories
- `Done/`, `Pending_Approval/`, `Plans/`, `Briefings/`, `Accounting/`
  exist

## Step 2: Drop a Test Work Item

```powershell
# Create a test email file
Set-Content -Path "Needs_Action/emails/test_email.md" -Value "Subject: Test`nFrom: client@example.com`nBody: Please send invoice."
```

## Step 3: Run the Orchestrator

```powershell
# Invoke the main orchestrator agent
claude "Scan Needs_Action and route all files"
```

**Verify**:
- `test_email.md` moved to `In_Progress/email-agent/test_email.md`
- `Needs_Action/emails/` is empty
- `Dashboard.md` shows 1 item under email domain

## Step 4: Complete the Work Item

```powershell
# Simulate agent completing the task
claude "Mark In_Progress/email-agent/test_email.md as done"
```

**Verify**:
- `test_email.md` moved to `Done/test_email.md`
- `Dashboard.md` shows 0 in-progress, 1 in recently completed

## Step 5: Test Pending Approval Flow

```powershell
# Create a draft that needs approval
Set-Content -Path "Pending_Approval/EMAIL_reply_client_20260209.md" -Value "Draft reply: Thank you for your inquiry..."
```

**Verify**:
- File appears in `Dashboard.md` under Pending Approval Alerts
- File is NOT sent until manually approved

## Validation Checklist

- [ ] All 17 directories exist after init
- [ ] File moves from Needs_Action to In_Progress work
- [ ] File moves from In_Progress to Done work
- [ ] Dashboard.md updates after each operation
- [ ] Pending_Approval items are flagged in dashboard
- [ ] No file content is modified during any move
- [ ] Filename collision creates a timestamped copy
