# This test shadows adb with a function; no device or network is used.
$ErrorActionPreference = 'Stop'
$script:Calls = [Collections.Generic.List[object]]::new()
$script:Rows = @()
$script:KeyExit = 0

function adb {
    $script:Calls.Add(@($args))
    if ($args[0] -ceq 'devices') {
        $global:LASTEXITCODE = 0
        $script:Rows
    }
    else {
        $global:LASTEXITCODE = $script:KeyExit
    }
}

function Assert-Equal($Actual, $Expected) {
    if ($Actual -cne $Expected) { throw "Expected [$Expected], got [$Actual]" }
}
function Assert-Throws([scriptblock]$Operation, [string]$Pattern) {
    try { & $Operation }
    catch {
        if ($_.Exception.Message -like $Pattern) { return }
        throw
    }
    throw "Expected failure matching $Pattern"
}

$remote = Join-Path (Split-Path $PSScriptRoot -Parent) 'sony-bravia-remote.ps1'
. $remote
& $remote -Help | Out-Null
Assert-Equal $script:Calls.Count 0
Assert-Throws { Send-RemoteKey -KeyCode KEYCODE_HOME } '*Pass -Serial*'
Assert-Equal $script:Calls.Count 0

$script:Rows = @("OTHER`tdevice", "TV`toffline")
Assert-Throws { Send-RemoteKey -TargetSerial TV -KeyCode KEYCODE_HOME } '*not uniquely connected*'
Assert-Equal $script:Calls.Count 1
Assert-Equal ($script:Calls[0] -join ' ') 'devices'

$script:Rows = @("OTHER`tdevice", "TV`tdevice")
Assert-Throws { Send-RemoteKey -TargetSerial tv -KeyCode KEYCODE_HOME } '*not uniquely connected*'
Send-RemoteKey -TargetSerial TV -KeyCode KEYCODE_HOME
Assert-Equal ($script:Calls[-1] -join ' ') '-s TV shell input keyevent KEYCODE_HOME'
$script:Rows = @("OTHER`tdevice")
Assert-Throws { Send-RemoteKey -TargetSerial TV -KeyCode KEYCODE_HOME } '*not uniquely connected*'
Assert-Equal ($script:Calls[-1] -join ' ') 'devices'

$script:Rows = @("TV`tdevice")
$script:KeyExit = 1
$previous = $script:Calls.Count
Assert-Throws { Send-RemoteKey -TargetSerial TV -KeyCode KEYCODE_POWER } '*will not be retried*'
Assert-Equal ($script:Calls.Count - $previous) 2
Assert-Equal ($script:Calls[-1] -join ' ') '-s TV shell input keyevent KEYCODE_POWER'
'Remote fake ADB checks passed.'
