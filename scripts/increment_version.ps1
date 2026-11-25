# Set marketing version (X.Y.Z) and build number interactively.
# Run from repo root or scripts/:  pwsh ./scripts/increment_version.ps1

. "$PSScriptRoot/increment_version_common.ps1"

$current = Get-ProjectVersion
Write-Host "Current version: $($current.Marketing) (build $($current.Build))" -ForegroundColor Yellow
Write-Host ""
Write-Host "Enter new version (format: X.Y.Z, example: 1.2.3):" -ForegroundColor Cyan
$newVersionInput = Read-Host "New version"

if ($newVersionInput -notmatch '^(\d+)\.(\d+)\.(\d+)$') {
    Write-Host "Invalid version format: $newVersionInput" -ForegroundColor Red
    Write-Host "Please use format: X.Y.Z (example: 1.1.1)" -ForegroundColor Yellow
    exit 1
}

$major = [int]$matches[1]
$minor = [int]$matches[2]
$patch = [int]$matches[3]
Assert-VersionSegmentRange -Value $major -Name "major"
Assert-VersionSegmentRange -Value $minor -Name "minor"
Assert-VersionSegmentRange -Value $patch -Name "patch"

Write-Host ""
Write-Host "Enter new build number (current: $($current.Build)):" -ForegroundColor Cyan
$newBuildInput = Read-Host "New build"

if ($newBuildInput -notmatch '^\d+$') {
    Write-Host "Invalid build number: $newBuildInput" -ForegroundColor Red
    Write-Host "Please enter a non-negative integer." -ForegroundColor Yellow
    exit 1
}

$build = [int]$newBuildInput
if ($build -lt 0) {
    Write-Host "Invalid build number: $build" -ForegroundColor Red
    exit 1
}

$marketing = "$major.$minor.$patch"

Write-Host ""
Write-Host "New version: $(Format-VersionLabel -Marketing $marketing -Build $build)" -ForegroundColor Cyan
Set-ProjectVersion -Marketing $marketing -Build $build

Write-Host ""
Write-Host "Version updated successfully!" -ForegroundColor Green
