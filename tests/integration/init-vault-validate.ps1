#!/usr/bin/env pwsh
# init-vault-validate.ps1 — Integration test for vault initialization (T007/US1)
# Creates a temp directory, runs init-vault.ps1, validates all outputs.

$ErrorActionPreference = 'Stop'

$testDir = Join-Path $env:TEMP "vault-test-$(Get-Random)"
$scriptsDir = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent | Join-Path -ChildPath 'scripts'

try {
    # Setup: create minimal vault marker
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $testDir '.claude') -Force | Out-Null

    Write-Host '=== Test 1: Fresh initialization ===' -ForegroundColor Cyan

    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null

    # Verify all 17 directories
    $expectedDirs = @(
        'Needs_Action/emails', 'Needs_Action/whatsapp', 'Needs_Action/finance',
        'Needs_Action/social', 'Needs_Action/general',
        'In_Progress/email-agent', 'In_Progress/whatsapp-agent',
        'In_Progress/finance-agent', 'In_Progress/social-agent',
        'In_Progress/general-agent',
        'Done', 'Pending_Approval', 'Plans', 'Briefings', 'Accounting'
    )

    $pass = $true
    foreach ($dir in $expectedDirs) {
        $fullPath = Join-Path $testDir $dir
        if (-not (Test-Path $fullPath -PathType Container)) {
            Write-Host "  FAIL: Missing directory $dir" -ForegroundColor Red
            $pass = $false
        }
    }

    # Verify placeholder files
    $handbook = Join-Path $testDir 'Company_Handbook.md'
    $dashboard = Join-Path $testDir 'Dashboard.md'

    if (-not (Test-Path $handbook)) {
        Write-Host '  FAIL: Company_Handbook.md not created' -ForegroundColor Red
        $pass = $false
    }
    else {
        $content = Get-Content $handbook -Raw
        if ($content -notmatch 'Business Rules') {
            Write-Host '  FAIL: Company_Handbook.md missing Business Rules section' -ForegroundColor Red
            $pass = $false
        }
    }

    if (-not (Test-Path $dashboard)) {
        Write-Host '  FAIL: Dashboard.md not created' -ForegroundColor Red
        $pass = $false
    }
    else {
        $content = Get-Content $dashboard -Raw
        if ($content -notmatch 'Pending Tasks by Domain') {
            Write-Host '  FAIL: Dashboard.md missing domain table' -ForegroundColor Red
            $pass = $false
        }
    }

    if ($pass) { Write-Host '  PASS: All 17 directories and placeholder files created' -ForegroundColor Green }

    Write-Host '=== Test 2: Idempotency ===' -ForegroundColor Cyan

    # Drop a test file to verify it survives re-init
    $testFile = Join-Path $testDir 'Needs_Action/emails/test.md'
    Set-Content -Path $testFile -Value 'test content'

    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null

    if (Test-Path $testFile) {
        $content = Get-Content $testFile -Raw
        if ($content.Trim() -eq 'test content') {
            Write-Host '  PASS: Existing files preserved after re-init' -ForegroundColor Green
        }
        else {
            Write-Host '  FAIL: File content changed after re-init' -ForegroundColor Red
        }
    }
    else {
        Write-Host '  FAIL: Existing file deleted by re-init' -ForegroundColor Red
    }

    # Verify handbook not overwritten
    $handbookBefore = Get-Content $handbook -Raw
    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null
    $handbookAfter = Get-Content $handbook -Raw

    if ($handbookBefore -eq $handbookAfter) {
        Write-Host '  PASS: Placeholder files not overwritten on re-init' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Placeholder files overwritten on re-init' -ForegroundColor Red
    }

    Write-Host "`n=== All US1 tests complete ===" -ForegroundColor Cyan
}
finally {
    # Cleanup
    if (Test-Path $testDir) {
        Remove-Item $testDir -Recurse -Force
    }
}
