# Shared helpers for ByeByeDpi (Apple) versioning.
# Source of truth: MARKETING_VERSION + CURRENT_PROJECT_VERSION in project.pbxproj.
# This script bumps CURRENT_PROJECT_VERSION only (marketing stays as-is).
#
# CLI:  pwsh ./scripts/increment_version_common.ps1 [-Quiet]
# Lib:  . ./increment_version_common.ps1
# Marketing: pwsh ./scripts/increment_version.ps1

[CmdletBinding()]
param(
    [switch]$Quiet
)

$ErrorActionPreference = "Stop"

$script:RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$script:PbxprojPath = Join-Path $script:RepoRoot "ByeByeDpi.xcodeproj/project.pbxproj"
$script:InfoPlistPath = Join-Path $script:RepoRoot "ByeByeDpi/Info.plist"
$script:Utf8NoBom = New-Object System.Text.UTF8Encoding $false

function Assert-RepoPaths {
    foreach ($path in @($script:PbxprojPath, $script:InfoPlistPath)) {
        if (!(Test-Path $path)) {
            Write-Host "File not found: $path" -ForegroundColor Red
            exit 1
        }
    }
}

function Read-TextFile([string]$Path) {
    return [System.IO.File]::ReadAllText($Path)
}

function Write-TextFile([string]$Path, [string]$Content) {
    if (-not $Content.EndsWith("`n")) { $Content += "`n" }
    [System.IO.File]::WriteAllText($Path, $Content, $script:Utf8NoBom)
}

function Assert-VersionSegmentRange {
    param(
        [Parameter(Mandatory = $true)][int]$Value,
        [Parameter(Mandatory = $true)][string]$Name
    )
    if ($Value -lt 0 -or $Value -gt 99) {
        Write-Host "Invalid version segment '$Name'=$Value. Each segment must be between 0 and 99." -ForegroundColor Red
        exit 1
    }
}

function Get-ProjectVersion {
    Assert-RepoPaths

    $pbx = Read-TextFile $script:PbxprojPath
    if ($pbx -notmatch 'MARKETING_VERSION = ([0-9]+\.[0-9]+\.[0-9]+);') {
        Write-Host "MARKETING_VERSION not found in project.pbxproj" -ForegroundColor Red
        exit 1
    }
    $marketing = $Matches[1]

    if ($pbx -notmatch 'CURRENT_PROJECT_VERSION = (\d+);') {
        Write-Host "CURRENT_PROJECT_VERSION not found in project.pbxproj" -ForegroundColor Red
        exit 1
    }

    return @{
        Marketing = $marketing
        Build     = [int]$Matches[1]
    }
}

function Set-PlistVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Marketing,
        [Parameter(Mandatory = $true)][int]$Build
    )

    $content = Read-TextFile $Path
    $content = $content -replace '(<key>CFBundleShortVersionString</key>\s*<string>)[^<]+(</string>)', "`${1}$Marketing`${2}"
    $content = $content -replace '(<key>CFBundleVersion</key>\s*<string>)[^<]+(</string>)', "`${1}$Build`${2}"
    Write-TextFile $Path $content
}

function Set-ProjectVersion {
    param(
        [Parameter(Mandatory = $true)][string]$Marketing,
        [Parameter(Mandatory = $true)][int]$Build
    )

    Assert-RepoPaths

    $pbx = Read-TextFile $script:PbxprojPath
    $pbx = $pbx -replace 'MARKETING_VERSION = [^;]+;', "MARKETING_VERSION = $Marketing;"
    $pbx = $pbx -replace 'CURRENT_PROJECT_VERSION = \d+;', "CURRENT_PROJECT_VERSION = $Build;"
    Write-TextFile $script:PbxprojPath $pbx

    Set-PlistVersion -Path $script:InfoPlistPath -Marketing $Marketing -Build $Build

    Write-Host "  ByeByeDpi.xcodeproj/project.pbxproj  MARKETING_VERSION=$Marketing, CURRENT_PROJECT_VERSION=$Build" -ForegroundColor Green
    Write-Host "  ByeByeDpi/Info.plist" -ForegroundColor Green
}

function Format-VersionLabel {
    param(
        [Parameter(Mandatory = $true)][string]$Marketing,
        [Parameter(Mandatory = $true)][int]$Build
    )
    return "$Marketing ($Build)"
}

function Invoke-AutoIncrementProjectVersion {
    param([switch]$Quiet)

    $current = Get-ProjectVersion
    $build = $current.Build + 1
    if (-not $Quiet) {
        Write-Host "Current: $(Format-VersionLabel -Marketing $current.Marketing -Build $current.Build)" -ForegroundColor Yellow
        Write-Host "New: $(Format-VersionLabel -Marketing $current.Marketing -Build $build)" -ForegroundColor Cyan
    }
    Set-ProjectVersion -Marketing $current.Marketing -Build $build
    if (-not $Quiet) {
        Write-Host 'Build number updated.' -ForegroundColor Green
    }
}

# Direct run (not dot-sourced): bump build only.
if ($MyInvocation.InvocationName -ne '.') {
    Invoke-AutoIncrementProjectVersion -Quiet:$Quiet
}
