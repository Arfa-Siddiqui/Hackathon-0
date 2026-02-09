#!/usr/bin/env pwsh
# routing-cycle.tests.ps1 — Integration test for scan/classify/route cycle (T013/US2)

$ErrorActionPreference = 'Stop'
$scriptsDir = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'scripts'
$testDir = Join-Path $env:TEMP "vault-routing-test-$(Get-Random)"

try {
    # Setup: create vault with .claude marker
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $testDir '.claude') -Force | Out-Null

    # Init vault
    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null

    Write-Host '=== Test 1: Route email from emails/ ===' -ForegroundColor Cyan
    $emailFile = Join-Path $testDir 'Needs_Action/emails/client_reply.md'
    Set-Content -Path $emailFile -Value 'Subject: Re: Invoice follow-up'

    & "$scriptsDir\run-cycle.ps1" -VaultRoot $testDir -Json | Out-Null

    $dest = Join-Path $testDir 'In_Progress/email-agent/client_reply.md'
    if (Test-Path $dest) {
        Write-Host '  PASS: Email routed to email-agent/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Email not found in email-agent/' -ForegroundColor Red
    }
    if (-not (Test-Path $emailFile)) {
        Write-Host '  PASS: Source file removed from Needs_Action/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Source file still in Needs_Action/' -ForegroundColor Red
    }

    Write-Host '=== Test 2: Route finance file from finance/ ===' -ForegroundColor Cyan
    $financeFile = Join-Path $testDir 'Needs_Action/finance/invoice_abc.md'
    Set-Content -Path $financeFile -Value 'Invoice #001 - Amount: PKR 50,000'

    & "$scriptsDir\run-cycle.ps1" -VaultRoot $testDir -Json | Out-Null

    $dest = Join-Path $testDir 'In_Progress/finance-agent/invoice_abc.md'
    if (Test-Path $dest) {
        Write-Host '  PASS: Finance file routed to finance-agent/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Finance file not found in finance-agent/' -ForegroundColor Red
    }

    Write-Host '=== Test 3: Route ambiguous file from general/ ===' -ForegroundColor Cyan
    $generalFile = Join-Path $testDir 'Needs_Action/general/unknown_task.md'
    Set-Content -Path $generalFile -Value 'Something that does not match any keywords clearly.'

    & "$scriptsDir\run-cycle.ps1" -VaultRoot $testDir -Json | Out-Null

    $dest = Join-Path $testDir 'In_Progress/general-agent/unknown_task.md'
    if (Test-Path $dest) {
        Write-Host '  PASS: Ambiguous file routed to general-agent/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Ambiguous file not found in general-agent/' -ForegroundColor Red
    }

    # Check routing plan was created
    $plans = Get-ChildItem -Path (Join-Path $testDir 'Plans') -File -Filter 'main_routing_*'
    if ($plans.Count -gt 0) {
        Write-Host '  PASS: Routing plan created for low-confidence classification' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: No routing plan found in Plans/' -ForegroundColor Red
    }

    Write-Host '=== Test 4: Verify Needs_Action/ is empty ===' -ForegroundColor Cyan
    $remaining = Get-ChildItem -Path (Join-Path $testDir 'Needs_Action') -File -Recurse
    if ($remaining.Count -eq 0) {
        Write-Host '  PASS: All Needs_Action/ subdirectories are empty' -ForegroundColor Green
    }
    else {
        Write-Host "  FAIL: $($remaining.Count) files still in Needs_Action/" -ForegroundColor Red
    }

    Write-Host '=== Test 5: Dashboard updated ===' -ForegroundColor Cyan
    $dashboard = Get-Content (Join-Path $testDir 'Dashboard.md') -Raw
    if ($dashboard -match 'ACTIVE') {
        Write-Host '  PASS: Dashboard shows ACTIVE status' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Dashboard does not show ACTIVE' -ForegroundColor Red
    }

    Write-Host "`n=== All US2 routing tests complete ===" -ForegroundColor Cyan
}
finally {
    if (Test-Path $testDir) { Remove-Item $testDir -Recurse -Force }
}
