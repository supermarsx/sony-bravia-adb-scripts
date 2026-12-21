<#
.SYNOPSIS
  Package release artifacts

.DESCRIPTION
  Creates zip packages for distribution:
  - PowerShell package (Windows)
  - Unix package (macOS/Linux)
  - Complete package (all files + tests)
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Write-Host "=== Creating Release Packages ===" -ForegroundColor Cyan
Write-Host ""

$scriptRoot = Split-Path -Parent $PSScriptRoot
$distRoot = Join-Path $scriptRoot 'dist'
if (-not (Test-Path -LiteralPath (Join-Path $scriptRoot 'sony-bravia-scripts.ps1') -PathType Leaf)) {
    throw 'Bravia source root not found; no output written.'
}
if (Test-Path -LiteralPath $distRoot) {
    $entry = Get-Item -LiteralPath $distRoot -Force
    if (-not $entry.PSIsContainer -or ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw 'dist must be a regular directory, not a file or link.'
    }
} else {
    New-Item -ItemType Directory -Path $distRoot -ErrorAction Stop | Out-Null
}
# One new directory per build: existing packages and unrelated files are never cleaned.
$distPath = Join-Path $distRoot ('bravia-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $distPath -ErrorAction Stop | Out-Null

Write-Host "Output directory: $distPath" -ForegroundColor Gray
Write-Host ""

# Build from explicit relative inputs. The .NET ZIP writer includes dotfiles on Unix.
$shared = @('sony-bravia-scripts.ps1', 'sony-bravia-remote.ps1', 'readme.md', 'license.md')
$packages = [ordered]@{
    powershell = $shared + @('sony-bravia-scripts.cmd')
    unix       = $shared + @('sony-bravia-scripts.sh')
    complete   = $shared + @('sony-bravia-scripts.cmd', 'sony-bravia-scripts.sh', 'dev/PSScriptAnalyzerSettings.psd1', '.shellcheckrc', '.editorconfig')
}
$packages.complete += @(Get-ChildItem -LiteralPath (Join-Path $scriptRoot 'tests') -File -Recurse |
    ForEach-Object { [IO.Path]::GetRelativePath($scriptRoot, $_.FullName).Replace('\', '/') })

foreach ($package in $packages.GetEnumerator()) {
    $out = Join-Path $distPath ("sony-bravia-scripts-{0}.zip" -f $package.Key)
    $archive = [IO.Compression.ZipFile]::Open($out, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($relative in $package.Value) {
            $source = Join-Path $scriptRoot $relative
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $source, $relative) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
}

Write-Host "=== Package Information ===" -ForegroundColor Cyan
Write-Host ""

Get-ChildItem $distPath -Filter "*.zip" | ForEach-Object {
    $sizeKB = [math]::Round($_.Length / 1KB, 2)
    $sizeMB = [math]::Round($_.Length / 1MB, 2)
    $sizeStr = if ($sizeMB -gt 1) { "$sizeMB MB" } else { "$sizeKB KB" }

    Write-Host "  $($_.Name)" -ForegroundColor White
    Write-Host "    Size: $sizeStr" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Packages created in: $distPath" -ForegroundColor Gray
Write-Host ""
Write-Host "✓ Packaging complete" -ForegroundColor Green
Write-Host ""
