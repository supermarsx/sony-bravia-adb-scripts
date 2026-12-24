"""Verify the shipped launchers against an isolated, read-only ADB fixture."""

import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile


SERIAL = "BRAVIA_FIXTURE"
MODEL = "BRAVIA PACKAGE SMOKE MODEL"
WINDOWS = os.name == "nt"
CMD = "sony-bravia-scripts.cmd"
SH = "sony-bravia-scripts.sh"
REMOTE_TEST = "tests/remote-target-smoke.ps1"
COMMON = {"sony-bravia-scripts.ps1", "sony-bravia-remote.ps1", "readme.md", "license.md"}
PACKAGES = {
    "powershell": COMMON | {CMD},
    "unix": COMMON | {SH},
    "complete": COMMON | {CMD, SH, REMOTE_TEST, "dev/PSScriptAnalyzerSettings.psd1"},
}


def checked_run(command, root, env):
    result = subprocess.run(
        command, cwd=root, env=env, stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, errors="replace", timeout=45, check=False,
    )
    if result.returncode:
        raise RuntimeError(f"{command[0]} exited {result.returncode}:\n{result.stdout}")
    return result.stdout


def main():
    dist = Path(sys.argv[1]).resolve()
    pwsh = shutil.which("pwsh")
    if not pwsh:
        raise RuntimeError("PowerShell 7 is required")
    with tempfile.TemporaryDirectory(prefix="bravia-package-") as directory:
        temp = Path(directory)
        fake = temp / "fixture-bin"
        home = temp / "fixture-home"
        fake.mkdir()
        home.mkdir()
        log = temp / "adb.log"
        fixture = fake / "fake-adb.py"
        fixture.write_text(
            "import os, sys\n"
            "args = sys.argv[1:]\n"
            "with open(os.environ['BRAVIA_FIXTURE_LOG'], 'a', encoding='utf-8') as out:\n"
            "    out.write(' '.join(args) + '\\n')\n"
            "if args == ['devices']:\n"
            "    print('List of devices attached\\nDECOY\\tdevice\\nBRAVIA_FIXTURE\\tdevice')\n"
            "elif args == ['-s', 'BRAVIA_FIXTURE', 'shell', 'getprop ro.product.model']:\n"
            "    print('BRAVIA PACKAGE SMOKE MODEL')\n"
            "else:\n"
            "    sys.exit(9)\n",
            encoding="utf-8",
        )
        if WINDOWS:
            (fake / "adb.cmd").write_text(
                '@echo off\n"%BRAVIA_FIXTURE_PYTHON%" "%~dp0fake-adb.py" %*\n'
                'exit /b %errorlevel%\n',
                encoding="ascii",
            )
        else:
            shim = fake / "adb"
            shim.write_text(
                '#!/bin/sh\nexec "$BRAVIA_FIXTURE_PYTHON" "$BRAVIA_FIXTURE_SCRIPT" "$@"\n',
                encoding="ascii",
            )
            shim.chmod(0o755)
        env = os.environ.copy()
        env.pop("PESTER_RUN", None)
        env.update({
            "PATH": os.pathsep.join((str(fake), str(Path(pwsh).parent), env["PATH"])),
            "HOME": str(home),
            "XDG_CACHE_HOME": str(home / ".cache"),
            "XDG_CONFIG_HOME": str(home / ".config"),
            "XDG_DATA_HOME": str(home / ".local" / "share"),
            "USERPROFILE": str(home),
            "BRAVIA_FIXTURE_PYTHON": sys.executable,
            "BRAVIA_FIXTURE_SCRIPT": str(fixture),
            "BRAVIA_FIXTURE_LOG": str(log),
        })
        action = ["-Serial", SERIAL, "-Action", "D3"]
        for name, required in PACKAGES.items():
            root = temp / f"extracted {name}"
            with zipfile.ZipFile(dist / f"sony-bravia-scripts-{name}.zip") as archive:
                missing = required.difference(archive.namelist())
                if missing:
                    raise RuntimeError(f"{name} ZIP is missing: {sorted(missing)}")
                archive.extractall(root)
            if name in (("powershell" if WINDOWS else "unix"), "complete"):
                log.write_text("", encoding="utf-8")
                launcher = [os.environ["ComSpec"], "/d", "/c", CMD] if WINDOWS else ["bash", "./" + SH]
                output = checked_run(launcher + action, root, env)
                calls = log.read_text(encoding="utf-8").splitlines()
                expected = f"-s {SERIAL} shell getprop ro.product.model"
                if MODEL not in output or not calls or calls[-1] != expected or any(
                    call != "devices" for call in calls[:-1]
                ) or "devices" not in calls:
                    raise RuntimeError(f"{name} launcher did not read the intended model:\n{output}\n{calls}")
            if name == "complete":
                checked_run(
                    [pwsh, "-NoProfile", "-NonInteractive", "-File", REMOTE_TEST], root, env,
                )
            print(f"{name}: portable archive verified")


if __name__ == "__main__":
    main()
