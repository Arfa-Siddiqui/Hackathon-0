#!/usr/bin/env pwsh
# route-item.ps1 — Move a work item to In_Progress/<domain>-agent/ (OP-004)
# Uses Move-VaultItem for collision-safe moves.

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$SourcePath,

    [Parameter(Mandatory)]
    [string]$Domain,

    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot

# Map domain to agent folder
$agentFolderMap = @{
    'email'    = 'email-agent'
    'whatsapp' = 'whatsapp-agent'
    'finance'  = 'finance-agent'
    'social'   = 'social-agent'
    'general'  = 'general-agent'
}

if (-not $agentFolderMap.ContainsKey($Domain)) {
    $errorResult = @{ error = "Unknown domain: $Domain"; source = $SourcePath }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw "Unknown domain: $Domain"
}

$destDir = Join-Path (Join-Path $root 'In_Progress') $agentFolderMap[$Domain]

if (-not (Test-Path $destDir -PathType Container)) {
    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
}

try {
    $moveResult = Move-VaultItem -SourcePath $SourcePath -DestinationDir $destDir

    $result = @{
        source      = $SourcePath
        destination = $moveResult.destination
        domain      = $Domain
        collision   = $moveResult.collision
    }

    if ($Json) {
        $result | ConvertTo-Json -Compress
    }
    else {
        Write-Output "Routed: $SourcePath -> $($moveResult.destination)"
        if ($moveResult.collision) { Write-Warning "Filename collision resolved with timestamp suffix" }
    }
}
catch {
    $errorResult = @{ error = $_.Exception.Message; source = $SourcePath }
    if ($Json) { $errorResult | ConvertTo-Json -Compress; exit 1 }
    throw
}
