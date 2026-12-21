BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $env:PESTER_RUN = '1'
    . (Join-Path $root 'sony-bravia-scripts.ps1')
    $script:adapterBody = (Get-Command Invoke-RecentsAdb).ScriptBlock.ToString()
    $env:PESTER_RUN = $null
}

Describe 'G4 bounded progress, fake ADB only' {
    BeforeEach {
        $script:counts = [Collections.Generic.Queue[int]]::new()
        $script:keys = 0
        $script:focus = '  mCurrentFocus=Window{f00 u0 com.android.systemui/.recents.RecentsActivity}'
        Mock Write-Title {}
        Mock Done {}
        Mock Start-Sleep {}
        Mock Invoke-RecentsAdb {
            switch ($CommandText) {
                'dumpsys activity recents' {
                    $count = $script:counts.Dequeue()
                    $text = "ACTIVITY MANAGER RECENT TASKS (dumpsys activity recents)`nRecent tasks:"
                    if ($count -gt 0) { foreach ($j in 1..$count) { $text += "`n  * Recent #${j}: Task{}" } }
                    return @{Output=$text}
                }
                'dumpsys window' { return @{Output=$script:focus} }
                'input keyevent KEYCODE_APP_SWITCH' { return @{Output=''} }
                'input keyevent DEL' { $script:keys++; return @{Output=''} }
                default { throw 'Unexpected fake command' }
            }
        }
    }
    It 'routes Recents through the strict no-retry ADB adapter' {
        $body = $script:adapterBody
        $body | Should -Match '-NoRetry'
        $body | Should -Not -Match '-AllowFailure'
    }
    It 'finishes when each observed task disappears' {
        foreach ($n in 2,1,0) { $script:counts.Enqueue($n) }
        g4
        $script:keys | Should -Be 2
    }
    It 'never sends another delete after no progress' {
        foreach ($n in 2,2) { $script:counts.Enqueue($n) }
        { g4 } | Should -Throw '*did not decrease*'
        $script:keys | Should -Be 1
    }
    It 'never deletes into a different focused app' {
        $script:focus = '  mCurrentFocus=Window{f01 u0 other.app/.EditorActivity}'
        $script:counts.Enqueue(3)
        { g4 } | Should -Throw '*owns focus*'
        $script:keys | Should -Be 0
    }
    It 'limits progress to twelve inputs even on a large list' {
        foreach ($n in 15..3) { $script:counts.Enqueue($n) }
        { g4 } | Should -Throw '*safety limit*'
        $script:keys | Should -Be 12
    }
    It 'does not enter Recents for an empty list' {
        $script:counts.Enqueue(0)
        g4
        $script:keys | Should -Be 0
        Should -Invoke Invoke-RecentsAdb -Times 1 -Exactly
    }
}

Describe 'Local packaging only writes owned output' {
    It 'preserves existing root and sibling dist files and includes the remote in all archives' {
        $repo = Join-Path $TestDrive 'checkout'
        $dev = New-Item -ItemType Directory -Path (Join-Path $repo 'dev') -Force
        $topDist = New-Item -ItemType Directory -Path (Join-Path $TestDrive 'dist') -Force
        $ownDist = New-Item -ItemType Directory -Path (Join-Path $repo 'dist') -Force
        $null = New-Item -ItemType Directory -Path (Join-Path $repo 'tests') -Force
        foreach ($path in @('sony-bravia-scripts.ps1','sony-bravia-remote.ps1','sony-bravia-scripts.cmd','sony-bravia-scripts.sh','readme.md','license.md','dev/PSScriptAnalyzerSettings.psd1','.shellcheckrc','.editorconfig','tests/test.txt')) {
            Set-Content -LiteralPath (Join-Path $repo $path) -Value 'fixture'
        }
        foreach ($d in @($ownDist,$topDist)) { Set-Content -LiteralPath (Join-Path $d.FullName 'sentinel') -Value 'keep' }
        Copy-Item (Join-Path $root 'dev/package.ps1') (Join-Path $dev.FullName 'package.ps1')
        & (Join-Path $dev.FullName 'package.ps1') 6>$null
        foreach ($d in @($ownDist,$topDist)) { (Get-Content (Join-Path $d.FullName 'sentinel')) | Should -Be 'keep' }
        $archives = @(Get-ChildItem -Path $ownDist.FullName -Recurse -Filter '*.zip')
        $archives.Count | Should -Be 3
        foreach ($a in $archives) {
            $z = [IO.Compression.ZipFile]::OpenRead($a.FullName)
            try {
                $z.Entries.FullName | Should -Contain 'sony-bravia-remote.ps1'
                if ($a.Name -like '*complete*') {
                    foreach ($expected in '.shellcheckrc','.editorconfig','tests/test.txt','dev/PSScriptAnalyzerSettings.psd1') {
                        $z.Entries.FullName | Should -Contain $expected
                    }
                }
            } finally { $z.Dispose() }
        }
    }
}
