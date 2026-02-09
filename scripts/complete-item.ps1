#!/usr/bin/env pwsh
# complete-item.ps1 — Move a processed file from In_Progress/ to Done/ (OP-007)

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$FilePath,

    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$inProgressDir = Join-Path $root 'In_Progress'
$doneDir = Join-Path $root 'Done'

# Validate source is under In_Progress/
$resolvedSource = (Resolve-Path $FilePath).Path
$resolvedInProgress = (Resolve-Path $inProgressDir).Path

if (-not $resolvedSource.StartsWith($resolvedInProgress)) {
    $errorResult = @{ error = "Source file must be under In_Progress/"; source = $FilePath }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw "Source file must be under In_Progress/: $FilePath"
}

if (-not (Test-Path $doneDir -PathType Container)) {
    New-Item -ItemType Directory -Path $doneDir -Force | Out-Null
}

try {
    $moveResult = Move-VaultItem -SourcePath $resolvedSource -DestinationDir $doneDir

    $result = @{
        source      = $resolvedSource
        destination = $moveResult.destination
        collision   = $moveResult.collision
    }

    if ($Json) {
        $result | ConvertTo-Json -Compress
    }
    else {
        Write-Output "Completed: $resolvedSource -> $($moveResult.destination)"
    }
}
catch {
    $errorResult = @{ error = $_.Exception.Message; source = $FilePath }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw
}
