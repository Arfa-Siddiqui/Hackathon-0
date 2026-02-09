#!/usr/bin/env pwsh
# route-to-approval.ps1 — Write a draft to Pending_Approval/ (OP-008)
# Domain agents use this to submit outbound drafts for human review.

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$Content,

    [Parameter(Mandatory)]
    [ValidateSet('EMAIL_', 'WA_', 'SOCIAL_', 'SUB_CANCEL_', 'INV_')]
    [string]$Prefix,

    [Parameter(Mandatory)]
    [string]$Slug,

    [string]$VaultRoot,
    [switch]$Json
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\common.ps1"

$root = Get-VaultRoot -VaultRoot $VaultRoot
$approvalDir = Join-Path $root 'Pending_Approval'

if (-not (Test-Path $approvalDir -PathType Container)) {
    New-Item -ItemType Directory -Path $approvalDir -Force | Out-Null
}

$cleanSlug = $Slug -replace '[^a-zA-Z0-9_-]', '_'
$date = Get-Date -Format 'yyyyMMdd'
$fileName = "${Prefix}${cleanSlug}_${date}.md"
$filePath = Join-Path $approvalDir $fileName

# Handle collision
if (Test-Path $filePath) {
    $timestamp = Get-Timestamp
    $fileName = "${Prefix}${cleanSlug}_${timestamp}.md"
    $filePath = Join-Path $approvalDir $fileName
}

Set-Content -Path $filePath -Value $Content -Encoding UTF8

$result = @{
    file_path = $filePath
    prefix    = $Prefix
    slug      = $cleanSlug
}

if ($Json) {
    $result | ConvertTo-Json -Compress
}
else {
    Write-Output "Draft saved for approval: $filePath"
}
