#!/usr/bin/env pwsh
# scan-needs-action.ps1 — Enumerate all pending files in Needs_Action/ (OP-002)
# Returns JSON inventory: { "emails": ["file1.md", ...], "whatsapp": [...], ... }

[CmdletBinding()]
param(
    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$needsActionDir = Join-Path $root 'Needs_Action'

if (-not (Test-Path $needsActionDir -PathType Container)) {
    throw "Needs_Action directory not found at $needsActionDir. Run init-vault.ps1 first."
}

$inventory = @{}
$totalFiles = 0

# Enumerate each subdirectory (one level deep only)
$subDirs = Get-ChildItem -Path $needsActionDir -Directory

foreach ($subDir in $subDirs) {
    $files = Get-ChildItem -Path $subDir.FullName -File
    $filePaths = @()
    foreach ($file in $files) {
        $filePaths += $file.FullName
        $totalFiles++
    }
    $inventory[$subDir.Name] = $filePaths
}

$result = @{
    vault_root  = $root
    inventory   = $inventory
    total_files = $totalFiles
}

if ($Json) {
    $result | ConvertTo-Json -Depth 3 -Compress
}
else {
    Write-Output "Scanned Needs_Action/ at: $needsActionDir"
    Write-Output "Total files found: $totalFiles"
    foreach ($domain in $inventory.Keys) {
        Write-Output "  $domain : $($inventory[$domain].Count) files"
    }
}
