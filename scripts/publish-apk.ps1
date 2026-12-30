param(
  [string]$Version = "1.0.0",
  [int]$BuildNumber = 1,
  [string]$ApiBaseUrl = "http://10.10.52.65:5000"
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$sourceDir = Join-Path $root "Source-Code"
$releasesDir = Join-Path $root "releases"

Push-Location $sourceDir
& "C:\flutter\bin\flutter.bat" build apk --release --build-name=$Version --build-number=$BuildNumber --dart-define=API_BASE_URL=$ApiBaseUrl
Pop-Location

$builtApk = Join-Path $sourceDir "build\app\outputs\flutter-apk\app-release.apk"
if (-not (Test-Path $builtApk)) {
  throw "Built APK not found at $builtApk"
}

$targetName = "TyreTrack-v$Version.apk"
$targetPath = Join-Path $releasesDir $targetName
Copy-Item $builtApk $targetPath -Force

$manifest = @{
  appName = "TyreTrack"
  version = $Version
  buildNumber = $BuildNumber
  fileName = $targetName
  releasedAt = (Get-Date -Format "yyyy-MM-dd")
  apiBaseUrl = $ApiBaseUrl
} | ConvertTo-Json -Depth 3

[System.IO.File]::WriteAllText((Join-Path $releasesDir "release-manifest.json"), $manifest, [System.Text.UTF8Encoding]::new($false))
Write-Host "Published $targetName to $releasesDir"
