$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$checker = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../check-release.ps1'))
$root = Join-Path ([IO.Path]::GetTempPath()) ('seapoint-release-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path (Join-Path $root 'android/app/src/main') -Force
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Put([string]$path, [string]$content) { [IO.File]::WriteAllText((Join-Path $root $path), $content, $utf8) }
function Check([int]$exitCode) {
    $before = @{}
    Get-ChildItem -LiteralPath $root -Recurse -File | Where-Object { $_.Name -ne 'report.json' } | ForEach-Object { $before[$_.FullName] = [IO.File]::ReadAllBytes($_.FullName) }
    & (Get-Process -Id $PID).Path -NoProfile -File $checker -ProjectPath $root -ReportPath (Join-Path $root 'report.json') | Out-Null
    if ($LASTEXITCODE -ne $exitCode) { throw ('Unexpected checker exit: ' + $LASTEXITCODE) }
    foreach ($path in $before.Keys) {
        if ([Convert]::ToBase64String([IO.File]::ReadAllBytes($path)) -ne [Convert]::ToBase64String($before[$path])) { throw 'Checker changed source files.' }
    }
    return (Get-Content -Raw -LiteralPath (Join-Path $root 'report.json') | ConvertFrom-Json)
}
try {
    Put 'pubspec.yaml' "name: seapoint`nversion: 1.0.0+1`n"
    Put 'android/app/src/main/AndroidManifest.xml' '<manifest xmlns:android="http://schemas.android.com/apk/res/android"><uses-permission android:name="android.permission.INTERNET"/><uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/><uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/><application android:label="SeaPoint"/></manifest>'
    Put 'android/app/build.gradle.kts' 'android { defaultConfig { applicationId = "com.seapoint.fixture" }; buildTypes { release { signingConfig = signingConfigs.getByName("release") } } }'
    $report = Check 0
    if ($report.play_release_approved -or $report.status -ne 'preflight_passed_manual_gates_pending') { throw 'Preflight incorrectly approved a store release.' }
    Put 'android/app/build.gradle.kts' 'android { defaultConfig { applicationId = "com.example.seapoint" }; buildTypes { release { signingConfig = signingConfigs.getByName("debug") } } }'
    $report = Check 2
    foreach ($id in @('application_id', 'release_signing')) {
        if (@($report.checks | Where-Object { $_.id -eq $id -and $_.status -eq 'blocked' }).Count -ne 1) { throw ('Missing blocker: ' + $id) }
    }
    Remove-Item -LiteralPath (Join-Path $root 'android/app/src/main/AndroidManifest.xml')
    $report = Check 2
    if (@($report.checks | Where-Object { $_.id -eq 'android_project' -and $_.status -eq 'blocked' }).Count -ne 1) { throw 'Missing manifest was not blocked.' }
    Write-Host 'Release preflight checks passed: valid build setup, debug/example blockers, missing Android project, manual gates, source preservation.'
} finally { Remove-Item -LiteralPath $root -Recurse -Force }
# Expected blocked child checks exit 2. Consume that status only after every
# assertion passes so the CI shell does not mistake it for this test's result.
exit 0
