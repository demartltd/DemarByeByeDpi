#requires -Version 5.1
<#
  TestFlight (iOS): archive → export → upload → ASC configure.
  Secrets: scripts/.env, scripts/AuthKey_*.p8

  pwsh ./scripts/upload-testflight.ps1
  pwsh ./scripts/upload-testflight.ps1 -AscConfigureOnly
#>
[CmdletBinding()]
param(
    [switch]$AscConfigureOnly
)

$ErrorActionPreference = 'Stop'

$Scheme = 'ByeByeDpi'
$Config = 'Release'
$BundleId = 'com.demar.byebyedpi'
$Sku = 'demar-byebyedpi'
$AppName = 'ByeByeDpi'
$AscApi = 'https://api.appstoreconnect.apple.com'
$repoRoot = Split-Path -Parent $PSScriptRoot
$projectPath = Join-Path $repoRoot 'ByeByeDpi.xcodeproj'
$IosExportPlist = Join-Path $PSScriptRoot 'ios-export-options.plist'
$DotEnvPath = Join-Path $PSScriptRoot '.env'

. (Join-Path $PSScriptRoot 'increment_version_common.ps1')

function Import-ScriptsDotEnv {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        throw "Не найден scripts/.env (ASC_ISSUER_ID, ASC_KEY_ID, TEAM_ID)."
    }
    foreach ($rawLine in Get-Content -LiteralPath $Path) {
        $line = $rawLine.Trim()
        if ($line -eq '' -or $line.StartsWith('#')) { continue }
        $eq = $line.IndexOf('=')
        if ($eq -lt 1) { continue }
        $name = $line.Substring(0, $eq).Trim()
        $value = $line.Substring($eq + 1).Trim().Trim('"').Trim("'")
        if ([string]::IsNullOrWhiteSpace($name)) { continue }
        if ([string]::IsNullOrWhiteSpace((Get-Item -Path "Env:$name" -ErrorAction SilentlyContinue).Value)) {
            Set-Item -Path "Env:$name" -Value $value
        }
    }
}

function Invoke-External {
    param(
        [Parameter(Mandatory)][string]$Exe,
        [Parameter(Mandatory)][string[]]$CommandArgs,
        [switch]$StreamOutput
    )
    if ($StreamOutput) {
        Write-Host "    $Exe $($CommandArgs -join ' ')"
        $errorLines = [System.Collections.Generic.List[string]]::new()
        & $Exe @CommandArgs 2>&1 | ForEach-Object {
            $line = "$_"
            Write-Host $line
            if ($line -match '(^|\s)error:|fatal error:|ARCHIVE FAILED|EXPORT FAILED|\(\d+ failures\)') {
                $errorLines.Add($line)
            }
        }
        if ($LASTEXITCODE -ne 0) {
            if ($errorLines.Count -gt 0) {
                Write-Host "`n==> $Exe errors:" -ForegroundColor Red
                $errorLines | Select-Object -Last 30 | ForEach-Object { Write-Host $_ -ForegroundColor Red }
            }
            throw "$Exe exited with code $LASTEXITCODE"
        }
        return
    }
    & $Exe @CommandArgs
    if ($LASTEXITCODE -ne 0) { throw "$Exe exited with code $LASTEXITCODE" }
}

function Get-AscApiCredentials {
    $keyId = (Get-Item -Path 'Env:ASC_KEY_ID' -ErrorAction SilentlyContinue).Value?.Trim()
    if ($keyId) {
        $keyPath = Join-Path $PSScriptRoot "AuthKey_$keyId.p8"
        if (-not (Test-Path -LiteralPath $keyPath)) { throw "ASC_KEY_ID=$keyId, но нет $keyPath" }
    } else {
        $keys = @(Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'AuthKey_*.p8' -File -ErrorAction SilentlyContinue)
        if ($keys.Count -ne 1) { throw 'Укажите ASC_KEY_ID в .env или оставьте один AuthKey_*.p8.' }
        $keyId = $keys[0].BaseName -replace '^AuthKey_', ''
        $keyPath = $keys[0].FullName
    }
    $issuerId = (Get-Item -Path 'Env:ASC_ISSUER_ID' -ErrorAction SilentlyContinue).Value?.Trim()
    if (-not $issuerId) { throw 'Не задан ASC_ISSUER_ID в scripts/.env' }
    $teamId = (Get-Item -Path 'Env:TEAM_ID' -ErrorAction SilentlyContinue).Value?.Trim()
    return @{ KeyId = $keyId; IssuerId = $issuerId; KeyPath = $keyPath; TeamId = $teamId }
}

function Install-AscApiPrivateKey {
    param([Parameter(Mandatory)][string]$KeyId, [Parameter(Mandatory)][string]$SourcePath)
    $destDir = Join-Path $HOME '.appstoreconnect/private_keys'
    New-Item -ItemType Directory -Path $destDir -Force | Out-Null
    $destPath = Join-Path $destDir "AuthKey_$KeyId.p8"
    Copy-Item -LiteralPath $SourcePath -Destination $destPath -Force
    Write-Host "==> API key (altool): $destPath" -ForegroundColor Cyan
}

function Test-HasAppleDistributionIdentity {
    $ids = & security find-identity -v -p codesigning 2>&1 | Out-String
    return [bool]($ids -match 'Apple Distribution|iOS Distribution')
}

function Assert-ExportSigningReady {
    if (Test-HasAppleDistributionIdentity) {
        Write-Host '==> Signing: Apple Distribution + Xcode Accounts (profiles)' -ForegroundColor Green
        return
    }
    throw @'
Нет Apple Distribution в Keychain.

Xcode → Settings → Accounts → Apple ID → Manage Certificates → + → Apple Distribution
(Apple ID в Accounts нужен и для обновления App Store profiles.)
Затем: pwsh ./scripts/upload-testflight.ps1
'@
}

# --- ASC REST (JWT via PyJWT) ---

function New-AscJwt {
    param([Parameter(Mandatory)][hashtable]$Asc)
    $py = @"
import jwt, time
key = open(r'''$($Asc.KeyPath)''').read()
print(jwt.encode(
    {'iss': r'''$($Asc.IssuerId)''', 'iat': int(time.time()), 'exp': int(time.time()) + 1140, 'aud': 'appstoreconnect-v1'},
    key, algorithm='ES256', headers={'kid': r'''$($Asc.KeyId)''', 'typ': 'JWT'}))
"@
    $token = & python3 -c $py
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($token)) { throw 'ASC JWT failed (need PyJWT: pip3 install PyJWT cryptography)' }
    return $token.Trim()
}

function Invoke-AscApi {
    param(
        [Parameter(Mandatory)][string]$Method,
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Token,
        [object]$Body
    )
    $uri = if ($Path.StartsWith('http')) { $Path } else { "$AscApi$Path" }
    $headers = @{ Authorization = "Bearer $Token"; Accept = 'application/json' }
    $params = @{ Method = $Method; Uri = $uri; Headers = $headers }
    if ($null -ne $Body) {
        $params.ContentType = 'application/json'
        $params.Body = ($Body | ConvertTo-Json -Depth 8 -Compress)
    }
    try {
        return Invoke-RestMethod @params
    } catch {
        $resp = $_.Exception.Response
        $detail = $_.ErrorDetails.Message
        if (-not $detail -and $resp) {
            $reader = New-Object System.IO.StreamReader($resp.GetResponseStream())
            $detail = $reader.ReadToEnd()
        }
        throw "ASC $Method $Path failed: $detail"
    }
}

function Get-AscAppId {
    param([Parameter(Mandatory)][string]$Token, [Parameter(Mandatory)][string]$BundleId)
    $path = '/v1/apps?filter[bundleId]={0}&limit=1' -f $BundleId
    $r = Invoke-AscApi -Method GET -Path $path -Token $Token
    $id = $r.data[0].id
    if (-not $id) { throw "ASC app not found for bundleId=$BundleId" }
    return $id
}

function Set-AscAppName {
    param(
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$AppId,
        [Parameter(Mandatory)][string]$Name
    )
    $path = '/v1/apps/{0}?fields[apps]=name' -f $AppId
    $cur = Invoke-AscApi -Method GET -Path $path -Token $Token
    $old = [string]$cur.data.attributes.name
    if ($old -eq $Name) {
        Write-Host "==> ASC app name OK: $Name" -ForegroundColor Green
        return
    }
    Write-Host "==> ASC rename: '$old' → '$Name'" -ForegroundColor Cyan
    try {
        Invoke-AscApi -Method PATCH -Path ('/v1/apps/{0}' -f $AppId) -Token $Token -Body @{
            data = @{ type = 'apps'; id = $AppId; attributes = @{ name = $Name } }
        } | Out-Null
    } catch {
        Write-Host "    warn: ASC name not patchable (UI: App Information). Bundle display name remains '$Name'." -ForegroundColor Yellow
    }
}

function Get-AscBetaGroups {
    param([Parameter(Mandatory)][string]$Token, [Parameter(Mandatory)][string]$AppId)
    $path = '/v1/apps/{0}/betaGroups?limit=200&fields[betaGroups]=name,isInternalGroup,publicLinkEnabled,iosBuildsAvailableForAppleSiliconMac' -f $AppId
    $r = Invoke-AscApi -Method GET -Path $path -Token $Token
    return @($r.data)
}

function Disable-AscIosOnMacForExternalGroups {
    param([Parameter(Mandatory)][string]$Token, [Parameter(Mandatory)][object[]]$Groups)
    foreach ($g in $Groups) {
        if ($g.attributes.isInternalGroup) { continue }
        $a = $g.attributes
        if ($a.iosBuildsAvailableForAppleSiliconMac -eq $false) {
            Write-Host "    group '$($a.name)': iOS-on-Mac already off" -ForegroundColor DarkGray
            continue
        }
        Write-Host "    group '$($a.name)': iosBuildsAvailableForAppleSiliconMac=false" -ForegroundColor Cyan
        try {
            Invoke-AscApi -Method PATCH -Path ('/v1/betaGroups/{0}' -f $g.id) -Token $Token -Body @{
                data = @{
                    type = 'betaGroups'
                    id = $g.id
                    attributes = @{ iosBuildsAvailableForAppleSiliconMac = $false }
                }
            } | Out-Null
        } catch {
            Write-Host "    warn: cannot PATCH group (API role?). ASC → TestFlight → '$($a.name)' → Settings → disable iOS on Apple silicon Macs." -ForegroundColor Yellow
        }
    }
}

function Find-AscIosBuild {
    param(
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][string]$AppId,
        [string]$BuildNumber,
        [string]$MarketingVersion,
        [int]$WaitSeconds = 600
    )
    $deadline = [DateTime]::UtcNow.AddSeconds($WaitSeconds)
    do {
        $path = '/v1/builds?filter[app]={0}&sort=-uploadedDate&limit=50&include=preReleaseVersion' -f $AppId
        if ($BuildNumber) { $path += ('&filter[version]={0}' -f $BuildNumber) }
        $r = Invoke-AscApi -Method GET -Path $path -Token $Token
        $inc = @{}
        foreach ($i in @($r.included)) { if ($i.id) { $inc[$i.id] = $i } }
        foreach ($b in @($r.data)) {
            $rel = $b.relationships.preReleaseVersion.data.id
            $plat = if ($rel -and $inc.ContainsKey($rel)) { [string]$inc[$rel].attributes.platform } else { $null }
            if ($plat -ne 'IOS') { continue }
            if ($MarketingVersion) {
                $ver = if ($rel -and $inc.ContainsKey($rel)) { [string]$inc[$rel].attributes.version } else { '' }
                if ($ver -and $ver -ne $MarketingVersion) { continue }
            }
            $state = [string]$b.attributes.processingState
            if ($state -eq 'VALID') { return $b.id }
            if ($state -in @('PROCESSING', 'VALIDATING')) {
                Write-Host "    waiting iOS build $($b.attributes.version) ($state)..." -ForegroundColor DarkGray
            }
        }
        if ([DateTime]::UtcNow -ge $deadline) { break }
        Start-Sleep -Seconds 20
    } while ($true)
    return $null
}

function Add-AscBuildsToExternalGroups {
    param(
        [Parameter(Mandatory)][string]$Token,
        [Parameter(Mandatory)][object[]]$Groups,
        [string]$BuildId
    )
    if (-not $BuildId) {
        Write-Host '    warn: no VALID iOS build to link yet' -ForegroundColor Yellow
        return
    }
    $links = @(@{ type = 'builds'; id = $BuildId })
    foreach ($g in $Groups) {
        if ($g.attributes.isInternalGroup) { continue }
        Write-Host "    link build → '$($g.attributes.name)': $BuildId" -ForegroundColor Cyan
        try {
            Invoke-AscApi -Method POST -Path ('/v1/betaGroups/{0}/relationships/builds' -f $g.id) -Token $Token -Body @{ data = $links } | Out-Null
        } catch {
            Write-Host "    warn: cannot link builds (need API key App Manager/Admin). ASC → TestFlight → '$($g.attributes.name)'." -ForegroundColor Yellow
        }
    }
}

function Invoke-AscTestFlightConfigure {
    param(
        [Parameter(Mandatory)][hashtable]$Asc,
        [string]$BuildNumber,
        [string]$MarketingVersion,
        [int]$WaitSeconds = 600
    )
    Write-Host "`n=== ASC: TestFlight configure ===" -ForegroundColor Green
    $token = New-AscJwt -Asc $Asc
    $appId = Get-AscAppId -Token $token -BundleId $BundleId
    Write-Host "==> ASC app id: $appId" -ForegroundColor Cyan
    Set-AscAppName -Token $token -AppId $appId -Name $AppName
    $groups = Get-AscBetaGroups -Token $token -AppId $appId
    Write-Host "==> beta groups: $($groups.Count)" -ForegroundColor Cyan
    Disable-AscIosOnMacForExternalGroups -Token $token -Groups $groups
    $iosBuild = Find-AscIosBuild -Token $token -AppId $appId -BuildNumber $BuildNumber `
        -MarketingVersion $MarketingVersion -WaitSeconds $WaitSeconds
    Write-Host "==> iOS build: $iosBuild" -ForegroundColor Cyan
    Add-AscBuildsToExternalGroups -Token $token -Groups $groups -BuildId $iosBuild
    Write-Host '==> ASC configure done' -ForegroundColor Green
}

# --- Archive / upload ---

function Get-AppStoreAppPath {
    param([Parameter(Mandatory)][string]$ArchivePath)
    $apps = Join-Path $ArchivePath 'Products/Applications'
    $app = Get-ChildItem -LiteralPath $apps -Filter '*.app' -Directory -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $app) { throw "Archive has no .app under $apps" }
    return $app.FullName
}

function Assert-ArchivePlatform {
    param([Parameter(Mandatory)][string]$ArchivePath)
    $app = Get-AppStoreAppPath -ArchivePath $ArchivePath
    if (Test-Path -LiteralPath (Join-Path $app 'Contents/MacOS')) {
        throw "Archive looks like macosx (expected iphoneos): $app"
    }
    $plist = Join-Path $app 'Info.plist'
    foreach ($key in @('CFBundleDisplayName', 'CFBundleName')) {
        $val = (& /usr/libexec/PlistBuddy -c "Print :$key" $plist 2>$null)
        if ("$val".Trim() -ne $AppName) {
            throw "Archive $key='$val' (want '$AppName'): $plist"
        }
    }
    Write-Host "==> Archive platform OK: iphoneos · name=$AppName" -ForegroundColor Green
}

function Clear-BuildDir {
    param([Parameter(Mandatory)][string]$Path)
    Write-Host "==> Очистка: $Path"
    if (Test-Path -LiteralPath $Path) { Remove-Item -LiteralPath $Path -Recurse -Force }
    New-Item -ItemType Directory -Path $Path -Force | Out-Null
}

function Export-AppStoreArchive {
    param(
        [Parameter(Mandatory)][string]$ArchivePath,
        [Parameter(Mandatory)][string]$ExportPath,
        [Parameter(Mandatory)][string]$PackagePath
    )
    if (Test-Path -LiteralPath $ExportPath) { Remove-Item -LiteralPath $ExportPath -Recurse -Force }
    New-Item -ItemType Directory -Path $ExportPath -Force | Out-Null
    Write-Host '==> xcodebuild -exportArchive (iOS)...' -ForegroundColor Cyan
    Invoke-External -Exe 'xcodebuild' -CommandArgs @(
        '-exportArchive', '-archivePath', $ArchivePath, '-exportPath', $ExportPath,
        '-exportOptionsPlist', $IosExportPlist, '-allowProvisioningUpdates'
    ) -StreamOutput
    $package = Get-ChildItem -LiteralPath $ExportPath -Filter '*.ipa' -File | Select-Object -First 1
    if (-not $package) { throw 'Export не создал .ipa' }
    if ($package.FullName -ne $PackagePath) {
        if (Test-Path -LiteralPath $PackagePath) { Remove-Item -LiteralPath $PackagePath -Force }
        Move-Item -LiteralPath $package.FullName -Destination $PackagePath -Force
    }
    return $PackagePath
}

function Invoke-AltoolUploadApp {
    param(
        [Parameter(Mandatory)][string]$FilePath,
        [Parameter(Mandatory)][hashtable]$Asc
    )
    Write-Host '==> altool --upload-app (ios)...' -ForegroundColor Cyan
    Write-Host "    xcrun altool --upload-app --type ios --file $FilePath --apiKey $($Asc.KeyId) --apiIssuer $($Asc.IssuerId)"

    $deliveryId = $null
    & xcrun altool --upload-app --type ios --file $FilePath --apiKey $Asc.KeyId --apiIssuer $Asc.IssuerId 2>&1 |
        ForEach-Object {
            Write-Host $_
            if ($_ -match 'Delivery UUID:\s*(\S+)') { $deliveryId = $Matches[1] }
        }
    if ($LASTEXITCODE -ne 0) { throw "xcrun altool --upload-app exited with code $LASTEXITCODE" }
    if (-not $deliveryId) { throw 'altool upload succeeded but Delivery UUID not found in output.' }
}

function Invoke-IosReleaseUpload {
    param([Parameter(Mandatory)][hashtable]$Asc)
    $out = Join-Path $repoRoot 'build/ios-release'
    $archivePath = Join-Path $out 'ByeByeDpi.xcarchive'
    $ipaPath = Join-Path $out 'ByeByeDpi.ipa'
    $derivedData = Join-Path $out 'DerivedData'

    Write-Host "`n=== iOS ===" -ForegroundColor Green
    Clear-BuildDir -Path $out
    Write-Host '==> xcodebuild archive (generic/platform=iOS)...' -ForegroundColor Cyan
    Invoke-External -Exe 'xcodebuild' -CommandArgs @(
        '-project', $projectPath, '-scheme', $Scheme, '-configuration', $Config,
        '-destination', 'generic/platform=iOS', '-derivedDataPath', $derivedData,
        '-archivePath', $archivePath, '-allowProvisioningUpdates', 'archive'
    ) -StreamOutput
    Assert-ArchivePlatform -ArchivePath $archivePath
    $ipa = Export-AppStoreArchive -ArchivePath $archivePath `
        -ExportPath (Join-Path $out 'export') -PackagePath $ipaPath
    Invoke-AltoolUploadApp -FilePath $ipa -Asc $Asc
    Write-Host "    IPA: $ipa" -ForegroundColor Green
}

# --- main ---

Set-Location -LiteralPath $repoRoot
Import-ScriptsDotEnv -Path $DotEnvPath
$asc = Get-AscApiCredentials
Install-AscApiPrivateKey -KeyId $asc.KeyId -SourcePath $asc.KeyPath

if ($AscConfigureOnly) {
    $ver = Get-ProjectVersion
    Write-Host "==> AscConfigureOnly | App: $AppName | BundleId=$BundleId" -ForegroundColor Cyan
    Write-Host "    version hint: $(Format-VersionLabel -Marketing $ver.Marketing -Build $ver.Build)" -ForegroundColor DarkGray
    Invoke-AscTestFlightConfigure -Asc $asc -BuildNumber $null -MarketingVersion $null -WaitSeconds 60
    exit 0
}

if (-not (Test-Path '/Applications/Xcode.app')) { throw 'Нужен macOS + Xcode.' }
if (-not (Get-Command xcodebuild -ErrorAction SilentlyContinue)) { throw 'xcodebuild не найден.' }

Assert-ExportSigningReady

$ver = Get-ProjectVersion
$marketingVersion = $ver.Marketing
$buildNumber = [string]$ver.Build
Write-Host "==> App: $AppName | SKU=$Sku | BundleId=$BundleId" -ForegroundColor Cyan
Write-Host "==> Версия: $(Format-VersionLabel -Marketing $marketingVersion -Build $buildNumber)" -ForegroundColor Cyan

Invoke-IosReleaseUpload -Asc $asc

Invoke-AscTestFlightConfigure -Asc $asc -BuildNumber $buildNumber `
    -MarketingVersion $marketingVersion -WaitSeconds 600

Write-Host "`n==> Upload + ASC configure → TestFlight" -ForegroundColor Green
