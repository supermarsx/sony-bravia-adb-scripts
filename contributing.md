# Contributing

Open a small issue first for new device-changing workflows. State the problem, intended result and rollback limitations. Keep changes focused. Verify action IDs against the actual menu, update the handbook and use fake ADB fixtures to test failure as well as success. Never run destructive tests on a real television. If you did an optional harmless device check, list the model and firmware without private identifiers.

Use PowerShell 7 and Pester 5 to run `Invoke-Pester ./tests/sony-bravia-scripts.Tests.ps1`. Run the CLI and remote smoke scripts with a disposable user profile. Keep fixes compatible with Windows, macOS and Linux, or clearly state a platform limit. See [community expectations](code_of_conduct.md).
