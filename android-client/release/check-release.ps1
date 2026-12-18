param(
    [string]$ProjectPath = (Get-Location).Path,
    [string]$ReportPath = '',
    [switch]$BuildBundle
)
# Read-only preflight by default. Never reads keystore passwords or key.properties.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$project = [IO.Path]::GetFullPath($ProjectPath)
if (!$ReportPath) { $ReportPath = Join-Path $project 'seapoint-release-report.json' }
$checks = New-Object 'System.Collections.Generic.List[object]'
function Add-Check([string]$id, [string]$status, [string]$detail) {
    $checks.Add([PSCustomObject]@{ id = $id; status = $status; detail = $detail })
}
function Read-ProjectFile([string]$relative) {
    $path = Join-Path $project $relative
    if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return $null }
    return [IO.File]::ReadAllText($path)
}
$pubspec = Read-ProjectFile 'pubspec.yaml'
if (!$pubspec) { Add-Check 'flutter_project' 'blocked' 'pubspec.yaml is missing.' }
elseif ($pubspec -match '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([1-9][0-9]*)\s*$') {
    Add-Check 'version' 'passed' ('Version ' + $Matches[1] + ', build ' + $Matches[2] + '. Confirm the build number is unused in Play Console.')
} else { Add-Check 'version' 'blocked' 'Set an explicit version and positive build number, for example 1.0.0+1.' }
$manifest = Read-ProjectFile 'android/app/src/main/AndroidManifest.xml'
if (!$manifest) { Add-Check 'android_project' 'blocked' 'The Android project/manifest is missing.' }
else {
    try {
        $xml = New-Object System.Xml.XmlDocument
        $xml.XmlResolver = $null
        $xml.LoadXml($manifest)
        if ($xml.DocumentElement.LocalName -ne 'manifest') { throw 'Unexpected root.' }
        $ns = 'http://schemas.android.com/apk/res/android'
        $permissions = @($xml.DocumentElement.ChildNodes | Where-Object { $_.LocalName -eq 'uses-permission' } | ForEach-Object { $_.GetAttribute('name', $ns) })
        foreach ($permission in @('INTERNET', 'ACCESS_COARSE_LOCATION', 'ACCESS_FINE_LOCATION')) {
            if ($permissions -contains ('android.permission.' + $permission)) { Add-Check ('permission_' + $permission) 'passed' 'Declared in the main manifest.' }
            else { Add-Check ('permission_' + $permission) 'blocked' ('Main manifest must declare android.permission.' + $permission + '.') }
        }
        if ($permissions -contains 'android.permission.ACCESS_BACKGROUND_LOCATION') {
            Add-Check 'background_location' 'pending' 'Background location is declared. Verify an implemented foreground service, disclosure and Play approval; current SeaPoint recording is foreground only.'
        }
        $apps = @($xml.DocumentElement.ChildNodes | Where-Object { $_.LocalName -eq 'application' })
        if ($apps.Count -ne 1) { throw 'Expected one application.' }
        foreach ($attribute in @('debuggable', 'testOnly', 'usesCleartextTraffic')) {
            if ($apps[0].GetAttribute($attribute, $ns) -eq 'true') { Add-Check ('manifest_' + $attribute) 'blocked' ('Release manifest enables ' + $attribute + '. Review the merged release manifest before building.') }
        }
        Add-Check 'backup_policy' 'pending' 'Verify Android backup/data-extraction rules for the private trip journal. Source manifest alone cannot prove device backup behaviour.'
    } catch { Add-Check 'manifest_xml' 'blocked' 'Main Android manifest could not be validated.' }
}
$gradle = Read-ProjectFile 'android/app/build.gradle.kts'
if (!$gradle) { $gradle = Read-ProjectFile 'android/app/build.gradle' }
if (!$gradle) { Add-Check 'android_gradle' 'blocked' 'Android app Gradle configuration is missing.' }
else {
    if ($gradle -match 'applicationId\s*(?:=\s*)?["\x27]([^"\x27]+)["\x27]') {
        $id = $Matches[1]
        if ($id -match '^(com|org)\.example\.' -or $id -notmatch '^[a-zA-Z][\w]*(\.[a-zA-Z][\w]*){2,}$') {
            Add-Check 'application_id' 'blocked' 'Replace the example/invalid application ID with the chosen permanent Play package name.'
        } else { Add-Check 'application_id' 'passed' $id }
    } else { Add-Check 'application_id' 'blocked' 'Application ID is dynamic or missing; verify it in the merged release configuration.' }
    $release = [regex]::Match($gradle, '\brelease\s*\{')
    if (!$release.Success) { Add-Check 'release_signing' 'blocked' 'Could not locate a verifiable release block; inspect custom Gradle/flavour signing manually.' }
    else {
        $start = $release.Index + $release.Length
        $depth = 1; $end = $start
        while ($end -lt $gradle.Length -and $depth -gt 0) {
            if ($gradle[$end] -eq '{') { $depth++ }
            elseif ($gradle[$end] -eq '}') { $depth-- }
            $end++
        }
        $block = $gradle.Substring($start, $end - $start)
        if ($depth -ne 0 -or $block -notmatch '\bsigningConfig\b') { Add-Check 'release_signing' 'blocked' 'An explicit release signing configuration was not verified.' }
        elseif ($block -match '(?s)signingConfig\s*=?.*?(?:signingConfigs\.debug|["\x27]debug["\x27])') { Add-Check 'release_signing' 'blocked' 'Release signing points to the Android debug key.' }
        else { Add-Check 'release_signing' 'passed' 'Release signing is configured. The built AAB certificate must still be checked.' }
    }
}
Add-Check 'play_target_sdk' 'pending' 'Check the merged release target SDK against the current Play Console requirement at upload.'
Add-Check 'publisher_contact' 'pending' 'Choose the Play developer name and a working support/privacy email; publish the final privacy policy URL.'
Add-Check 'phone_acceptance' 'pending' 'Complete the real-phone acceptance record using the signed beta build.'
Add-Check 'play_eligibility' 'pending' 'Check the account-specific closed-testing, tester, duration and production-access requirements in Play Console.'
$bundle = Join-Path $project 'build/app/outputs/bundle/release/app-release.aab'
if ($BuildBundle -and @($checks | Where-Object { $_.status -eq 'blocked' }).Count -eq 0) {
    $flutter = Get-Command flutter -ErrorAction Stop
    Push-Location -LiteralPath $project
    try {
        & $flutter.Source build appbundle --release
        if ($LASTEXITCODE -ne 0) { throw 'Flutter bundle build failed.' }
        if (!(Test-Path -LiteralPath $bundle -PathType Leaf)) { throw 'AAB output was not found.' }
        $keytool = Get-Command keytool -ErrorAction Stop
        $jarsigner = Get-Command jarsigner -ErrorAction Stop
        $verification = & $jarsigner.Source '-J-Duser.language=en' -verify $bundle 2>&1
        if ($LASTEXITCODE -ne 0 -or ($verification -join "`n") -notmatch 'jar verified') { throw 'AAB signature verification failed.' }
        $certificate = & $keytool.Source '-J-Duser.language=en' -printcert -jarfile $bundle 2>&1
        if ($LASTEXITCODE -ne 0 -or ($certificate -join "`n") -match 'CN=Android Debug') { throw 'The AAB certificate is missing or uses the Android debug key.' }
        Add-Check 'bundle_signature' 'passed' 'The built AAB signature verifies and its certificate is not Android Debug. Confirm its fingerprint matches the Play upload certificate.'
    } catch { Add-Check 'bundle_signature' 'blocked' $_.Exception.Message }
    finally { Pop-Location }
} else { Add-Check 'bundle_signature' 'pending' 'Build and verify the signed AAB with -BuildBundle after preflight blockers are resolved.' }
$blocked = @($checks | Where-Object { $_.status -eq 'blocked' }).Count
$status = if ($blocked) { 'blocked' } else { 'preflight_passed_manual_gates_pending' }
$report = [PSCustomObject]@{ schema_version = 1; checked_at = [DateTime]::UtcNow.ToString('o'); status = $status; play_release_approved = $false; checks = @($checks.ToArray()) }
$utf8 = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText([IO.Path]::GetFullPath($ReportPath), ($report | ConvertTo-Json -Depth 6), $utf8)
$checks | Format-Table id, status, detail -AutoSize -Wrap
Write-Host ('Report: ' + $ReportPath)
if ($blocked) { exit 2 }
