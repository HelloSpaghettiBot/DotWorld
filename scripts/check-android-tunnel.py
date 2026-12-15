#!/usr/bin/env python3
"""Opt-in real Dot connection test, using an isolated Android QA application.

Run under the project resource slice. Configuration is injected through adb
stdin into private app storage after installation; no credential enters the APK,
argv, output or repository. Stop other clients for the same tunnel first.
"""
import argparse
import json
import os
import re
from pathlib import Path
import subprocess
import time

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT.parent / '.dotworld-tools'
SDK = TOOLS / 'android-sdk'
WORK = ROOT / '.data/android-tunnel-qa'
PACKAGE = 'lol.luls.dotworld.tunnelqa'
GODOT = TOOLS / 'godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64'
env = {**os.environ, 'JAVA_HOME': '/var/home/linuxbrew/.linuxbrew/Cellar/openjdk@21/21.0.13.1/libexec',
       'ANDROID_HOME': str(SDK), 'ANDROID_AVD_HOME': str(TOOLS / 'avds'),
       'ANDROID_USER_HOME': str(TOOLS / 'android-user'), 'ANDROID_ADB_SERVER_PORT': '5681',
       'GRADLE_USER_HOME': str(TOOLS / 'gradle-cache')}
env['PATH'] = env['JAVA_HOME'] + '/bin' + os.pathsep + env['PATH']
adb = [str(SDK / 'platform-tools/adb'), '-P', '5681', '-s', 'emulator-5564']


def run(args, **kwargs):
    return subprocess.run(list(map(str, args)), env=env, capture_output=True,
                          timeout=kwargs.pop('timeout', 30), check=kwargs.pop('check', True), **kwargs)


def device(*args, **kwargs):
    return run(adb + list(args), **kwargs)


def export():
    prepare = run(['python3', ROOT / 'scripts/prepare-android-bridge.py'], timeout=120, check=False)
    (WORK / 'prepare.log').write_bytes(prepare.stdout + prepare.stderr)
    if prepare.returncode:
        raise RuntimeError('Android native plugin preparation failed; inspect prepare.log')
    project, presets = ROOT / 'native/project.godot', ROOT / 'native/export_presets.cfg'
    original_project, original_presets = project.read_text(), presets.read_text()
    preset = '[preset.4]' + original_presets.split('[preset.3]')[1].replace('preset.3', 'preset.4')
    preset = preset.replace('name="Android"', 'name="Android Tunnel QA"').replace('lol.luls.dotworld"', PACKAGE + '"')
    preset = re.sub(r'exclude_filter="[^"]*"', 'exclude_filter="assets/room/*,*.py"', preset)
    preset += '\ncommand_line/extra_args="-- --chapter-check"\n'
    output = WORK / 'DotWorldTunnelQA.apk'
    try:
        project.write_text(original_project.replace('run/main_scene="res://main.tscn"', 'run/main_scene="res://tunnel_device_check.tscn"'))
        presets.write_text(original_presets + '\n' + preset)
        result = run([GODOT, '--headless', '--path', ROOT / 'native', '--export-debug', 'Android Tunnel QA', output], timeout=900, check=False)
        logs = result.stdout + result.stderr
        (WORK / 'export.log').write_bytes(logs)
        if result.returncode or b'SCRIPT ERROR' in logs or b'Export failed' in logs or not output.is_file():
            raise RuntimeError('Android QA export failed; inspect private export.log')
    finally:
        project.write_text(original_project)
        presets.write_text(original_presets)
    print('Isolated Android tunnel QA APK exported.', flush=True)
    return output


def inject(name, content):
    # Fixed, task-owned filenames; bytes never become shell text or output.
    assert name in {'connection-test.json', 'dot-events.json'}
    device('shell', '-T', f"run-as {PACKAGE} sh -c 'umask 077; mkdir -p files; cat > files/{name}'", input=content)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--build-only', action='store_true')
    parser.add_argument('--reuse-apk', action='store_true')
    parser.add_argument('--tunnel-id')
    parser.add_argument('--key-file', type=Path)
    parser.add_argument('--events-file', type=Path)
    args = parser.parse_args()
    WORK.mkdir(exist_ok=True, parents=True, mode=0o700)
    apk = WORK / 'DotWorldTunnelQA.apk' if args.reuse_apk else export()
    if args.build_only:
        return
    if not all([args.tunnel_id, args.key_file, args.events_file]):
        parser.error('Real testing requires explicit tunnel-id, key-file and events-file')
    config = {'tunnel_id': args.tunnel_id, 'key': args.key_file.read_text().strip(),
              'target': 'Android connects to my actual Dot without opening ChatGPT'}
    events = args.events_file.read_bytes()
    emulator = None
    with (WORK / 'emulator.log').open('wb') as log:
        try:
            if b'emulator-5564\tdevice' in device('devices').stdout:
                raise RuntimeError('QA emulator port occupied; refusing to reuse it')
            emulator = subprocess.Popen([str(SDK / 'emulator/emulator'), '-avd', 'dotworld-qa', '-port', '5564',
                '-no-window', '-no-audio', '-no-snapshot', '-no-boot-anim', '-cores', '1', '-memory', '1536',
                '-gpu', 'host', '-feature', '-Vulkan'], env=env, stdout=log, stderr=log)
            for _ in range(240):
                if emulator.poll() is not None:
                    raise RuntimeError('QA emulator exited; inspect emulator.log')
                if device('shell', 'getprop', 'sys.boot_completed', check=False).stdout.strip() == b'1':
                    break
                time.sleep(1)
            else:
                raise RuntimeError('QA emulator boot deadline reached')
            assert not device('shell', 'pm', 'path', 'com.openai.chatgpt', check=False).stdout.strip(), 'Use an emulator with ChatGPT absent'
            device('shell', 'input', 'keyevent', '224')
            device('shell', 'wm', 'dismiss-keyguard')
            device('shell', 'svc', 'power', 'stayon', 'true')
            device('install', '-r', apk, timeout=120)
            device('shell', 'pm', 'clear', PACKAGE)
            inject('dot-events.json', events)
            inject('connection-test.json', json.dumps(config).encode())
            config.clear()
            device('logcat', '-c')
            device('shell', 'am', 'start', '-n', PACKAGE + '/com.godot.game.GodotAppLauncher')
            print('Android game running independently; waiting for actual Dot reply/action.', flush=True)
            restarted = False
            for _ in range(900):
                if not restarted:
                    first = device('exec-out', 'run-as', PACKAGE, 'cat', 'files/first-result.json', check=False)
                    if first.stdout.strip().startswith(b'{'):
                        proof = json.loads(first.stdout)
                        assert proof.get('platform') == 'Android' and proof.get('reply_received') and proof.get('world_goal_saved')
                        print('First REAL Android round trip passed; restarting from Keystore.', flush=True)
                        time.sleep(35)
                        (WORK / 'first-result.json').write_bytes(first.stdout)
                        device('shell', 'am', 'force-stop', PACKAGE)
                        # The plaintext setup file was consumed and deleted.
                        present = device('shell', 'run-as', PACKAGE, 'test', '-e', 'files/connection-test.json', check=False)
                        assert present.returncode != 0, 'QA bootstrap configuration was not removed'
                        encrypted = device('exec-out', 'run-as', PACKAGE, 'cat', 'no_backup/dot-connection').stdout
                        assert args.key_file.read_bytes().strip() not in encrypted, 'Device connection stored in plaintext'
                        device('shell', 'am', 'start', '-n', PACKAGE + '/com.godot.game.GodotAppLauncher')
                        restarted = True
                result = device('exec-out', 'run-as', PACKAGE, 'cat', 'files/live-result.json', check=False)
                if result.returncode == 0 and result.stdout.strip().startswith(b'{'):
                    proof = json.loads(result.stdout)
                    assert proof.get('platform') == 'Android' and proof.get('reply_received') and proof.get('world_goal_saved') and proof.get('keystore_reload')
                    (WORK / 'live-result.json').write_text(json.dumps(proof, indent=2))
                    print('REAL Android Dot reply and world action verified.', flush=True)
                    time.sleep(35)  # Dot may still check the action receipt.
                    (WORK / 'game-screen.png').write_bytes(device('exec-out', 'screencap', '-p').stdout)
                    for name in ['home.json', 'connection-health.json']:
                        data = device('exec-out', 'run-as', PACKAGE, 'cat', 'files/' + name).stdout
                        path = WORK / name
                        path.write_bytes(data)
                        path.chmod(0o600)
                    break
                if _ % 10 == 0:
                    logs = device('logcat', '-d', '-s', 'godot').stdout
                    (WORK / 'game.log').write_bytes(logs)
                    if b'SCRIPT ERROR' in logs or b'FATAL' in logs or b'ERROR: QA ' in logs:
                        raise RuntimeError('Android runtime error; inspect private game.log')
                time.sleep(1)
            else:
                raise RuntimeError('Actual Android round trip incomplete; inspect private logs')
        finally:
            config.clear()
            if emulator is not None:
                device('shell', 'am', 'force-stop', PACKAGE, check=False)
                device('uninstall', PACKAGE, check=False)
                device('emu', 'kill', check=False)
                try:
                    emulator.wait(timeout=20)
                except subprocess.TimeoutExpired:
                    emulator.terminate()
                    emulator.wait(timeout=10)
            device('kill-server', check=False)


if __name__ == '__main__':
    main()
