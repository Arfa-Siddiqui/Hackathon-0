#!/usr/bin/env pwsh
# classify-item.ps1 — Determine the domain for a work item file (OP-003)
# Two-tier: subdirectory-based primary, content-based fallback for general.

[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$FilePath,

    [Parameter(Mandatory)]
    [string]$SourceSubdirectory,

    [switch]$Json
)

$ErrorActionPreference = 'Stop'

# Domain mapping: subdirectory name -> domain
$domainMap = @{
    'emails'   = 'email'
    'whatsapp' = 'whatsapp'
    'finance'  = 'finance'
    'social'   = 'social'
    'general'  = 'general'
}

# Content-based keyword classification for general/ items
$keywordMap = @{
    'finance'  = @('invoice', 'payment', 'receipt', 'budget', 'expense',
                   'pkr', 'usd', 'amount', 'billing', 'transaction')
    'email'    = @('subject:', 'from:', 'to:', 'cc:', 'bcc:', 'dear',
                   'regards', 'sincerely', 'email', 'inbox')
    'whatsapp' = @('whatsapp', 'chat', 'message', 'wa:', 'group',
                   'forwarded', 'voice note')
    'social'   = @('post', 'tweet', 'linkedin', 'instagram', 'facebook',
                   'hashtag', 'engagement', 'followers', 'caption')
}

$subDirLower = $SourceSubdirectory.ToLower()

if ($domainMap.ContainsKey($subDirLower) -and $subDirLower -ne 'general') {
    # Direct subdirectory match (high confidence)
    $result = @{
        domain     = $domainMap[$subDirLower]
        confidence = 'high'
    }
}
else {
    # Content-based classification for general/ or unknown subdirectories
    $domain = 'general'
    $confidence = 'low'

    if (Test-Path $FilePath -PathType Leaf) {
        $fileSize = (Get-Item $FilePath).Length
        if ($fileSize -gt 0) {
            $content = (Get-Content $FilePath -Raw).ToLower()

            $bestScore = 0
            foreach ($candidate in $keywordMap.Keys) {
                $score = 0
                foreach ($keyword in $keywordMap[$candidate]) {
                    if ($content -match [regex]::Escape($keyword)) {
                        $score++
                    }
                }
                if ($score -gt $bestScore) {
                    $bestScore = $score
                    $domain = $candidate
                }
            }

            # Only classify if we found at least 2 keyword matches
            if ($bestScore -lt 2) {
                $domain = 'general'
            }
        }
    }

    $result = @{
        domain     = $domain
        confidence = $confidence
    }
}

if ($Json) {
    $result | ConvertTo-Json -Compress
}
else {
    Write-Output "Domain: $($result.domain) (confidence: $($result.confidence))"
}
