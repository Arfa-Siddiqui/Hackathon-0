#!/usr/bin/env pwsh
# update-dashboard.ps1 — Regenerate Dashboard.md with current vault state (OP-006)

[CmdletBinding()]
param(
    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot

# Scan In_Progress/ by agent folder
$agentDomains = @(
    @{ domain = 'email';    folder = 'email-agent' },
    @{ domain = 'whatsapp'; folder = 'whatsapp-agent' },
    @{ domain = 'finance';  folder = 'finance-agent' },
    @{ domain = 'social';   folder = 'social-agent' },
    @{ domain = 'general';  folder = 'general-agent' }
)

$domainRows = @()
$totalInProgress = 0

foreach ($agent in $agentDomains) {
    $agentDir = Join-Path (Join-Path $root 'In_Progress') $agent.folder
    $files = @()
    if (Test-Path $agentDir -PathType Container) {
        $files = Get-ChildItem -Path $agentDir -File
    }
    $count = $files.Count
    $totalInProgress += $count
    $fileList = if ($count -gt 0) { ($files | ForEach-Object { $_.Name }) -join ', ' } else { '-' }
    $domainRows += "| $($agent.domain) | $count | $fileList |"
}

# Scan Pending_Approval/
$pendingDir = Join-Path $root 'Pending_Approval'
$pendingFiles = @()
if (Test-Path $pendingDir -PathType Container) {
    $pendingFiles = Get-ChildItem -Path $pendingDir -File
}

$pendingSection = if ($pendingFiles.Count -gt 0) {
    ($pendingFiles | ForEach-Object { "- **$($_.Name)**" }) -join "`n"
}
else {
    '_No items awaiting approval._'
}

# Scan Done/ (last 10)
$doneDir = Join-Path $root 'Done'
$doneFiles = @()
if (Test-Path $doneDir -PathType Container) {
    $doneFiles = Get-ChildItem -Path $doneDir -File | Sort-Object LastWriteTime -Descending | Select-Object -First 10
}

$doneSection = if ($doneFiles.Count -gt 0) {
    ($doneFiles | ForEach-Object { "- $($_.Name) _($(Get-Date $_.LastWriteTime -Format 'yyyy-MM-dd HH:mm'))_" }) -join "`n"
}
else {
    '_No completed items yet._'
}

# Scan Plans/ for recent routing plans
$plansDir = Join-Path $root 'Plans'
$planFiles = @()
if (Test-Path $plansDir -PathType Container) {
    $planFiles = Get-ChildItem -Path $plansDir -File -Filter 'main_routing_*' | Sort-Object LastWriteTime -Descending | Select-Object -First 5
}

$plansSection = if ($planFiles.Count -gt 0) {
    ($planFiles | ForEach-Object { "- $($_.Name)" }) -join "`n"
}
else {
    '_None._'
}

# Determine status
$status = if ($totalInProgress -eq 0 -and $pendingFiles.Count -eq 0) { 'IDLE' } else { 'ACTIVE' }

# Generate dashboard
$dashboard = @"
# AI Employee Vault - Dashboard
**Last Updated:** $(Get-IsoDate)

## Pending Tasks by Domain
| Domain | Count | Files |
|--------|-------|-------|
$($domainRows -join "`n")

## Recently Completed (Done)
$doneSection

## Pending Approval Alerts
$pendingSection

## Routing Plans Created This Cycle
$plansSection

## Status: $status
"@

$dashboardPath = Join-Path $root 'Dashboard.md'
Set-Content -Path $dashboardPath -Value $dashboard -Encoding UTF8

$result = @{
    dashboard_path  = $dashboardPath
    in_progress     = $totalInProgress
    pending_approval = $pendingFiles.Count
    done_recent     = $doneFiles.Count
    plans           = $planFiles.Count
    status          = $status
}

if ($Json) {
    $result | ConvertTo-Json -Compress
}
else {
    Write-Output "Dashboard updated: $dashboardPath"
    Write-Output "In-Progress: $totalInProgress | Pending: $($pendingFiles.Count) | Done (recent): $($doneFiles.Count) | Status: $status"
}
