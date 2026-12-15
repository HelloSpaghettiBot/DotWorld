#!/usr/bin/env python3
"""Verify the native bridge and genuine ChatGPT launch in a separate emulator.

Run sequentially under CPUQuota=100%, MemoryMax=4G, MemorySwapMax=512M.
Requires the Google APIs API35 image, signed game APK and original, verified
ChatGPT APK splits already installed in the private tools directory. Does not
log in, send messages, or treat synthetic parser checks as an actual Dot reply.
"""
import json
import os
from pathlib import Path
import re
import subprocess
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT.parent / '.dotworld-tools'
SDK = TOOLS / 'android-sdk'
JAVA = Path(os.environ.get('JAVA_HOME', '/var/home/linuxbrew/.linuxbrew/Cellar/openjdk@21/21.0.13.1/libexec'))
BUILD_TOOLS = SDK / 'build-tools/35.0.1'
AVD = 'dotworld-chatgpt-qa'
WORK = ROOT / '.data/android-app-bridge-qa'
env = {**os.environ, 'JAVA_HOME': str(JAVA), 'ANDROID_HOME': str(SDK),
       'ANDROID_AVD_HOME': str(TOOLS / 'avds'), 'ANDROID_USER_HOME': str(TOOLS / 'android-user'),
       'ANDROID_ADB_SERVER_PORT': '5681'}
env['PATH'] = str(JAVA / 'bin') + os.pathsep + env['PATH']
adb = [str(SDK / 'platform-tools/adb'), '-P', '5681', '-s', 'emulator-5564']
env['GRADLE_USER_HOME'] = str(TOOLS / 'gradle-cache')


def run(args, *, timeout=120, check=True, extra_env=None):
    return subprocess.run(list(map(str, args)), env=extra_env or env, capture_output=True,
                          timeout=timeout, check=check)


def device(*args, check=True, timeout=30):
    return run(adb + list(args), check=check, timeout=timeout)


def prepare_instrumentation():
    WORK.mkdir(parents=True, exist_ok=True)
    classes = WORK / 'classes'
    classes.mkdir(exist_ok=True)
    android_jar = SDK / 'platforms/android-35/android.jar'
    target_classes = ROOT / 'android-bridge/build/classes.jar'
    godot_classes = ROOT / 'android-bridge/build/godot-classes.jar'
    cp = os.pathsep.join(map(str, [android_jar, target_classes, godot_classes]))
    run([JAVA / 'bin/javac', '-source', '17', '-target', '17', '-cp', cp,
         '-d', classes, ROOT / 'android-bridge/tests/BridgeInstrumentation.java'])
    jar = WORK / 'qa.jar'
    with zipfile.ZipFile(jar, 'w', zipfile.ZIP_DEFLATED) as archive:
        for path in classes.rglob('*.class'):
            archive.write(path, path.relative_to(classes))
    manifest = WORK / 'AndroidManifest.xml'
    manifest.write_text('''<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="lol.luls.dotworld.bridgeqa">
<uses-sdk android:minSdkVersion="24" android:targetSdkVersion="35"/>
<application android:label="Dot bridge QA"/>
<instrumentation android:name="lol.luls.dotworld.bridge.BridgeInstrumentation" android:targetPackage="lol.luls.dotworld"/>
</manifest>''')
    unsigned = WORK / 'qa-unsigned.apk'
    run([BUILD_TOOLS / 'aapt2', 'link', '-I', android_jar, '--manifest', manifest, '-o', unsigned])
    dex = WORK / 'dex'
    dex.mkdir(exist_ok=True)
    run([BUILD_TOOLS / 'd8', '--min-api', '24', '--lib', android_jar,
         '--classpath', target_classes, '--classpath', godot_classes, '--output', dex, jar])
    with zipfile.ZipFile(unsigned, 'a', zipfile.ZIP_DEFLATED) as archive:
        archive.write(dex / 'classes.dex', 'classes.dex')
    aligned = WORK / 'qa-aligned.apk'
    run([BUILD_TOOLS / 'zipalign', '-f', '4', unsigned, aligned])
    signing = json.loads((TOOLS / 'signing/dotworld-android.json').read_text())
    sign_env = {**env, 'DOTWORLD_SIGN_PASSWORD': signing['password']}
    output = WORK / 'DotBridgeQA.apk'
    run([BUILD_TOOLS / 'apksigner', 'sign', '--ks', signing['path'], '--ks-key-alias', signing['user'],
         '--ks-pass', 'env:DOTWORLD_SIGN_PASSWORD', '--key-pass', 'env:DOTWORLD_SIGN_PASSWORD',
         '--out', output, aligned], extra_env=sign_env)
    return output


def build_game_qa():
    """Run the same integration checks in the real Android Godot runtime."""
    project = ROOT / 'native/project.godot'
    presets = ROOT / 'native/export_presets.cfg'
    original_project, original_presets = project.read_text(), presets.read_text()
    script = ROOT / 'native/_generated_app_bridge_qa.gd'
    scene = ROOT / 'native/_generated_app_bridge_qa.tscn'
    if script.exists() or scene.exists():
        raise RuntimeError('Generated Android QA scene already exists')
    code = (ROOT / 'native/android_bridge_checks.gd').read_text()
    code = code.replace('extends SceneTree', 'extends Node').replace("func _initialize():call_deferred('run')", "func _ready():call_deferred('run')")
    code = code.replace('root.add_child', 'get_tree().root.add_child').replace('await process_frame', 'await get_tree().process_frame').replace('quit(', 'get_tree().quit(')
    preset = '[preset.4]' + original_presets.split('[preset.3]')[1].replace('preset.3', 'preset.4')
    preset = preset.replace('name="Android"', 'name="Android App Bridge QA"').replace('lol.luls.dotworld"', 'lol.luls.dotworld.appbridgeqa"')
    preset += '\ncommand_line/extra_args="-- --chapter-check"\n'
    output = WORK / 'DotWorldAppBridgeGameQA.apk'
    signing = json.loads((TOOLS / 'signing/dotworld-android.json').read_text())
    export_env = env.copy()
    for suffix, key in [('PATH', 'path'), ('USER', 'user'), ('PASSWORD', 'password')]:
        export_env['GODOT_ANDROID_KEYSTORE_RELEASE_' + suffix] = signing[key]
    try:
        script.write_text(code)
        scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://_generated_app_bridge_qa.gd" id="1"]\n[node name="AppBridgeQA" type="Node"]\nscript=ExtResource("1")\n')
        project.write_text(original_project.replace('run/main_scene="res://main.tscn"', 'run/main_scene="res://_generated_app_bridge_qa.tscn"'))
        presets.write_text(original_presets + '\n' + preset)
        result = run([TOOLS / 'godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64', '--headless', '--path', ROOT / 'native',
                      '--export-release', 'Android App Bridge QA', output], extra_env=export_env, timeout=600)
        logs = result.stdout + result.stderr
        (WORK / 'game-qa-export.log').write_bytes(logs)
        assert b'SCRIPT ERROR' not in logs and output.is_file(), 'QA APK export failed; inspect private log'
    finally:
        project.write_text(original_project)
        presets.write_text(original_presets)
        for path in (script, scene, Path(str(script) + '.uid')):
            path.unlink(missing_ok=True)
    print('Exported isolated Android game integration QA APK.', flush=True)
    return output


def prepare_avd():
    directory = TOOLS / 'avds' / (AVD + '.avd')
    directory.mkdir(exist_ok=True)
    path = directory / 'config.ini'
    if not path.exists():
        settings = {}
        for line in (TOOLS / 'avds/dotworld-qa.avd/config.ini').read_text().splitlines():
            if '=' in line:
                key, value = line.split('=', 1)
                settings[key] = value
        settings.update({'AvdId': AVD, 'avd.name': AVD, 'image.sysdir.1': 'system-images/android-35/google_apis/x86_64/',
                         'tag.id': 'google_apis', 'tag.ids': 'google_apis', 'tag.display': 'Google APIs',
                         'hw.cpu.ncore': '1', 'hw.ramSize': '1536', 'hw.gpu.mode': 'host',
                         'hw.lcd.width': '720', 'hw.lcd.height': '1280', 'hw.lcd.density': '240',
                         'disk.dataPartition.size': '4G', 'showDeviceFrame': 'no'})
        path.write_text('\n'.join(f'{key}={value}' for key, value in settings.items()) + '\n')
    (directory.parent / (AVD + '.ini')).write_text(f'avd.ini.encoding=UTF-8\npath={directory}\ntarget=android-35\n')


def instrument(installed):
    result = device('shell', 'am', 'instrument', '-w', '-e', 'chatgpt', str(installed).lower(),
                    'lol.luls.dotworld.bridgeqa/lol.luls.dotworld.bridge.BridgeInstrumentation', timeout=90)
    output = result.stdout.decode(errors='replace')
    (WORK / ('instrument-installed.txt' if installed else 'instrument-no-app.txt')).write_text(output)
    assert 'INSTRUMENTATION_CODE: -1' in output and 'failure=' not in output, output
    count = re.search(r'passed=(\d+)', output)
    assert count, output
    print('Native Android bridge checks:', count[1], 'passed; ChatGPT installed:', installed, flush=True)
    return int(count[1])


def main():
    qa_apk = prepare_instrumentation()
    game_qa_apk = build_game_qa()
    prepare_avd()
    split_dir = TOOLS / 'chatgpt-android-qa'
    splits = [split_dir / name for name in ('com.openai.chatgpt.apk', 'config.arm64_v8a.apk', 'config.en.apk', 'config.xxhdpi.apk')]
    trusted = 'b24f4bfbb3cf293f938703b9d87027c1102cc36dc4fa206910e08927db40473c'
    for apk in splits:
        result = run([BUILD_TOOLS / 'apksigner', 'verify', '--print-certs', apk]).stdout.decode()
        assert f'Signer #1 certificate SHA-256 digest: {trusted}' in result, 'Untrusted ChatGPT APK split'
    print('All ChatGPT splits match OpenAI production signing certificate.', flush=True)
    emulator = None
    with (WORK / 'emulator.log').open('wb') as log:
        try:
            if b'emulator-5564\tdevice' in device('devices').stdout:
                raise RuntimeError('QA emulator port already occupied; refusing to reuse it')
            emulator = subprocess.Popen([str(SDK / 'emulator/emulator'), '-avd', AVD, '-port', '5564',
                '-no-window', '-no-audio', '-no-snapshot', '-no-boot-anim', '-cores', '1', '-memory', '1536',
                '-gpu', 'host', '-feature', '-Vulkan'], env=env, stdout=log, stderr=log)
            for _ in range(240):
                if emulator.poll() is not None:
                    raise RuntimeError('QA emulator exited; inspect private emulator log')
                if device('shell', 'getprop', 'sys.boot_completed', check=False).stdout.strip() == b'1':
                    break
                time.sleep(1)
            else:
                raise RuntimeError('QA Android boot timeout')
            device('logcat', '-c')
            device('install', '-r', str(ROOT / 'outputs/native-android/DotWorld.apk'), timeout=90)
            device('install', '-r', str(qa_apk))
            device('uninstall', 'com.openai.chatgpt', check=False)
            absent_checks = instrument(False)
            device('install-multiple', '-r', *map(str, splits), timeout=120)
            present_checks = instrument(True)
            device('install', '-r', str(game_qa_apk), timeout=90)
            device('logcat', '-c')
            device('shell', 'am', 'start', '-n', 'lol.luls.dotworld.appbridgeqa/com.godot.game.GodotAppLauncher')
            for _ in range(90):
                qa_log = device('logcat', '-d').stdout.decode(errors='replace')
                if 'Android app-bridge checks: 29 passed, 0 failed' in qa_log:
                    break
                if 'SCRIPT ERROR' in qa_log or 'FATAL EXCEPTION' in qa_log:
                    raise RuntimeError('Android integration QA runtime error; inspect private log')
                time.sleep(1)
            else:
                (WORK / 'game-qa-logcat.txt').write_text(qa_log)
                raise RuntimeError('Android integration QA did not finish')
            (WORK / 'game-qa-logcat.txt').write_text(qa_log)
            print('Android game chat/action/save/cancel checks: 29 passed (synthetic only).', flush=True)
            device('logcat', '-c')
            device('shell', 'am', 'start', '-n', 'lol.luls.dotworld/com.godot.game.GodotAppLauncher')
            time.sleep(35)
            assert device('shell', 'pidof', 'lol.luls.dotworld', check=False).stdout.strip(), 'Game did not stay running'
            game_log = device('logcat', '-d').stdout.decode(errors='replace')
            (WORK / 'game-logcat.txt').write_text(game_log)
            assert 'SCRIPT ERROR' not in game_log and 'FATAL EXCEPTION' not in game_log, 'Game runtime error: inspect private game log'
            device('shell', 'am', 'force-stop', 'lol.luls.dotworld')
            device('shell', 'am', 'start', '-a', 'android.intent.action.VIEW', '-d', 'https://chatgpt.com/dots', '-p', 'com.openai.chatgpt')
            time.sleep(20)
            device('shell', 'uiautomator', 'dump', '/sdcard/dot-chatgpt-ui.xml', check=False, timeout=45)
            ui = device('shell', 'cat', '/sdcard/dot-chatgpt-ui.xml', check=False).stdout
            (WORK / 'chatgpt-ui.xml').write_bytes(ui)
            (WORK / 'chatgpt-screen.png').write_bytes(device('exec-out', 'screencap', '-p').stdout)
            # Save observations, never infer a real reply from a signed APK launch.
            evidence = {'absent_app_checks': absent_checks, 'installed_app_checks': present_checks, 'android_game_checks': 29,
                        'game_runtime_started': True, 'actual_dot_roundtrip': False,
                        'chatgpt_ui_available': b'com.openai.chatgpt' in ui,
                        'signin_expected': True, 'signed_in': False}
            (ROOT / '.data/android-app-bridge-results.json').write_text(json.dumps(evidence, indent=2))
            print(json.dumps(evidence), flush=True)
        finally:
            if emulator is not None:
                device('shell', 'am', 'force-stop', 'lol.luls.dotworld', check=False)
                device('shell', 'am', 'force-stop', 'com.openai.chatgpt', check=False)
                device('uninstall', 'lol.luls.dotworld.bridgeqa', check=False)
                device('uninstall', 'lol.luls.dotworld.appbridgeqa', check=False)
                device('emu', 'kill', check=False)
                try:
                    emulator.wait(timeout=15)
                except subprocess.TimeoutExpired:
                    emulator.terminate()
                    emulator.wait(timeout=10)
            device('kill-server', check=False)


if __name__ == '__main__':
    main()
