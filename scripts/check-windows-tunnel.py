#!/usr/bin/env python3
"""Opt-in actual Dot test of the Windows export under an isolated Proton prefix.

This is compatibility testing on Linux, not a claim of native Windows hardware.
Private configuration enters only the test environment/files, never the export.
Run sequentially under the agent resource slice, after stopping other clients.
"""
import argparse
import os
from pathlib import Path
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT.parent / '.dotworld-tools'
WORK = ROOT / '.data/windows-tunnel-qa'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tunnel-id', required=True)
    parser.add_argument('--key-file', type=Path, required=True)
    parser.add_argument('--events-file', type=Path, required=True)
    args = parser.parse_args()
    WORK.mkdir(parents=True, exist_ok=True, mode=0o700)
    project, presets = ROOT / 'native/project.godot', ROOT / 'native/export_presets.cfg'
    script = ROOT / 'native/_generated_dot_connection_qa.gd'
    scene = ROOT / 'native/_generated_dot_connection_qa.tscn'
    original_project, original_presets = project.read_text(), presets.read_text()
    if script.exists() or scene.exists():
        raise RuntimeError('Generated Windows QA resources already exist')
    code = (ROOT / 'native/tunnel_live_check.gd').read_text()
    code = code.replace('extends SceneTree', 'extends Node').replace("func _initialize():call_deferred('run')", "func _ready():call_deferred('run')")
    code = code.replace('root.add_child', 'get_tree().root.add_child').replace('await process_frame', 'await get_tree().process_frame').replace('quit(', 'get_tree().quit(')
    code = code.replace("{'reply_received':true", "{'platform':OS.get_name(),'reply_received':true")
    preset = '[preset.4]' + original_presets.split('[preset.1]')[1].split('[preset.2]')[0].replace('preset.1', 'preset.4')
    preset = preset.replace('name="Windows"', 'name="Windows Tunnel QA"')
    executable = WORK / 'DotWorldQA.exe'
    try:
        script.write_text(code)
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://_generated_dot_connection_qa.gd" id="1"]\n[node name="PrivateConnectionQA" type="Node"]\nscript=ExtResource("1")\n')
        project.write_text(original_project.replace('run/main_scene="res://main.tscn"', 'run/main_scene="res://_generated_dot_connection_qa.tscn"'))
        presets.write_text(original_presets + '\n' + preset)
        result = subprocess.run([str(TOOLS / 'godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64'), '--headless', '--path', str(ROOT / 'native'),
                                 '--export-release', 'Windows Tunnel QA', str(executable)], capture_output=True, timeout=600)
        logs = result.stdout + result.stderr
        (WORK / 'export.log').write_bytes(logs)
        if result.returncode or b'SCRIPT ERROR' in logs or b'Export failed' in logs or not executable.is_file():
            raise RuntimeError('Windows QA export failed; inspect export.log')
    finally:
        project.write_text(original_project)
        presets.write_text(original_presets)
        for path in [script, scene, Path(str(script) + '.uid')]:
            path.unlink(missing_ok=True)
    print('Windows connection QA export passed.', flush=True)
    wine = Path('/var/home/Luls/.local/share/Steam/steamapps/common/Proton 10.0/files/bin/wine64')
    assert wine.is_file(), 'The previously verified Proton runtime is not installed'
    prefix = ROOT / '.data/wine-tunnel-050'
    if not prefix.exists():
        shutil.copytree(ROOT / '.data/wine-040', prefix, symlinks=True)
    data = WORK / 'game'
    data.mkdir(exist_ok=True, mode=0o700)
    shutil.copyfile(args.events_file, data / 'dot-events.json')
    (data / 'dot-events.json').chmod(0o600)
    windows = lambda path: 'Z:' + str(path.resolve())
    env = {**os.environ, 'WINEPREFIX': str(prefix), 'WINEDEBUG': '-all', 'DOTWORLD_CONNECTION_TRACE': '1',
           'DOTWORLD_DATA_DIR': windows(data), 'DOTWORLD_TEST_TUNNEL_ID': args.tunnel_id,
           'DOTWORLD_TEST_TUNNEL_KEY_FILE': windows(args.key_file),
           'DOTWORLD_TEST_GOAL': 'Windows connects to my actual Dot through the native game'}
    try:
        result = subprocess.run([str(wine), str(executable), '--headless', '--', '--chapter-check'],
                                env=env, capture_output=True, timeout=300)
        logs = result.stdout + result.stderr
        (WORK / 'game.log').write_bytes(logs)
        if result.returncode or b'SCRIPT ERROR' in logs or not (data / 'live-result.json').exists():
            raise RuntimeError('Actual Windows compatibility round trip incomplete; inspect game.log')
        print('REAL Windows export Dot reply/action verified under Proton on Linux.', flush=True)
    finally:
        # This server belongs exclusively to the task's isolated prefix.
        subprocess.run([str(wine.with_name('wineserver')), '-k'], env=env, capture_output=True, timeout=20, check=False)


if __name__ == '__main__':
    main()
