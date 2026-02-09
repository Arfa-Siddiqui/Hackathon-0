#!/usr/bin/env pwsh
# approval-flow.tests.ps1 — Integration test for Pending_Approval flow (T020/US5)

$ErrorActionPreference = 'Stop'
$scriptsDir = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'scripts'
$testDir = Join-Path $env:TEMP "vault-approval-test-$(Get-Random)"

try {
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $testDir '.claude') -Force | Out-Null

    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null

    Write-Host '=== Test 1: Route draft to Pending_Approval/ ===' -ForegroundColor Cyan
    $draftContent = "Dear Client,`n`nThank you for your inquiry. We will process your request shortly.`n`nBest regards"

    $resultJson = & "$scriptsDir\route-to-approval.ps1" `
        -Content $draftContent `
        -Prefix 'EMAIL_' `
        -Slug 'reply_client' `
        -VaultRoot $testDir -Json
    $result = $resultJson | ConvertFrom-Json

    if (Test-Path $result.file_path) {
        Write-Host '  PASS: Draft saved to Pending_Approval/' -ForegroundColor Green
        $name = Split-Path $result.file_path -Leaf
        if ($name -match '^EMAIL_') {
            Write-Host '  PASS: Correct EMAIL_ prefix' -ForegroundColor Green
        }
        else {
            Write-Host '  FAIL: Missing EMAIL_ prefix' -ForegroundColor Red
        }
    }
    else {
        Write-Host '  FAIL: Draft file not created' -ForegroundColor Red
    }

    Write-Host '=== Test 2: Approve pending item ===' -ForegroundColor Cyan
    $approveJson = & "$scriptsDir\process-approval.ps1" `
        -FilePath $result.file_path `
        -Action 'approve' `
        -VaultRoot $testDir -Json
    $approveResult = $approveJson | ConvertFrom-Json

    if ((Test-Path $approveResult.destination) -and -not (Test-Path $result.file_path)) {
        Write-Host '  PASS: Approved item moved to Done/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Approved item not properly moved' -ForegroundColor Red
    }

    Write-Host '=== Test 3: Reject pending item ===' -ForegroundColor Cyan
    # Create another draft
    $draft2Json = & "$scriptsDir\route-to-approval.ps1" `
        -Content 'Draft invoice for rejection test' `
        -Prefix 'INV_' `
        -Slug 'test_invoice' `
        -VaultRoot $testDir -Json
    $draft2 = $draft2Json | ConvertFrom-Json

    $rejectJson = & "$scriptsDir\process-approval.ps1" `
        -FilePath $draft2.file_path `
        -Action 'reject' `
        -VaultRoot $testDir -Json
    $rejectResult = $rejectJson | ConvertFrom-Json

    $rejectedName = Split-Path $rejectResult.destination -Leaf
    if ($rejectedName -match '^REJECTED_') {
        Write-Host '  PASS: Rejected item has REJECTED_ prefix' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Missing REJECTED_ prefix' -ForegroundColor Red
    }

    if ((Test-Path $rejectResult.destination) -and -not (Test-Path $draft2.file_path)) {
        Write-Host '  PASS: Rejected item moved to Done/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Rejected item not properly moved' -ForegroundColor Red
    }

    # Verify Pending_Approval/ is empty
    $remaining = Get-ChildItem -Path (Join-Path $testDir 'Pending_Approval') -File
    if ($remaining.Count -eq 0) {
        Write-Host '  PASS: Pending_Approval/ is empty after processing' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Files remain in Pending_Approval/' -ForegroundColor Red
    }

    Write-Host "`n=== All US5 approval flow tests done ===" -ForegroundColor Cyan
}
finally {
    if (Test-Path $testDir) { Remove-Item $testDir -Recurse -Force }
}
