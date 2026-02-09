#!/usr/bin/env pwsh
# process-approval.ps1 — Approve or reject a pending item (OP-009)
# Moves from Pending_Approval/ to Done/ with optional REJECTED_ prefix.

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$FilePath,

    [Parameter(Mandatory)]
    [ValidateSet('approve', 'reject')]
    [string]$Action,

    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$pendingDir = Join-Path $root 'Pending_Approval'
$doneDir = Join-Path $root 'Done'

# Validate source is under Pending_Approval/
$resolvedSource = (Resolve-Path $FilePath).Path
$resolvedPending = (Resolve-Path $pendingDir).Path

if (-not $resolvedSource.StartsWith($resolvedPending)) {
    $errorResult = @{ error = "File must be under Pending_Approval/"; source = $FilePath }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw "File must be under Pending_Approval/: $FilePath"
}

if (-not (Test-Path $doneDir -PathType Container)) {
    New-Item -ItemType Directory -Path $doneDir -Force | Out-Null
}

if ($Action -eq 'reject') {
    # Rename with REJECTED_ prefix before moving
    $fileName = Split-Path $resolvedSource -Leaf
    $rejectedName = "REJECTED_$fileName"
    $tempPath = Join-Path (Split-Path $resolvedSource -Parent) $rejectedName
    Rename-Item -Path $resolvedSource -NewName $rejectedName
    $resolvedSource = $tempPath
}

try {
    $moveResult = Move-VaultItem -SourcePath $resolvedSource -DestinationDir $doneDir

    $result = @{
        action      = $Action + 'd'
        source      = $FilePath
        destination = $moveResult.destination
    }

    if ($Json) {
        $result | ConvertTo-Json -Compress
    }
    else {
        Write-Output "$($Action)d: $FilePath -> $($moveResult.destination)"
    }
}
catch {
    $errorResult = @{ error = $_.Exception.Message; source = $FilePath; action = $Action }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw
}
