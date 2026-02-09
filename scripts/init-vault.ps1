#!/usr/bin/env pwsh
# init-vault.ps1 — Initialize the AI Employee Vault folder structure (OP-001)
# Creates all canonical directories and placeholder files. Idempotent.

[CmdletBinding()]
param(
    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot

# Canonical directory list (17 directories)
$directories = @(
    'Needs_Action/emails',
    'Needs_Action/whatsapp',
    'Needs_Action/finance',
    'Needs_Action/social',
    'Needs_Action/general',
    'In_Progress/email-agent',
    'In_Progress/whatsapp-agent',
    'In_Progress/finance-agent',
    'In_Progress/social-agent',
    'In_Progress/general-agent',
    'Done',
    'Pending_Approval',
    'Plans',
    'Briefings',
    'Accounting'
)

$created = @()
$existed = @()

foreach ($dir in $directories) {
    $fullPath = Join-Path $root $dir
    if (-not (Test-Path $fullPath -PathType Container)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
        $created += $dir
    }
    else {
        $existed += $dir
    }
}

# Placeholder: Company_Handbook.md
$handbookPath = Join-Path $root 'Company_Handbook.md'
$handbookCreated = $false
if (-not (Test-Path $handbookPath)) {
    $handbookContent = @"
# Company Handbook

> This is the authoritative source for all business rules, domain definitions,
> folder structures, routing logic, and agent assignments.
> See Constitution Principle VIII.

## Business Rules

TODO: Define business rules (payment terms, client SLAs, response times)

## Domain Definitions

| Domain | Description | Agent |
|--------|-------------|-------|
| email | Email drafts, replies, inbox items | email-agent |
| whatsapp | WhatsApp messages, chat logs | whatsapp-agent |
| finance | Invoices, budgets, payments, expenses | finance-agent |
| social | Social media posts, content calendars | social-agent |
| general | Anything not clearly fitting above | general-agent |

## Agent Assignments

- **main-orchestrator-ceo**: Top-level routing and dashboard updates
- **email-sub-agent**: Processes email tasks from In_Progress/email-agent/
- **whatsapp-sub-agent**: Processes WhatsApp tasks from In_Progress/whatsapp-agent/
- **finance-sub-agent**: Processes finance tasks from In_Progress/finance-agent/
- **social-media-agent**: Processes social tasks from In_Progress/social-agent/

## Folder Structure

See constitution.md Architecture & Workflow Standards section.

## Approval Thresholds

- **Payments**: Human approval required for amounts > PKR 10,000
- **Invoices**: Human approval required for sends > PKR 50,000
- **New payees**: Always require human approval regardless of amount
- **Outbound comms**: All emails, WhatsApp, social posts via Pending_Approval/

## Communication Language

- Default: Professional English
- Switch to Urdu only if client initiates in Urdu
- Never mix languages in a single message
"@
    Set-Content -Path $handbookPath -Value $handbookContent -Encoding UTF8
    $handbookCreated = $true
}

# Placeholder: Dashboard.md
$dashboardPath = Join-Path $root 'Dashboard.md'
$dashboardCreated = $false
if (-not (Test-Path $dashboardPath)) {
    $dashboardContent = @"
# AI Employee Vault - Dashboard
**Last Updated:** $(Get-IsoDate)

## Pending Tasks by Domain
| Domain | Count | Files |
|--------|-------|-------|
| email | 0 | - |
| whatsapp | 0 | - |
| finance | 0 | - |
| social | 0 | - |
| general | 0 | - |

## Recently Completed (Done)
_No completed items yet._

## Pending Approval Alerts
_No items awaiting approval._

## Routing Plans Created This Cycle
_None._

## Status: IDLE
"@
    Set-Content -Path $dashboardPath -Value $dashboardContent -Encoding UTF8
    $dashboardCreated = $true
}

# Output
$result = @{
    vault_root         = $root
    directories_created = $created
    directories_existed = $existed
    total_directories   = $directories.Count
    handbook_created    = $handbookCreated
    dashboard_created   = $dashboardCreated
}

if ($Json) {
    $result | ConvertTo-Json -Compress
}
else {
    Write-Output "Vault initialized at: $root"
    Write-Output "Directories created: $($created.Count) | Already existed: $($existed.Count)"
    if ($handbookCreated) { Write-Output "Created: Company_Handbook.md" }
    if ($dashboardCreated) { Write-Output "Created: Dashboard.md" }
}
