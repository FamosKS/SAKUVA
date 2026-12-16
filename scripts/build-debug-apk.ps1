<#
.SYNOPSIS
    Builds the SAKUVA local development Flutter debug APK with fail-closed configuration validation.

.DESCRIPTION
    Validates an external (out-of-repository) JSON file containing the five required
    local-development Dart compile-time defines, without printing any configuration
    values or secrets, and runs `flutter build apk --debug --dart-define-from-file`.

.PARAMETER DefinesFile
    Absolute or relative path to a JSON file located strictly outside the Git repository
    containing: SAKUVA_ENV, ALLOW_LOCAL_LOOPBACK_HTTP, SUPABASE_URL,
    SUPABASE_PUBLISHABLE_KEY, and API_BASE_URL.

.PARAMETER ValidateOnly
    Validates the external defines file and exits without invoking Flutter.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$DefinesFile,

    [switch]$ValidateOnly
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Fail-Validation {
    param([Parameter(Mandatory = $true)][string]$Reason)
    Write-Output 'CONFIG_VALIDATION=FAIL'
    Write-Output 'BUILD_STATUS=ABORTED'
    [Console]::Error.WriteLine("ERROR: SAKUVA debug configuration validation failed: $Reason")
    exit 1
}

function Test-LocalEndpointUri {
    param(
        [Parameter(Mandatory = $true)][object]$RawValue,
        [Parameter(Mandatory = $true)][string]$KeyName,
        [Parameter(Mandatory = $true)][string]$ExpectedHost,
        [Parameter(Mandatory = $true)][int]$ExpectedPort
    )

    if (-not ($RawValue -is [string])) {
        Fail-Validation "$KeyName must be a string."
    }

    $trimmed = ([string]$RawValue).Trim()
    if ([string]::IsNullOrWhiteSpace($trimmed)) {
        Fail-Validation "$KeyName must not be empty."
    }

    $uri = $null
    if (-not [System.Uri]::TryCreate($trimmed, [System.UriKind]::Absolute, [ref]$uri)) {
        Fail-Validation "$KeyName is not a valid absolute URI."
    }

    if (-not [string]::IsNullOrEmpty($uri.UserInfo) -or
        -not [string]::IsNullOrEmpty($uri.Query) -or
        -not [string]::IsNullOrEmpty($uri.Fragment)) {
        Fail-Validation "$KeyName must not contain userinfo, query parameters, or fragments."
    }

    if ($uri.Scheme.ToLowerInvariant() -ne 'http') {
        Fail-Validation "$KeyName must use the local development http scheme (production https or unexpected schemes are rejected by this local debug script)."
    }

    if ($uri.Host.ToLowerInvariant() -ne $ExpectedHost.ToLowerInvariant()) {
        Fail-Validation "$KeyName must target approved local loopback host '$ExpectedHost' (emulator 10.0.2.2, LAN, and remote hosts are rejected)."
    }

    if ($uri.Port -ne $ExpectedPort) {
        Fail-Validation "$KeyName must use approved local development port $ExpectedPort."
    }

    if ($uri.AbsolutePath -ne '/' -and $uri.AbsolutePath -ne '') {
        Fail-Validation "$KeyName must not contain a URL path suffix."
    }
}

function Test-ProductionSupabaseUri {
    param(
        [Parameter(Mandatory = $true)][object]$RawValue,
        [Parameter(Mandatory = $true)][string]$KeyName,
        [Parameter(Mandatory = $true)][string]$ExpectedHost
    )

    if (-not ($RawValue -is [string])) {
        Fail-Validation "$KeyName must be a string."
    }

    $trimmed = ([string]$RawValue).Trim()
    $uri = $null

    if ([string]::IsNullOrWhiteSpace($trimmed) -or
        -not [System.Uri]::TryCreate(
            $trimmed,
            [System.UriKind]::Absolute,
            [ref]$uri
        )) {
        Fail-Validation "$KeyName must be a valid absolute URI."
    }

    if ($uri.Scheme -ne 'https' -or
        $uri.Host.ToLowerInvariant() -ne $ExpectedHost.ToLowerInvariant() -or
        $uri.Port -ne 443 -or
        -not [string]::IsNullOrEmpty($uri.UserInfo) -or
        -not [string]::IsNullOrEmpty($uri.Query) -or
        -not [string]::IsNullOrEmpty($uri.Fragment) -or
        ($uri.AbsolutePath -ne '/' -and $uri.AbsolutePath -ne '')) {
        Fail-Validation "$KeyName must use the approved Supabase Production HTTPS endpoint."
    }
}


$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$repoRootNormalized = $repoRoot.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar

if (-not (Test-Path -LiteralPath $DefinesFile -PathType Leaf)) {
    Fail-Validation 'External defines file does not exist.'
}

$resolvedDefines = (Resolve-Path -LiteralPath $DefinesFile).Path
if ($resolvedDefines.StartsWith($repoRootNormalized, [System.StringComparison]::OrdinalIgnoreCase)) {
    Fail-Validation 'DefinesFile must be stored outside the Git repository.'
}

$definesFileName = [System.IO.Path]::GetFileName($resolvedDefines)
if ($definesFileName -match '^\.env(\.|$)') {
    Fail-Validation 'DefinesFile must not be a .env* file; provide an external JSON defines file.'
}

$config = $null
try {
    $rawJson = Get-Content -LiteralPath $resolvedDefines -Raw -Encoding UTF8
    if ([string]::IsNullOrWhiteSpace($rawJson)) {
        Fail-Validation 'DefinesFile is empty.'
    }
    $config = $rawJson | ConvertFrom-Json
    $rawJson = $null
} catch {
    Fail-Validation 'DefinesFile is not valid JSON.'
}

if ($null -eq $config -or -not ($config -is [System.Management.Automation.PSCustomObject])) {
    Fail-Validation 'DefinesFile root must be a JSON object.'
}

$requiredKeys = @(
    'SAKUVA_ENV',
    'ALLOW_LOCAL_LOOPBACK_HTTP',
    'SUPABASE_URL',
    'SUPABASE_PUBLISHABLE_KEY',
    'API_BASE_URL'
)

$presentKeys = @($config.PSObject.Properties | ForEach-Object { $_.Name })
foreach ($key in $requiredKeys) {
    if ($presentKeys -notcontains $key) {
        Fail-Validation "Required key '$key' is missing."
    }
}

foreach ($key in $presentKeys) {
    if ($requiredKeys -notcontains $key) {
        Fail-Validation "Unexpected key '$key' is not permitted in debug defines."
    }
}

$sakuvaEnv = $config.SAKUVA_ENV
if (-not ($sakuvaEnv -is [string]) -or ([string]$sakuvaEnv).Trim() -cne 'development') {
    Fail-Validation "SAKUVA_ENV must be exactly 'development'."
}

$allowLoopback = $config.ALLOW_LOCAL_LOOPBACK_HTTP
if (-not ($allowLoopback -is [bool]) -or $allowLoopback -ne $true) {
    Fail-Validation 'ALLOW_LOCAL_LOOPBACK_HTTP must be JSON boolean true.'
}

$pubKey = $config.SUPABASE_PUBLISHABLE_KEY
if (-not ($pubKey -is [string])) {
    Fail-Validation 'SUPABASE_PUBLISHABLE_KEY must be a string.'
}
$pubKeyTrimmed = ([string]$pubKey).Trim()
if ([string]::IsNullOrWhiteSpace($pubKeyTrimmed) -or $pubKeyTrimmed.Length -lt 16) {
    Fail-Validation 'SUPABASE_PUBLISHABLE_KEY is empty or too short to be a valid publishable key.'
}
if ($pubKeyTrimmed -match '(?i)(synthetic|placeholder|changeme|your[_-]?key|dummy|example)') {
    Fail-Validation 'SUPABASE_PUBLISHABLE_KEY appears to be a synthetic placeholder rather than a legitimate local key.'
}

Test-ProductionSupabaseUri -RawValue $config.SUPABASE_URL -KeyName 'SUPABASE_URL' -ExpectedHost 'zustwhsvmpxkqkzwmhva.supabase.co'
Test-LocalEndpointUri -RawValue $config.API_BASE_URL -KeyName 'API_BASE_URL' -ExpectedHost '127.0.0.1' -ExpectedPort 8000

# Clear parsed configuration from memory before invoking Flutter.
$pubKey = $null
$pubKeyTrimmed = $null
$config = $null

Write-Output 'CONFIG_VALIDATION=PASS'
if ($ValidateOnly) {
    Write-Output 'BUILD_STATUS=SKIPPED_VALIDATE_ONLY'
    exit 0
}

Push-Location -LiteralPath $repoRoot
try {
    & flutter build apk --debug "--dart-define-from-file=$resolvedDefines"
    $flutterExit = $LASTEXITCODE
    if ($flutterExit -ne 0) {
        Write-Output "BUILD_STATUS=FAILED (exit $flutterExit)"
        exit $flutterExit
    }
} finally {
    Pop-Location
}

$apkPath = Join-Path $repoRoot 'build\app\outputs\flutter-apk\app-debug.apk'
if (-not (Test-Path -LiteralPath $apkPath -PathType Leaf)) {
    Write-Output 'BUILD_STATUS=FAILED'
    [Console]::Error.WriteLine('ERROR: Expected debug APK output was not found after build.')
    exit 1
}

$apkItem = Get-Item -LiteralPath $apkPath
if ($apkItem.Length -le 0) {
    Write-Output 'BUILD_STATUS=FAILED'
    [Console]::Error.WriteLine('ERROR: Generated debug APK has zero size.')
    exit 1
}

$apkHash = (Get-FileHash -LiteralPath $apkPath -Algorithm SHA256).Hash.ToLowerInvariant()

Write-Output 'BUILD_STATUS=SUCCESS'
Write-Output "APK_PATH=$($apkItem.FullName)"
Write-Output "BUILD_TIMESTAMP=$($apkItem.LastWriteTime.ToString('yyyy-MM-ddTHH:mm:sszzz'))"
Write-Output "APK_SIZE_BYTES=$($apkItem.Length)"
Write-Output "APK_SHA256=$apkHash"
exit 0
