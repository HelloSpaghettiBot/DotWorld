#!/usr/bin/env python3
"""Sequential four-platform release exports. Run under the resource budget."""
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT_BIN', str(ROOT.parent / '.dotworld-tools/godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64'))


def step(name, command):
    path = ROOT / '.data' / ('release-' + name + '.log')
    with path.open('w') as output:
        result = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT)
    content = path.read_text(errors='replace')
    if result.returncode or 'SCRIPT ERROR' in content or 'Export failed' in content or 'ERROR: ' in content:
        raise SystemExit(f'{name} failed; inspect {path}')
    print(name + ' passed', flush=True)


if __name__ == '__main__':
    (ROOT / '.data').mkdir(exist_ok=True)
    step('import', [GODOT, '--headless', '--path', 'native', '--editor', '--import', '--quit'])
    step('windows', [GODOT, '--headless', '--path', 'native', '--export-release', 'Windows', '../outputs/native-windows/DotWorld.exe'])
    step('macos', [GODOT, '--headless', '--path', 'native', '--export-release', 'macOS', '../outputs/native-macos/DotWorld.zip'])
    step('android', [sys.executable, 'scripts/export-android.py'])
    step('linux', ['bash', 'scripts/package-linux.sh'])
    step('package-linux', [sys.executable, 'scripts/make-release.py'])
    step('package-platforms', [sys.executable, 'scripts/package-platforms.py'])
