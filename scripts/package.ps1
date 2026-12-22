# Build an archive containing only the addon manifest, its listed runtime files,
# README, changelog and optional assets. Tests, Git metadata and build tooling stay local.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '..')).Path
$addon = 'ForeverLatency'
$manifest = Join-Path $root "$addon.toc"
$lines = Get-Content -LiteralPath $manifest

$versionLine = $lines | Where-Object { $_ -match '^##\s*Version:\s*\S+' } | Select-Object -First 1
if (-not $versionLine -or $versionLine -notmatch '^##\s*Version:\s*([0-9]+(?:\.[0-9]+)+(?:[-+][A-Za-z0-9.-]+)?)\s*$') {
    throw 'The addon manifest must contain a valid Version value.'
}
$version = $Matches[1]

$relativeFiles = [System.Collections.Generic.List[string]]::new()
$relativeFiles.Add("$addon.toc")
foreach ($documentation in @('README.md', 'CHANGELOG.md')) {
    if (Test-Path -LiteralPath (Join-Path $root $documentation) -PathType Leaf) {
        $relativeFiles.Add($documentation)
    }
}
foreach ($line in $lines) {
    $entry = $line.Trim()
    if ($entry -and -not $entry.StartsWith('#')) {
        $relativeFiles.Add($entry)
    }
}
$assets = Join-Path $root 'assets'
if (Test-Path -LiteralPath $assets -PathType Container) {
    foreach ($asset in Get-ChildItem -LiteralPath $assets -Recurse -File) {
        $relativeFiles.Add([System.IO.Path]::GetRelativePath($root, $asset.FullName))
    }
}

$rootPrefix = $root.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
$files = [ordered]@{}
foreach ($relative in $relativeFiles) {
    $source = [System.IO.Path]::GetFullPath((Join-Path $root $relative))
    if (-not $source.StartsWith($rootPrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Package path escapes the addon directory: $relative"
    }
    $normalised = [System.IO.Path]::GetRelativePath($root, $source).Replace('\', '/')
    if ($normalised -match '(^|/)(tests|\.git|scripts|dist)(/|$)') {
        throw "Development-only path is not permitted in the package: $normalised"
    }
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Missing runtime file: $relative"
    }
    $files["$addon/$normalised"] = $source
}

Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$destination = Join-Path $dist "$addon-v$version.zip"
$temporary = Join-Path $dist ('.package-' + [Guid]::NewGuid().ToString('N') + '.zip')
try {
    $zip = [System.IO.Compression.ZipFile]::Open($temporary, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($entry in $files.GetEnumerator()) {
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $zip, $entry.Value, $entry.Key, [System.IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    } finally { $zip.Dispose() }

    # Verify exactly the expected paths before publishing the archive.
    $zip = [System.IO.Compression.ZipFile]::OpenRead($temporary)
    try {
        $actual = @($zip.Entries | ForEach-Object FullName)
        if ($actual.Count -ne $files.Count -or (Compare-Object @($files.Keys) $actual)) {
            throw 'The archive contents do not match the permitted runtime files.'
        }
    } finally { $zip.Dispose() }

    Move-Item -LiteralPath $temporary -Destination $destination -Force
    Write-Output "Created $destination"
    $files.Keys | ForEach-Object { Write-Output "  $_" }
} finally {
    if (Test-Path -LiteralPath $temporary -PathType Leaf) {
        Remove-Item -LiteralPath $temporary
    }
}
