# SeaPoint radar location update. Windows PowerShell 5.1 compatible.
# Includes new code and hashes only; no original private source is included.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$utf8 = New-Object System.Text.UTF8Encoding($false, $true)
$definitionJson = @'
[
  {
    "path": "lib/radar_screen.dart",
    "backup_name": "radar_screen.dart",
    "content": "import 'dart:async';\nimport 'radar_location.dart';\n\nimport 'package:flutter/material.dart';\nimport 'package:webview_flutter/webview_flutter.dart';\n\nclass RadarScreen extends StatefulWidget {\n  const RadarScreen({\n    super.key,\n    required this.uri,\n  });\n\n  final Uri uri;\n\n  @override\n  State<RadarScreen> createState() =>\n      _RadarScreenState();\n}\n\nclass _RadarScreenState extends State<RadarScreen> {\n  late final WebViewController _webView;\n\n  Timer? _retryTimer;\n\n  bool _ready = false;\n  bool _failed = false;\n\n  int _retries = 0;\n  bool _locating = false;\n\n  @override\n  void initState() {\n    super.initState();\n\n    _webView = WebViewController()\n      ..setJavaScriptMode(\n        JavaScriptMode.unrestricted,\n      )\n      ..setBackgroundColor(\n        const Color(0xFFF2F7FA),\n      )\n      ..addJavaScriptChannel(\n        'SeaPointRadar',\n        onMessageReceived: (message) {\n          if (!mounted) return;\n\n          if (message.message == 'ready') {\n            unawaited(_webView.runJavaScript(\n              'window.seapointUseNativeInfo && window.seapointUseNativeInfo(); window.seapointEnableNativeLocation && window.seapointEnableNativeLocation();',\n            ).catchError((_) {}));\n            _retryTimer?.cancel();\n\n            setState(() {\n              _ready = true;\n              _failed = false;\n            });\n\n          } else if (message.message == 'locate') {\n            unawaited(_locate());\n          } else if (message.message == 'error') {\n            setState(() {\n              _failed = true;\n            });\n          }\n        },\n      )\n      ..setNavigationDelegate(\n        NavigationDelegate(\n          onPageFinished: (_) async {\n            if (!mounted || _ready) return;\n\n            try {\n              final result =\n                  await _webView\n                      .runJavaScriptReturningResult(\n                \"Boolean(document.getElementById('map'))\",\n              );\n\n              if (!mounted || _ready) return;\n\n              if (result.toString() != 'true') {\n                _scheduleReload();\n              }\n\n            } catch (_) {\n              _scheduleReload();\n            }\n          },\n          onWebResourceError: (error) {\n            if (\n              error.isForMainFrame == true &&\n              mounted &&\n              !_ready\n            ) {\n              _scheduleReload();\n            }\n          },\n        ),\n      )\n      ..loadRequest(widget.uri);\n  }\n\n  Future<void> _locate() async {\n    if (_locating) return;\n    _locating = true;\n    try {\n      final page = Uri.tryParse(await _webView.currentUrl() ?? '');\n      if (page == null || page.origin != widget.uri.origin || page.path != widget.uri.path) return;\n      final result = await currentRadarLocation();\n      if (!mounted) return;\n      final current = Uri.tryParse(await _webView.currentUrl() ?? '');\n      if (current == null || current.origin != widget.uri.origin || current.path != widget.uri.path) return;\n      await _webView.runJavaScript(result.script);\n    } catch (_) {\n      if (mounted) {\n        await _webView.runJavaScript(\n          'window.seapointLocationError && window.seapointLocationError(\"unavailable\");',\n        ).catchError((_) {});\n      }\n    } finally {\n      _locating = false;\n    }\n  }\n\n  void _scheduleReload() {\n    if (!mounted || _ready) return;\n\n    _retryTimer?.cancel();\n\n    if (_retries >= 8) {\n      setState(() {\n        _failed = true;\n      });\n      return;\n    }\n\n    _retryTimer = Timer(\n      const Duration(seconds: 7),\n      () {\n        if (!mounted || _ready) return;\n\n        _retries++;\n        _webView.reload();\n      },\n    );\n  }\n\n  void _retry() {\n    _retryTimer?.cancel();\n    _retries = 0;\n\n    setState(() {\n      _failed = false;\n      _ready = false;\n    });\n\n    _webView.reload();\n  }\n\n  @override\n  void dispose() {\n    _retryTimer?.cancel();\n    super.dispose();\n  }\n\n  @override\n  Widget build(BuildContext context) {\n    return Scaffold(\n      appBar: AppBar(\n        title: const Text(\n          'SeaPoint Rain Radar',\n        ),\n        actions: [\n          Padding(\n            padding: const EdgeInsets.only(right: 8),\n            child: IconButton.filled(\n              tooltip: 'Map information and credits',\n              style: IconButton.styleFrom(\n                backgroundColor: const Color(0xA31E2731),\n                foregroundColor: Colors.white,\n                minimumSize: const Size(34, 34),\n                padding: const EdgeInsets.all(7),\n              ),\n              icon: const Icon(Icons.info_outline, size: 18),\n              onPressed: _ready ? () {\n                unawaited(_webView.runJavaScript(\n                  'window.seapointToggleInfo && window.seapointToggleInfo();',\n                ).catchError((_) {}));\n              } : null,\n            ),\n          ),\n        ],\n      ),\n      body: Stack(\n        children: [\n          WebViewWidget(\n            controller: _webView,\n          ),\n          if (!_ready)\n            Positioned.fill(\n              child: ColoredBox(\n                color: const Color(0xFFF2F7FA),\n                child: Center(\n                  child: Column(\n                    mainAxisSize:\n                        MainAxisSize.min,\n                    children: [\n                      if (!_failed)\n                        const CircularProgressIndicator(),\n\n                      const SizedBox(height: 20),\n\n                      Text(\n                        _failed\n                            ? 'Radar is temporarily unavailable'\n                            : 'Loading latest rain radar...',\n                        textAlign: TextAlign.center,\n                      ),\n\n                      if (_failed)\n                        TextButton(\n                          onPressed: _retry,\n                          child: const Text('Retry'),\n                        ),\n                    ],\n                  ),\n                ),\n              ),\n            ),\n        ],\n      ),\n    );\n  }\n}\n",
    "sha256": "157a82e2e4d023999e6f7fb6a4704d93694fee5e8bb103fdb1a08f8bcb484093",
    "previous_sha256": [
      "94a1ef067fabd123381a6d13d049040cc1266f364a1337e473e8664968cdb1b2"
    ]
  },
  {
    "path": "lib/radar_location.dart",
    "backup_name": "radar_location.dart",
    "content": "import 'dart:convert';\nimport 'package:geolocator/geolocator.dart';\n\nclass RadarLocationResult {\n  RadarLocationResult.fix(Position position) : error = null, fix = {\n    'lat': position.latitude,\n    'lon': position.longitude,\n    'accuracy': position.accuracy,\n    'timestamp': position.timestamp.millisecondsSinceEpoch,\n  };\n  const RadarLocationResult.error(this.error) : fix = null;\n  final String? error;\n  final Map<String, num>? fix;\n  String get script => fix != null\n      ? 'window.seapointSetLocation && window.seapointSetLocation(${jsonEncode(fix)});'\n      : 'window.seapointLocationError && window.seapointLocationError(${jsonEncode(error)});';\n}\n\n/// Request a fresh foreground fix. Never use a saved forecast-place coordinate\n/// or last-known device position as the user's current location.\nFuture<RadarLocationResult> currentRadarLocation() async {\n  try {\n    if (!await Geolocator.isLocationServiceEnabled()) {\n      return const RadarLocationResult.error('disabled');\n    }\n    var permission = await Geolocator.checkPermission();\n    if (permission == LocationPermission.denied) {\n      permission = await Geolocator.requestPermission();\n    }\n    if (permission != LocationPermission.whileInUse &&\n        permission != LocationPermission.always) {\n      return const RadarLocationResult.error('denied');\n    }\n    final position = await Geolocator.getCurrentPosition(\n      locationSettings: const LocationSettings(\n        accuracy: LocationAccuracy.high,\n        timeLimit: Duration(seconds: 20),\n      ),\n    );\n    final age = DateTime.now().difference(position.timestamp);\n    if (age > const Duration(seconds: 30) || age < const Duration(seconds: -5) ||\n        !position.latitude.isFinite || !position.longitude.isFinite ||\n        position.latitude.abs() > 90 || position.longitude.abs() > 180 ||\n        !position.accuracy.isFinite || position.accuracy < 0) {\n      return const RadarLocationResult.error('timeout');\n    }\n    return RadarLocationResult.fix(position);\n  } on PermissionDeniedException {\n    return const RadarLocationResult.error('denied');\n  } on LocationServiceDisabledException {\n    return const RadarLocationResult.error('disabled');\n  } catch (_) {\n    return const RadarLocationResult.error('timeout');\n  }\n}\n",
    "sha256": "47d0657e7ab0ced3babdca4f3b2b99ab5d1704440daa5d2185f6898078433d7a",
    "previous_sha256": []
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
Write-Host 'Preparing SeaPoint radar location update. Trips and settings are retained.'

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
            throw 'An embedded radar location file failed verification. No files changed.'
        }
        if ($exists) {
            $oldText = $utf8.GetString($original).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
            if ($oldText -eq $utf8.GetString($payload)) {
                $payload = $original
            } else {
                $previousHashes = @()
                if ($null -ne $definition.PSObject.Properties['previous_sha256']) {
                    $previousHashes = @($definition.previous_sha256)
                }
                if ($previousHashes -notcontains (Get-SeaPointHash ($utf8.GetBytes($oldText)))) {
                    throw ($definition.path + ' has other local changes. No files changed.')
                }
                $newline = [regex]::Match($utf8.GetString($original), "`r`n|`n|`r").Value
                if ($newline.Length -eq 0) { $newline = "`n" }
                $prefix = ''
                if ($original.Length -ge 3 -and $original[0] -eq 0xEF -and $original[1] -eq 0xBB -and $original[2] -eq 0xBF) {
                    $prefix = [string][char]0xFEFF
                }
                $payload = $utf8.GetBytes($prefix + $utf8.GetString($payload).Replace("`n", $newline))
            }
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
    Write-Host 'The SeaPoint radar location update is already installed. Stop the app and click Run in Android Studio to load it on your phone.'

    return
}
foreach ($item in $items) {
    $existsNow = Test-Path -LiteralPath $item.Path -PathType Leaf
    if ($existsNow -ne $item.Exists -or
        ($existsNow -and (Get-SeaPointHash ([IO.File]::ReadAllBytes($item.Path))) -ne $item.OriginalHash)) {
        throw 'A SeaPoint file changed while the update was being prepared. No files changed.'
    }
}

$backupDirectory = Join-Path $projectRoot ('.seapoint-backups/radar-location-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [Guid]::NewGuid().ToString('N'))
$null = [IO.Directory]::CreateDirectory($backupDirectory)
foreach ($item in $items) {
    if (!$item.Exists) { continue }
    $backupPath = Join-Path $backupDirectory $item.BackupName
    [IO.File]::WriteAllBytes($backupPath, $item.Original)
    if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($backupPath))) -ne $item.OriginalHash) {
        throw "A radar location update backup did not pass verification. No project files changed. Backups: $backupDirectory"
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
        throw "Radar location failed and an original file could not be restored. Restore the backups: $backupDirectory. Original error: $installError. Restore errors: $($restoreErrors -join '; ')"
    }
    throw "Radar location failed; the original files were restored. Backups: $backupDirectory. Original error: $installError"
}

Write-Host 'SeaPoint radar location update installed.'
Write-Host ('Backups: ' + $backupDirectory)
Write-Host 'Run flutter analyze, then run SeaPoint on your connected Android phone.'

