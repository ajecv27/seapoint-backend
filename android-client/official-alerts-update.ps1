# SeaPoint official alert links update. Windows PowerShell 5.1 compatible.
# Includes new code and hashes only; no original private source is included.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$definitionJson = @'
[
  {
    "path": "lib/official_alert_feed.dart",
    "backup_name": "official_alert_feed.dart",
    "before_sha256": "3956b7edbe5905053de85a2cb873bf3c7a8ccef8a0a30559d2b45934cef88f91",
    "after_sha256": "3e9cac7b4d7edd8a307c2090bdb09d1878cc05203821b837f644b63739ef3405",
    "patches": [
      {
        "start": 1113,
        "length": 112,
        "replacement": "            uri.port == 443 &&\n            (const ['antiguamet.com', 'www.antiguamet.com']\n                    .contains(uri.host.toLowerCase()) ||\n                const ['atg-primary.capews.com', 'atg-secondary.capews.com']\n                    .contains(uri.host.toLowerCase()) &&\n                    (uri.path.startsWith('/capews/public/alert/view/') ||\n                        uri.path.startsWith('/capews/public/cap/')))) {\n"
      },
      {
        "start": 12756,
        "length": 0,
        "replacement": "      'Met Office active feed': [],\n"
      },
      {
        "start": 13010,
        "length": 0,
        "replacement": "        'cap' => 'Met Office active feed',\n"
      }
    ]
  }
]
'@
$parsedDefinitions = ConvertFrom-Json -InputObject $definitionJson
$definitions = @($parsedDefinitions)
if ($definitions.Count -ne 1) { throw 'Invalid update file list. No files changed.' }

function Get-SeaPointHash([byte[]]$bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return ([BitConverter]::ToString($sha.ComputeHash($bytes))).Replace('-', '').ToLowerInvariant() }
    finally { $sha.Dispose() }
}
function Get-SeaPointOriginalOffset([int]$normalizedOffset, $crlfPositions) {
    $extra = 0
    foreach ($position in $crlfPositions) {
        if ($position -ge $normalizedOffset) { break }
        $extra++
    }
    return $normalizedOffset + $extra
}
function Get-SeaPointPatchedFile([byte[]]$bytes, $definition) {
    $body = $utf8.GetString($bytes)
    $bom = ''
    while ($body.Length -gt 0 -and $body[0] -eq [char]0xFEFF) {
        $bom += [char]0xFEFF
        $body = $body.Substring(1)
    }
    $normalized = $body.Replace("`r`n", "`n").Replace("`r", "`n")
    $hash = Get-SeaPointHash ($utf8.GetBytes($normalized))
    if ($hash -eq $definition.after_sha256) { return ,$bytes }
    if ($hash -ne $definition.before_sha256) {
        throw ($definition.path + ' differs from the reviewed project. No files changed. Please send the current app ZIP.')
    }
    $previousEnd = -1
    foreach ($patch in @($definition.patches | Sort-Object start)) {
        if ($patch.start -lt 0 -or $patch.length -lt 0 -or
            $patch.start -lt $previousEnd -or $patch.start + $patch.length -gt $normalized.Length) {
            throw 'Invalid source update ranges. No files changed.'
        }
        $previousEnd = $patch.start + $patch.length
    }
    $crlfPositions = New-Object 'System.Collections.Generic.List[int]'
    foreach ($newline in [regex]::Matches($body, "`r`n")) {
        $crlfPositions.Add($newline.Index - $crlfPositions.Count)
    }
    $defaultNewLine = [regex]::Match($body, "`r`n|`n|`r").Value
    if ($defaultNewLine.Length -eq 0) { $defaultNewLine = "`n" }
    foreach ($patch in @($definition.patches | Sort-Object start -Descending)) {
        $start = Get-SeaPointOriginalOffset $patch.start $crlfPositions
        $end = Get-SeaPointOriginalOffset ($patch.start + $patch.length) $crlfPositions
        $originalBlock = $body.Substring($start, $end - $start)
        $newLine = [regex]::Match($originalBlock, "`r`n|`n|`r").Value
        if ($newLine.Length -eq 0) { $newLine = $defaultNewLine }
        $replacement = ([string]$patch.replacement).Replace("`n", $newLine)
        $body = $body.Substring(0, $start) + $replacement + $body.Substring($end)
    }
    $verified = $body.Replace("`r`n", "`n").Replace("`r", "`n")
    if ((Get-SeaPointHash ($utf8.GetBytes($verified))) -ne $definition.after_sha256) {
        throw 'Prepared source failed verification. No files changed.'
    }
    return ,($utf8.GetBytes($bom + $body))
}
$projectRoot = (Get-Location).ProviderPath
if (!(Test-Path -LiteralPath (Join-Path $projectRoot 'pubspec.yaml') -PathType Leaf)) {
    throw 'Run this from the SeaPoint project folder in the Android Studio Terminal. No files changed.'
}
Write-Host 'Preparing SeaPoint official alert links update. Trips and settings are retained.'

$items = @()
foreach ($definition in $definitions) {
    $path = Join-Path $projectRoot $definition.path
    $exists = Test-Path -LiteralPath $path -PathType Leaf
    if ((Test-Path -LiteralPath $path) -and !$exists) {
        throw ($definition.path + ' is not a regular file. No files changed.')
    }
    $original = [byte[]]@()
    if ($exists) { $original = [IO.File]::ReadAllBytes($path) }
    if ($null -ne $definition.PSObject.Properties['content']) {
        $payload = $utf8.GetBytes([string]$definition.content)
        if ((Get-SeaPointHash $payload) -ne $definition.sha256) {
            throw 'An embedded weather/demo update file failed verification. No files changed.'
        }
        if ($exists) {
            $oldText = $utf8.GetString($original).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
            if ($oldText -ne $utf8.GetString($payload)) {
                throw ($definition.path + ' has other local changes. No files changed.')
            }
            $payload = $original
        }
    } else {
        if (!$exists) { throw ($definition.path + ' is missing. No files changed.') }
        if ($definition.path -eq 'pubspec.yaml' -and
            [regex]::IsMatch($utf8.GetString($original), '(?m)^  path_provider:')) {
            $payload = $original
        } else { $payload = Get-SeaPointPatchedFile $original $definition }
    }
    $items += [PSCustomObject]@{
        Exists = $exists
        Relative = [string]$definition.path
        Path = $path
        BackupName = [string]$definition.backup_name
        Original = $original
        OriginalHash = Get-SeaPointHash $original
        Payload = $payload
        PayloadHash = Get-SeaPointHash $payload
    }
}
if (@($items | Where-Object { $_.OriginalHash -ne $_.PayloadHash }).Count -eq 0) {
    Write-Host 'The SeaPoint official alert links update is already installed. Stop the app and click Run in Android Studio to load it on your phone.'

    return
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw 'A SeaPoint file changed while the update was being prepared. No files changed.'
    }
}

$backupDirectory = Join-Path $projectRoot ('.seapoint-backups/official-alerts-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($backupDirectory)
foreach ($item in $items) {
    if (!$item.Exists) { continue }
    $backupPath = Join-Path $backupDirectory $item.BackupName
    [IO.File]::WriteAllBytes($backupPath, $item.Original)
    if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($backupPath))) -ne $item.OriginalHash) {
        throw "A official alert links update backup did not pass verification. No project files changed. Backups: $backupDirectory"
    }
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw "A SeaPoint file changed before installation. No files changed. Backups: $backupDirectory"
    }
}

try {
    foreach ($item in $items) {
        if ($item.OriginalHash -eq $item.PayloadHash) { continue }
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($item.Path))
        # WRITE_DASHBOARD_TARGET
        [IO.File]::WriteAllBytes($item.Path, $item.Payload)
        if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.PayloadHash) {
            throw ('Installed ' + $item.Relative + ' did not pass verification.')
        }
    }
} catch {
    $installError = $_
    $restoreErrors = @()
    foreach ($item in $items) {
        try {
            if (!$item.Exists) {
                if (Test-Path -LiteralPath $item.Path -PathType Leaf) { [IO.File]::Delete($item.Path) }
                continue
            }
            [IO.File]::WriteAllBytes($item.Path, $item.Original)
            if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash) {
                throw 'Restored file did not pass verification.'
            }
        } catch { $restoreErrors += ($item.Relative + ': ' + $_.ToString()) }
    }
    if ($restoreErrors.Count -gt 0) {
        throw "Weather and demo update failed and an original file could not be restored. Restore the backups: $backupDirectory. Original error: $installError. Restore errors: $($restoreErrors -join '; ')"
    }
    throw "Weather and demo update failed; the original files were restored. Backups: $backupDirectory. Original error: $installError"
}

Write-Host 'SeaPoint official alert links update installed.'
Write-Host ('Backups: ' + $backupDirectory)
Write-Host 'Run flutter analyze, then run SeaPoint on your connected Android phone.'

