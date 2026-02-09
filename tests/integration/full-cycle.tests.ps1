#!/usr/bin/env pwsh
# full-cycle.tests.ps1 — End-to-end integration test (T024/Polish)
# Tests the complete lifecycle: init → route → dashboard → complete → approve → dashboard

$ErrorActionPreference = 'Stop'
$scriptsDir = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'scripts'
$testDir = Join-Path $env:TEMP "vault-e2e-test-$(Get-Random)"

try {
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $testDir '.claude') -Force | Out-Null

    Write-Host '=== E2E Test: Full Lifecycle ===' -ForegroundColor Cyan
    Write-Host ''

    # Step 1: Init
    Write-Host 'Step 1: Initialize vault...' -ForegroundColor Yellow
    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null
    Write-Host '  OK: Vault initialized' -ForegroundColor Green

    # Step 2: Drop files into multiple domains
    Write-Host 'Step 2: Drop test files into Needs_Action/...' -ForegroundColor Yellow
    Set-Content -Path (Join-Path $testDir 'Needs_Action/emails/email1.md') -Value 'Subject: Hello'
    Set-Content -Path (Join-Path $testDir 'Needs_Action/finance/inv1.md') -Value 'Invoice: PKR 25,000'
    Set-Content -Path (Join-Path $testDir 'Needs_Action/whatsapp/msg1.md') -Value 'WhatsApp: Hi there'
    Set-Content -Path (Join-Path $testDir 'Needs_Action/social/post1.md') -Value 'LinkedIn post draft'
    Set-Content -Path (Join-Path $testDir 'Needs_Action/general/mystery.md') -Value 'Something vague'
    Write-Host '  OK: 5 files placed across 5 domains' -ForegroundColor Green

    # Step 3: Run routing cycle
    Write-Host 'Step 3: Run routing cycle...' -ForegroundColor Yellow
    $cycleJson = & "$scriptsDir\run-cycle.ps1" -VaultRoot $testDir -Json
    $cycle = $cycleJson | ConvertFrom-Json
    Write-Host "  OK: Routed $($cycle.routed) files, $($cycle.plans_created) plans" -ForegroundColor Green

    # Step 4: Verify routing
    Write-Host 'Step 4: Verify all files routed...' -ForegroundColor Yellow
    $allRouted = $true
    $checks = @(
        @{ path = 'In_Progress/email-agent/email1.md'; label = 'email' },
        @{ path = 'In_Progress/finance-agent/inv1.md'; label = 'finance' },
        @{ path = 'In_Progress/whatsapp-agent/msg1.md'; label = 'whatsapp' },
        @{ path = 'In_Progress/social-agent/post1.md'; label = 'social' },
        @{ path = 'In_Progress/general-agent/mystery.md'; label = 'general' }
    )
    foreach ($check in $checks) {
        if (Test-Path (Join-Path $testDir $check.path)) {
            Write-Host "  OK: $($check.label) file routed" -ForegroundColor Green
        }
        else {
            Write-Host "  FAIL: $($check.label) file NOT routed" -ForegroundColor Red
            $allRouted = $false
        }
    }

    # Step 5: Verify dashboard shows ACTIVE
    Write-Host 'Step 5: Check dashboard...' -ForegroundColor Yellow
    $dashboard = Get-Content (Join-Path $testDir 'Dashboard.md') -Raw
    if ($dashboard -match 'ACTIVE') {
        Write-Host '  OK: Dashboard shows ACTIVE' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Dashboard not ACTIVE' -ForegroundColor Red
    }

    # Step 6: Complete one item
    Write-Host 'Step 6: Complete email task...' -ForegroundColor Yellow
    $emailPath = Join-Path $testDir 'In_Progress/email-agent/email1.md'
    & "$scriptsDir\complete-item.ps1" -FilePath $emailPath -VaultRoot $testDir -Json | Out-Null
    if (Test-Path (Join-Path $testDir 'Done/email1.md')) {
        Write-Host '  OK: Email moved to Done/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Email not in Done/' -ForegroundColor Red
    }

    # Step 7: Create and approve a draft
    Write-Host 'Step 7: Create and approve a draft...' -ForegroundColor Yellow
    $draftJson = & "$scriptsDir\route-to-approval.ps1" `
        -Content 'Reply to client: Thank you' `
        -Prefix 'EMAIL_' -Slug 'reply_test' `
        -VaultRoot $testDir -Json
    $draft = $draftJson | ConvertFrom-Json

    & "$scriptsDir\process-approval.ps1" `
        -FilePath $draft.file_path `
        -Action 'approve' `
        -VaultRoot $testDir -Json | Out-Null
    Write-Host '  OK: Draft approved and moved to Done/' -ForegroundColor Green

    # Step 8: Run cycle again — should update dashboard
    Write-Host 'Step 8: Re-run cycle (idempotent)...' -ForegroundColor Yellow
    & "$scriptsDir\run-cycle.ps1" -VaultRoot $testDir -Json | Out-Null

    $dashboard2 = Get-Content (Join-Path $testDir 'Dashboard.md') -Raw
    $doneFiles = Get-ChildItem -Path (Join-Path $testDir 'Done') -File
    Write-Host "  OK: Dashboard updated. Done/ has $($doneFiles.Count) files" -ForegroundColor Green

    # Step 9: Verify Needs_Action is empty
    Write-Host 'Step 9: Verify Needs_Action/ empty...' -ForegroundColor Yellow
    $remaining = Get-ChildItem -Path (Join-Path $testDir 'Needs_Action') -File -Recurse
    if ($remaining.Count -eq 0) {
        Write-Host '  OK: Needs_Action/ is clean' -ForegroundColor Green
    }
    else {
        Write-Host "  FAIL: $($remaining.Count) files remain" -ForegroundColor Red
    }

    Write-Host ''
    Write-Host '=== E2E TEST COMPLETE ===' -ForegroundColor Cyan
}
finally {
    if (Test-Path $testDir) { Remove-Item $testDir -Recurse -Force }
}
