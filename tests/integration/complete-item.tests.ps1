#!/usr/bin/env pwsh
# complete-item.tests.ps1 — Integration test for move-to-Done flow (T017/US4)

$ErrorActionPreference = 'Stop'
$scriptsDir = Join-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) 'scripts'
$testDir = Join-Path $env:TEMP "vault-complete-test-$(Get-Random)"

try {
    New-Item -ItemType Directory -Path $testDir -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $testDir '.claude') -Force | Out-Null

    & "$scriptsDir\init-vault.ps1" -VaultRoot $testDir -Json | Out-Null

    Write-Host '=== Test 1: Complete a file to Done/ ===' -ForegroundColor Cyan
    $testFile = Join-Path $testDir 'In_Progress/email-agent/handled_email.md'
    Set-Content -Path $testFile -Value 'Email processed and replied.'

    & "$scriptsDir\complete-item.ps1" -FilePath $testFile -VaultRoot $testDir -Json | Out-Null

    $dest = Join-Path $testDir 'Done/handled_email.md'
    if ((Test-Path $dest) -and -not (Test-Path $testFile)) {
        Write-Host '  PASS: File moved to Done/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: File not properly moved to Done/' -ForegroundColor Red
    }

    Write-Host '=== Test 2: Collision resolution in Done/ ===' -ForegroundColor Cyan
    # Create a file with the same name in In_Progress
    $testFile2 = Join-Path $testDir 'In_Progress/email-agent/handled_email.md'
    Set-Content -Path $testFile2 -Value 'Another email with same name.'

    $resultJson = & "$scriptsDir\complete-item.ps1" -FilePath $testFile2 -VaultRoot $testDir -Json
    $result = $resultJson | ConvertFrom-Json

    if ($result.collision -eq $true) {
        Write-Host '  PASS: Collision detected and resolved with timestamp suffix' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Collision not detected' -ForegroundColor Red
    }

    if (Test-Path $result.destination) {
        Write-Host '  PASS: Timestamped file exists in Done/' -ForegroundColor Green
    }
    else {
        Write-Host '  FAIL: Timestamped file missing from Done/' -ForegroundColor Red
    }

    Write-Host "`n=== All US4 complete-item tests done ===" -ForegroundColor Cyan
}
finally {
    if (Test-Path $testDir) { Remove-Item $testDir -Recurse -Force }
}
