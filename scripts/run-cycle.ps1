#!/usr/bin/env pwsh
# run-cycle.ps1 — Full orchestration routing cycle
# Acquires lock, inits vault, scans, classifies, routes, updates dashboard, releases lock.

[CmdletBinding()]
param(
    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$lockAcquired = $false

try {
    # Step 1: Acquire lock
    $lockResult = & "$PSScriptRoot\lock.ps1" -Acquire -VaultRoot $root -Json | ConvertFrom-Json
    if (-not $lockResult.acquired) {
        throw "Cannot acquire vault lock: $($lockResult.reason)"
    }
    $lockAcquired = $true

    # Step 2: Initialize vault (idempotent)
    & "$PSScriptRoot\init-vault.ps1" -VaultRoot $root -Json | Out-Null

    # Step 3: Scan Needs_Action/
    $scanJson = & "$PSScriptRoot\scan-needs-action.ps1" -VaultRoot $root -Json
    $scanResult = $scanJson | ConvertFrom-Json

    $routedCount = 0
    $planCount = 0
    $errorCount = 0
    $routedFiles = @()

    # Step 4: For each file — classify and route
    foreach ($domain in $scanResult.inventory.PSObject.Properties) {
        $subDir = $domain.Name
        $files = $domain.Value

        foreach ($filePath in $files) {
            try {
                # Classify
                $classifyJson = & "$PSScriptRoot\classify-item.ps1" -FilePath $filePath -SourceSubdirectory $subDir -Json
                $classification = $classifyJson | ConvertFrom-Json

                # Route
                & "$PSScriptRoot\route-item.ps1" -SourcePath $filePath -Domain $classification.domain -VaultRoot $root -Json | Out-Null
                $routedCount++
                $routedFiles += @{ file = (Split-Path $filePath -Leaf); domain = $classification.domain }

                # If low confidence, also create a routing plan
                if ($classification.confidence -eq 'low') {
                    & "$PSScriptRoot\create-routing-plan.ps1" `
                        -FilePath $filePath `
                        -Reason "Low-confidence classification from general/ subdirectory. Content-based keyword matching returned domain '$($classification.domain)' but confidence is low." `
                        -SuggestedDomain $classification.domain `
                        -VaultRoot $root -Json | Out-Null
                    $planCount++
                }
            }
            catch {
                $errorCount++
                Write-Warning "Error routing $filePath : $($_.Exception.Message)"
            }
        }
    }

    # Step 5: Update dashboard
    & "$PSScriptRoot\update-dashboard.ps1" -VaultRoot $root -Json | Out-Null

    # Step 6: Build result
    $result = @{
        vault_root   = $root
        total_scanned = $scanResult.total_files
        routed       = $routedCount
        plans_created = $planCount
        errors       = $errorCount
        routed_files = $routedFiles
    }

    if ($Json) {
        $result | ConvertTo-Json -Depth 3 -Compress
    }
    else {
        Write-Output "=== Routing Cycle Complete ==="
        Write-Output "Vault: $root"
        Write-Output "Scanned: $($scanResult.total_files) | Routed: $routedCount | Plans: $planCount | Errors: $errorCount"
    }
}
finally {
    # Always release lock
    if ($lockAcquired) {
        & "$PSScriptRoot\lock.ps1" -Release -VaultRoot $root -Json | Out-Null
    }
}
