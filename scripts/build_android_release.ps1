param(
    [string]$Version = "0.1.0-tv.5",
    [string]$AppName = "SentorrTV",
    [string]$FlutterBin = "C:\Users\Remmy\develop\flutter\bin\flutter.bat",
    [string]$KeystorePath = "$env:USERPROFILE\.android\debug.keystore",
    [string]$KeystorePassword = "android",
    [string]$KeyAlias = "androiddebugkey",
    [string]$KeyPassword = "android"
)

$ErrorActionPreference = "Stop"

$env:SENTORR_ANDROID_KEYSTORE_PATH = $KeystorePath
$env:SENTORR_ANDROID_KEYSTORE_PASSWORD = $KeystorePassword
$env:SENTORR_ANDROID_KEY_ALIAS = $KeyAlias
$env:SENTORR_ANDROID_KEY_PASSWORD = $KeyPassword

& $FlutterBin build apk --release --split-per-abi --android-skip-build-dependency-validation
if ($LASTEXITCODE -ne 0) {
    throw "Flutter APK build failed with exit code $LASTEXITCODE"
}

$releaseDir = Join-Path $PSScriptRoot "..\build\release\android"
New-Item -ItemType Directory -Force -Path $releaseDir | Out-Null

$mappings = @(
    @{ Abi = "armeabi-v7a"; Arch = "arm" },
    @{ Abi = "arm64-v8a";   Arch = "arm64" },
    @{ Abi = "x86_64";      Arch = "x64" }
)

foreach ($m in $mappings) {
    $src = Join-Path $PSScriptRoot "..\build\app\outputs\flutter-apk\app-$($m.Abi)-release.apk"
    $fileName = "$AppName-$Version-$($m.Arch).apk"
    $dst = Join-Path $releaseDir $fileName
    Copy-Item -Force $src $dst
    $hash = (Get-FileHash -Algorithm SHA256 $dst).Hash.ToLowerInvariant()
    Set-Content -NoNewline -Encoding ascii -Path "$dst.sha256" -Value "$hash  $fileName`n"
    $sizeMb = [math]::Round((Get-Item $dst).Length / 1MB, 1)
    Write-Host "Packaged $fileName ($sizeMb MB)"
}
