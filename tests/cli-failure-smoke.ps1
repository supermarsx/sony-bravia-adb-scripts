# Run inside the same PowerShell host with fake ADB and a disposable HOME.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$scriptFile = Join-Path $root 'sony-bravia-scripts.ps1'
function adb { throw 'Unexpected ADB invocation' }

try { & $scriptFile -Action 'not-a-real-action' -OutputFormat JSON | Out-Null } catch { throw "Unexpected exception: $_" }
if ($LASTEXITCODE -ne 1) { throw 'Unknown single action must exit 1' }

$json = & $scriptFile -Action 'X,not-a-real-action' -OutputFormat JSON
if ($LASTEXITCODE -ne 1) { throw 'Unknown batch actions must exit 1' }
$results = @($json | ConvertFrom-Json)
if ($results.Count -ne 2 -or @($results | Where-Object Success).Count) { throw 'Invalid batch actions reported success' }

# Text-mode error used to pause through the raw host console.
& $scriptFile -Action 'not-a-real-action' -Quiet | Out-Null
if ($LASTEXITCODE -ne 1) { throw 'Unknown text action did not return 1' }
'CLI failure smoke passed.'

foreach ($id in @('N1', 'N2', 'I2A', 'i3a', 'I10')) {
    $null = & $scriptFile -Action $id -OutputFormat JSON
    if ($LASTEXITCODE -ne 1) { throw "Expected blocked action $id to exit 1" }
}
