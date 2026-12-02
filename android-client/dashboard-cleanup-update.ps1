# SeaPoint advisory and dashboard update. Windows PowerShell 5.1 compatible.
# Includes new code and hashes only; no original private source is included.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$definitionJson = @'
[
  {
    "path": "lib/main.dart",
    "backup_name": "main.dart",
    "before_sha256": "687fea30e3bae0b7159fc898d794d13f67ff83c6e865b004ef842f478550eac2",
    "after_sha256": "628a5d9cda63361ddfb6fed137146a24c1a5c021db26b3caa29d65a7ce273d63",
    "patches": [
      {
        "start": 39789,
        "length": 0,
        "replacement": "  Future<http.Response> _requestOfficialAlerts() async {\n    for (var attempt = 0; attempt < 3; attempt++) {\n      try {\n        final response = await _httpClient\n            .get(Uri.parse('$_backendBaseUrl/alerts'))\n            .timeout(const Duration(seconds: 12));\n        if (!mounted ||\n            !const [202, 502, 504].contains(response.statusCode) ||\n            attempt == 2) {\n          return response;\n        }\n      } on TimeoutException {\n        if (!mounted || attempt == 2) {\n          rethrow;\n        }\n      }\n      await Future<void>.delayed(const Duration(seconds: 2));\n    }\n    throw StateError('Official alert refresh did not finish');\n  }\n\n"
      },
      {
        "start": 40007,
        "length": 143,
        "replacement": "      final response = await _requestOfficialAlerts();\n"
      },
      {
        "start": 71426,
        "length": 0,
        "replacement": "    final weatherStatus = WeatherDataStatus(name: 'Weather', checkedAt: _weatherChecked,\n        validAt: _weatherSourceTime, saved: _weatherSaved,\n        failed: _weatherFailed, loading: _weatherLoading);\n    final marineStatus = WeatherDataStatus(name: 'Marine', checkedAt: _marineChecked,\n        validAt: _marineSourceTime, saved: _marineSaved,\n        failed: _marineFailed, loading: _marineLoading);\n"
      },
      {
        "start": 73193,
        "length": 641,
        "replacement": "                const SizedBox(height: 14),\n"
      },
      {
        "start": 74672,
        "length": 0,
        "replacement": "                      '${weatherStatus.textAt(DateTime.now())}\\n'\n                      '${marineStatus.textAt(DateTime.now())}\\n'\n"
      }
    ],
    "alternate_versions": [
      {
        "path": "lib/main.dart",
        "backup_name": "main.dart",
        "before_sha256": "58c52c8fb15e60d841a8b3936719a056ff3a63d47f949ceaa7438f5a5e9d3709",
        "after_sha256": "628a5d9cda63361ddfb6fed137146a24c1a5c021db26b3caa29d65a7ce273d63",
        "patches": [
          {
            "start": 39789,
            "length": 0,
            "replacement": "  Future<http.Response> _requestOfficialAlerts() async {\n    for (var attempt = 0; attempt < 3; attempt++) {\n      try {\n        final response = await _httpClient\n            .get(Uri.parse('$_backendBaseUrl/alerts'))\n            .timeout(const Duration(seconds: 12));\n        if (!mounted ||\n            !const [202, 502, 504].contains(response.statusCode) ||\n            attempt == 2) {\n          return response;\n        }\n      } on TimeoutException {\n        if (!mounted || attempt == 2) {\n          rethrow;\n        }\n      }\n      await Future<void>.delayed(const Duration(seconds: 2));\n    }\n    throw StateError('Official alert refresh did not finish');\n  }\n\n"
          },
          {
            "start": 40007,
            "length": 143,
            "replacement": "      final response = await _requestOfficialAlerts();\n"
          }
        ]
      }
    ]
  },
  {
    "path": "lib/official_alert_feed.dart",
    "backup_name": "official_alert_feed.dart",
    "before_sha256": "3956b7edbe5905053de85a2cb873bf3c7a8ccef8a0a30559d2b45934cef88f91",
    "after_sha256": "ab07e0a3a823ba903369ef9b73bfaaf52144b01677e904d1a689c1280adda63e",
    "patches": [
      {
        "start": 7037,
        "length": 37,
        "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
      },
      {
        "start": 10289,
        "length": 78,
        "replacement": "      return alerts.isEmpty ? 'Alerts not updated' : names;\n"
      },
      {
        "start": 10665,
        "length": 87,
        "replacement": "      return alerts.isEmpty ? 'Alerts not updated' : names;\n"
      }
    ],
    "alternate_versions": [
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "3e9cac7b4d7edd8a307c2090bdb09d1878cc05203821b837f644b63739ef3405",
        "after_sha256": "55d107cab84db98d49525aa1ca79b8f16420ef7f4966cf885a3b27a685cecb73",
        "patches": [
          {
            "start": 7353,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          },
          {
            "start": 10605,
            "length": 78,
            "replacement": "      return alerts.isEmpty ? 'Alerts not updated' : names;\n"
          },
          {
            "start": 10981,
            "length": 87,
            "replacement": "      return alerts.isEmpty ? 'Alerts not updated' : names;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "b984de90cc616a63a1f9b3122af88a53b2a09998931c4bf5e51a88dc4868ce60",
        "after_sha256": "ab07e0a3a823ba903369ef9b73bfaaf52144b01677e904d1a689c1280adda63e",
        "patches": [
          {
            "start": 7037,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          }
        ]
      },
      {
        "path": "lib/official_alert_feed.dart",
        "backup_name": "official_alert_feed.dart",
        "before_sha256": "1100001062e5df162365125febe3e16650bc02b6393e3a82f244373ff1261a10",
        "after_sha256": "55d107cab84db98d49525aa1ca79b8f16420ef7f4966cf885a3b27a685cecb73",
        "patches": [
          {
            "start": 7353,
            "length": 37,
            "replacement": "    // A source validity bound is explicit evidence too, even when the alert\n    // product does not publish its own expiry. Keep that original bound.\n    if (expiry != null || freshnessLimit != null) return true;\n"
          }
        ]
      }
    ]
  }
]
'@
$parsedDefinitions = ConvertFrom-Json -InputObject $definitionJson
$definitions = @($parsedDefinitions)
if ($definitions.Count -ne 2) { throw 'Invalid update file list. No files changed.' }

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
    $versions = @($definition)
    if ($null -ne $definition.PSObject.Properties['alternate_versions']) {
        $versions += @($definition.alternate_versions)
    }
    $matched = @($versions | Where-Object {
        $hash -eq $_.before_sha256 -or $hash -eq $_.after_sha256
    })
    if ($matched.Count -eq 0) {
        throw ($definition.path + ' differs from the reviewed project. No files changed. Please send the current app ZIP.')
    }
    $definition = $matched[0]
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
Write-Host 'Preparing SeaPoint advisory and dashboard update. Trips and settings are retained.'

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
            throw 'An embedded dashboard cleanup file failed verification. No files changed.'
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
    Write-Host 'The SeaPoint advisory and dashboard update is already installed. Stop the app and click Run in Android Studio to load it on your phone.'

    return
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw 'A SeaPoint file changed while the update was being prepared. No files changed.'
    }
}

$backupDirectory = Join-Path $projectRoot ('.seapoint-backups/dashboard-cleanup-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($backupDirectory)
foreach ($item in $items) {
    if (!$item.Exists) { continue }
    $backupPath = Join-Path $backupDirectory $item.BackupName
    [IO.File]::WriteAllBytes($backupPath, $item.Original)
    if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($backupPath))) -ne $item.OriginalHash) {
        throw "A dashboard cleanup update backup did not pass verification. No project files changed. Backups: $backupDirectory"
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
        throw "Dashboard cleanup failed and an original file could not be restored. Restore the backups: $backupDirectory. Original error: $installError. Restore errors: $($restoreErrors -join '; ')"
    }
    throw "Dashboard cleanup failed; the original files were restored. Backups: $backupDirectory. Original error: $installError"
}

Write-Host 'SeaPoint advisory and dashboard update installed.'
Write-Host ('Backups: ' + $backupDirectory)
Write-Host 'Run flutter analyze, then run SeaPoint on your connected Android phone.'

