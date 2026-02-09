#!/usr/bin/env pwsh
# lock.ps1 — Acquire or release the vault orchestration lock (OP-010)
# Prevents concurrent routing cycles from corrupting state.

[CmdletBinding()]
param(
    [switch]$Acquire,
    [switch]$Release,
    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$lockFile = Join-Path $root '.vault-lock'
$staleMinutes = 10

function Test-ProcessAlive {
    param([int]$Pid)
    try {
        $proc = Get-Process -Id $Pid -ErrorAction SilentlyContinue
        return ($null -ne $proc)
    }
    catch {
        return $false
    }
}

function Remove-StaleLock {
    <#
    .SYNOPSIS
        Check if an existing lock is stale (dead PID or >10 min old)
        and remove it if so.
    .OUTPUTS
        $true if stale lock was cleaned, $false if lock is active.
    #>
    if (-not (Test-Path $lockFile)) {
        return $true
    }

    $content = Get-Content $lockFile -Raw | ConvertFrom-Json
    $lockAge = (Get-Date) - [datetime]$content.started_at

    if ($lockAge.TotalMinutes -gt $staleMinutes) {
        if (-not (Test-ProcessAlive -Pid $content.pid)) {
            Remove-Item $lockFile -Force
            Write-Warning "Stale lock cleaned (PID $($content.pid) dead, age $([math]::Round($lockAge.TotalMinutes, 1)) min)"
            return $true
        }
    }

    return $false
}

if ($Acquire) {
    if (Test-Path $lockFile) {
        $cleaned = Remove-StaleLock
        if (-not $cleaned) {
            $result = @{ acquired = $false; lockFile = $lockFile; reason = 'Lock held by active process' }
            if ($Json) { $result | ConvertTo-Json -Compress } else { Write-Warning "Lock already held. Cannot acquire." }
            exit 1
        }
    }

    $lockData = @{
        pid        = $PID
        started_at = (Get-IsoDate)
    }
    $lockData | ConvertTo-Json | Set-Content -Path $lockFile -Encoding UTF8

    $result = @{ acquired = $true; lockFile = $lockFile }
    if ($Json) { $result | ConvertTo-Json -Compress } else { Write-Output "Lock acquired: $lockFile (PID $PID)" }
}
elseif ($Release) {
    if (Test-Path $lockFile) {
        Remove-Item $lockFile -Force
        $result = @{ released = $true; lockFile = $lockFile }
        if ($Json) { $result | ConvertTo-Json -Compress } else { Write-Output "Lock released: $lockFile" }
    }
    else {
        $result = @{ released = $false; lockFile = $lockFile; reason = 'No lock file found' }
        if ($Json) { $result | ConvertTo-Json -Compress } else { Write-Warning "No lock to release." }
    }
}
else {
    Write-Error "Usage: lock.ps1 -Acquire | -Release [-VaultRoot <path>] [-Json]"
    exit 1
}
