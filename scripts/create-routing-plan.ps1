#!/usr/bin/env pwsh
# create-routing-plan.ps1 — Document an ambiguous classification (OP-005)
# Creates a routing plan in Plans/ when domain is uncertain.

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$FilePath,

    [Parameter(Mandatory)]
    [string]$Reason,

    [string]$SuggestedDomain = 'general',

    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$plansDir = Join-Path $root 'Plans'

if (-not (Test-Path $plansDir -PathType Container)) {
    New-Item -ItemType Directory -Path $plansDir -Force | Out-Null
}

$fileName = Split-Path $FilePath -Leaf
$slug = [System.IO.Path]::GetFileNameWithoutExtension($fileName) -replace '[^a-zA-Z0-9]', '_'
$timestamp = Get-Timestamp
$planName = "main_routing_${slug}_${timestamp}.md"
$planPath = Join-Path $plansDir $planName

$planContent = @"
# Routing Plan

**Created**: $(Get-IsoDate)
**Status**: Pending Review

## Original File

- **Filename**: $fileName
- **Location**: $FilePath

## Classification Issue

$Reason

## Suggested Domain

**$SuggestedDomain** — requires human confirmation.

## Action Needed

Please review the file and either:
1. Confirm the suggested domain and route manually
2. Specify the correct domain
3. Mark as resolved if already handled
"@

Set-Content -Path $planPath -Value $planContent -Encoding UTF8

$result = @{
    plan_path        = $planPath
    original_file    = $FilePath
    suggested_domain = $SuggestedDomain
    reason           = $Reason
}

if ($Json) {
    $result | ConvertTo-Json -Compress
}
else {
    Write-Output "Routing plan created: $planPath"
}
