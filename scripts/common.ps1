#!/usr/bin/env pwsh
# common.ps1 — Shared helper functions for AI Employee Vault scripts
# Sourced by all other scripts via: . "$PSScriptRoot\common.ps1"

$ErrorActionPreference = 'Stop'

function Find-VaultRoot {
    <#
    .SYNOPSIS
        Detect the AI Employee Vault root directory.
    .DESCRIPTION
        Searches upward from the given start directory for a folder
        containing the .claude/ marker directory.
    .PARAMETER StartDir
        Directory to start searching from. Defaults to $PSScriptRoot.
    #>
    param(
        [string]$StartDir = $PSScriptRoot
    )

    $current = Resolve-Path $StartDir
    while ($true) {
        $marker = Join-Path $current '.claude'
        if (Test-Path $marker -PathType Container) {
            return $current.ToString()
        }
        $parent = Split-Path $current -Parent
        if (-not $parent -or $parent -eq $current) {
            throw "Vault root not found. No .claude/ directory in any parent of $StartDir"
        }
        $current = $parent
    }
}

function Get-VaultRoot {
    <#
    .SYNOPSIS
        Return vault root from -VaultRoot param or auto-detect.
    #>
    param(
        [string]$VaultRoot
    )

    if ($VaultRoot -and (Test-Path $VaultRoot)) {
        return (Resolve-Path $VaultRoot).ToString()
    }
    return Find-VaultRoot
}

function Get-Timestamp {
    <#
    .SYNOPSIS
        Return current timestamp in ISO 8601 compact format for filenames.
    .EXAMPLE
        Get-Timestamp  # Returns "20260209T143022"
    #>
    return (Get-Date -Format 'yyyyMMddTHHmmss')
}

function Get-IsoDate {
    <#
    .SYNOPSIS
        Return current date-time in full ISO 8601 format for Dashboard/logs.
    .EXAMPLE
        Get-IsoDate  # Returns "2026-02-09T14:30:22Z"
    #>
    return (Get-Date -Format 'yyyy-MM-ddTHH:mm:ssZ')
}

function Move-VaultItem {
    <#
    .SYNOPSIS
        Move a file to a destination directory with collision-safe naming.
    .DESCRIPTION
        Moves a file. If the destination already contains a file with the
        same name, appends _YYYYMMDDTHHmmss before the file extension.
        Verifies the move succeeded (destination exists, source removed).
    .PARAMETER SourcePath
        Full path to the source file.
    .PARAMETER DestinationDir
        Directory to move the file into.
    .OUTPUTS
        Hashtable with: destination (string), collision (bool)
    #>
    param(
        [Parameter(Mandatory)]
        [string]$SourcePath,

        [Parameter(Mandatory)]
        [string]$DestinationDir
    )

    if (-not (Test-Path $SourcePath -PathType Leaf)) {
        throw "Source file does not exist: $SourcePath"
    }

    if (-not (Test-Path $DestinationDir -PathType Container)) {
        New-Item -ItemType Directory -Path $DestinationDir -Force | Out-Null
    }

    $fileName = Split-Path $SourcePath -Leaf
    $destPath = Join-Path $DestinationDir $fileName
    $collision = $false

    if (Test-Path $destPath) {
        $collision = $true
        $baseName = [System.IO.Path]::GetFileNameWithoutExtension($fileName)
        $extension = [System.IO.Path]::GetExtension($fileName)
        $timestamp = Get-Timestamp
        $newName = "${baseName}_${timestamp}${extension}"
        $destPath = Join-Path $DestinationDir $newName
    }

    Move-Item -Path $SourcePath -Destination $destPath -Force

    # Verify move
    if (-not (Test-Path $destPath -PathType Leaf)) {
        throw "Move verification failed: destination does not exist at $destPath"
    }
    if (Test-Path $SourcePath -PathType Leaf) {
        throw "Move verification failed: source still exists at $SourcePath"
    }

    return @{
        destination = $destPath
        collision   = $collision
    }
}
