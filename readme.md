<div align="center">

<img width="270" height="270" alt="sony-bravia-adb-scripts" src="https://github.com/user-attachments/assets/367ba3e7-95f2-43c8-aab7-288cec64328c" />

# Sony Bravia ADB Scripts

**Comprehensive control and automation toolkit for Sony Bravia Android TVs via ADB**

[![CI Status](https://img.shields.io/github/actions/workflow/status/supermarsx/sony-bravia-adb-scripts/ci.yml?branch=main&style=flat-square&label=CI)](https://github.com/supermarsx/sony-bravia-adb-scripts/actions/workflows/ci.yml)
[![License](https://img.shields.io/github/license/supermarsx/sony-bravia-adb-scripts?style=flat-square)](license.md)
[![GitHub Stars](https://img.shields.io/github/stars/supermarsx/sony-bravia-adb-scripts?style=flat-square&color=yellow)](https://github.com/supermarsx/sony-bravia-adb-scripts/stargazers)
[![GitHub Forks](https://img.shields.io/github/forks/supermarsx/sony-bravia-adb-scripts?style=flat-square&color=blue)](https://github.com/supermarsx/sony-bravia-adb-scripts/network/members)
[![GitHub Watchers](https://img.shields.io/github/watchers/supermarsx/sony-bravia-adb-scripts?style=flat-square&color=green)](https://github.com/supermarsx/sony-bravia-adb-scripts/watchers)
[![GitHub Issues](https://img.shields.io/github/issues/supermarsx/sony-bravia-adb-scripts?style=flat-square)](https://github.com/supermarsx/sony-bravia-adb-scripts/issues)

[![Made with PowerShell](https://img.shields.io/badge/Made%20with-PowerShell-blue?style=flat-square&logo=powershell)](https://github.com/PowerShell/PowerShell)
[![Made with ADB](https://img.shields.io/badge/Made%20with-ADB-3DDC84?style=flat-square&logo=android)](https://developer.android.com/studio/command-line/adb)
[![Cross Platform](https://img.shields.io/badge/Platform-Windows%20%7C%20macOS%20%7C%20Linux-lightgrey?style=flat-square)](https://github.com/supermarsx/sony-bravia-adb-scripts)

[Getting started](https://supermarsx.github.io/sony-bravia-adb-scripts/#start) · [Action reference](https://supermarsx.github.io/sony-bravia-adb-scripts/#catalog) · [Run from source](#quick-start)

</div>

## Quick start

> **Use current source, not `rolling-498db0b`.** The [older download](https://github.com/supermarsx/sony-bravia-adb-scripts/releases/tag/rolling-498db0b) labels I2A “clear cache,” but it can erase app data. Current `main` disables that action. The checked-in Scoop, Homebrew, and WinGet recipes currently point to missing assets; use the source checkout below.

Use a Sony Android TV or Google TV you own or administer, PowerShell 7+, and Android SDK Platform Tools. Follow your TV's on-screen debugging and authorization prompts. Copy its exact ready serial from `adb devices`; a pairing port is not a connection port.

```powershell
git clone --branch main https://github.com/supermarsx/sony-bravia-adb-scripts.git
cd sony-bravia-adb-scripts
adb devices
$tv = Read-Host 'Exact authorized TV serial'
pwsh -File ./sony-bravia-scripts.ps1 -Serial $tv -Action D3
```

D3 reads the model. For the keyboard remote, run `pwsh -File ./sony-bravia-remote.ps1 -Serial $tv`. Running the main script without an action opens the menu. A successful command is not proof every feature works on every firmware.

## Before running a batch

Read the [action reference](https://supermarsx.github.io/sony-bravia-adb-scripts/#catalog). Action IDs are not app shortcuts: **N1 and N2 are factory-reset menu entries**, not streaming apps.

## Project

[Documentation](https://supermarsx.github.io/sony-bravia-adb-scripts/) · [Troubleshooting](https://supermarsx.github.io/sony-bravia-adb-scripts/#trouble) · [Contributing](contributing.md) · [Security](security.md) · [Conduct](code_of_conduct.md) · [License](license.md)
