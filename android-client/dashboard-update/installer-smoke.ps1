param([string]$UpdateFile = '../dashboard-demo-update.ps1')
# Synthetic sources exercise the hash installer without disclosing app source.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
$installerPath = Join-Path $PSScriptRoot $UpdateFile
$installer = [IO.File]::ReadAllText($installerPath)
$tokens = $null
$errors = $null
$null = [Management.Automation.Language.Parser]::ParseFile($installerPath, [ref]$tokens, [ref]$errors)
if ($errors.Count) { throw ($errors | Out-String) }
. ([scriptblock]::Create($installer.Substring(0, $installer.IndexOf('$projectRoot ='))))
$originalJson = $definitionJson
$fixtures = @{}
foreach ($definition in $definitions) {
    if ($null -ne $definition.PSObject.Properties['content']) {
        if ($null -ne $definition.PSObject.Properties['previous_sha256']) {
            $previousHelper = "// previous reviewed public helper`n"
            $definition.previous_sha256 = @((Get-SeaPointHash ($utf8.GetBytes($previousHelper))))
            $fixtures[$definition.path] = $utf8.GetBytes($previousHelper)
        }
        continue
    }
    $unicode = [char]::ConvertFromUtf32(0x1F6A2)
    $before = "// synthetic fixture $unicode`nALPHA`nmiddle`nOMEGA`nend`n"
    $after = "// synthetic fixture $unicode`nALPHA-LONG`nmiddle`nend`nadded`n"
    $definition.before_sha256 = Get-SeaPointHash ($utf8.GetBytes($before))
    $definition.after_sha256 = Get-SeaPointHash ($utf8.GetBytes($after))
    $definition.patches = @(
        @{start=$before.IndexOf('ALPHA');length=5;replacement='ALPHA-LONG'},
        @{start=$before.IndexOf('OMEGA');length=6;replacement=''},
        @{start=$before.Length;length=0;replacement="added`n"}
    )
    if ($null -ne $definition.PSObject.Properties['alternate_versions']) {
        foreach ($version in @($definition.alternate_versions)) {
            $version.before_sha256 = $definition.before_sha256
            $version.after_sha256 = $definition.after_sha256
            $version.patches = $definition.patches
        }
        # Exercise the alternate reviewed source version on initial install;
        # the common result hash also covers repeat installation.
        $definition.before_sha256 = ('0' * 64)
    }
    # Include CRLF and a BOM in the source fixture. Offset guards use normalized
    # UTF-8 hashes and .NET UTF-16 offsets, including a supplementary character.
    $fixtures[$definition.path] = [byte[]](@(0xEF,0xBB,0xBF) + $utf8.GetBytes($before.Replace("`n", "`r`n")))
}
$fixtureJson = ConvertTo-Json -InputObject @($definitions) -Depth 64
$fixtureInstaller = $installer.Replace($originalJson, $fixtureJson)
$root = Join-Path ([IO.Path]::GetTempPath()) ('seapoint-dashboard-' + [Guid]::NewGuid().ToString('N'))
$location = Get-Location
$null = [IO.Directory]::CreateDirectory($root)
try {
    [IO.File]::WriteAllText((Join-Path $root 'pubspec.yaml'), "name: seapoint`n", $utf8)
    foreach ($entry in $fixtures.GetEnumerator()) {
        $path = Join-Path $root $entry.Key
        $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
        [IO.File]::WriteAllBytes($path, $entry.Value)
    }
    Set-Location -LiteralPath $root
    $faultPath = $definitions[-1].path
    $fault = $fixtureInstaller.Replace('# WRITE_DASHBOARD_TARGET', "if (`$item.Relative -eq '$faultPath') { throw 'simulated write failure' }`n# WRITE_DASHBOARD_TARGET")
    $rejected = $false
    try { & ([scriptblock]::Create($fault)) } catch { $rejected = $true }
    if (!$rejected) { throw 'Injected write failure was not rejected.' }
    foreach ($definition in $definitions) {
        $path = Join-Path $root $definition.path
        if ($fixtures.ContainsKey($definition.path)) {
            if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash.ToLowerInvariant() -ne (Get-SeaPointHash $fixtures[$definition.path])) {
                throw 'Failed installation did not restore original bytes.'
            }
        } elseif (Test-Path -LiteralPath $path) { throw 'Failed installation left a new helper behind.' }
    }
    Remove-Item -LiteralPath (Join-Path $root '.seapoint-backups') -Recurse -Force
    & ([scriptblock]::Create($fixtureInstaller))
    $hashes = @{}
    foreach ($definition in $definitions) {
        $path = Join-Path $root $definition.path
        $bytes = [IO.File]::ReadAllBytes($path)
        $hashes[$definition.path] = Get-SeaPointHash $bytes
        if ($null -ne $definition.PSObject.Properties['content']) {
            if ($hashes[$definition.path] -ne $definition.sha256) { throw 'Helper checksum differs.' }
        } else {
            $text = $utf8.GetString($bytes).TrimStart([char]0xFEFF).Replace("`r`n", "`n")
            if ((Get-SeaPointHash ($utf8.GetBytes($text))) -ne $definition.after_sha256) { throw 'Source result differs.' }
            if ($bytes[0] -ne 0xEF) { throw 'Source BOM was not preserved.' }
        }
    }
    & ([scriptblock]::Create($fixtureInstaller))
    foreach ($definition in $definitions) {
        $path = Join-Path $root $definition.path
        if ((Get-SeaPointHash ([IO.File]::ReadAllBytes($path))) -ne $hashes[$definition.path]) { throw 'Repeat installation changed a file.' }
    }
    $backups = @(Get-ChildItem -LiteralPath (Join-Path $root '.seapoint-backups') -Directory)
    if ($backups.Count -ne 1) { throw 'Expected one successful backup directory.' }
    foreach ($mode in @('content', 'before_sha256')) {
        $candidates = @($definitions | Where-Object { $null -ne $_.PSObject.Properties[$mode] })
        if ($candidates.Count -eq 0) { continue }
        $definition = $candidates[0]
        $path = Join-Path $root $definition.path
        $original = [IO.File]::ReadAllBytes($path)
        try {
            [IO.File]::AppendAllText($path, "`n// conflicting local edit`n", $utf8)
            $beforeFailure = @{}
            foreach ($item in $definitions) {
                $beforeFailure[$item.path] = Get-SeaPointHash ([IO.File]::ReadAllBytes((Join-Path $root $item.path)))
            }
            $rejected = $false
            try { & ([scriptblock]::Create($fixtureInstaller)) } catch { $rejected = $true }
            if (!$rejected) { throw 'A conflicting project was not rejected.' }
            foreach ($item in $definitions) {
                if ((Get-SeaPointHash ([IO.File]::ReadAllBytes((Join-Path $root $item.path)))) -ne $beforeFailure[$item.path]) {
                    throw 'A rejected update changed files.'
                }
            }
        } finally { [IO.File]::WriteAllBytes($path, $original) }
    }
    Write-Host ('Install, Unicode/CRLF preservation, rollback, repeat and conflict checks passed: PowerShell ' + $PSVersionTable.PSVersion)
} finally {
    Set-Location -LiteralPath $location.Path
    Remove-Item -LiteralPath $root -Recurse -Force
}
