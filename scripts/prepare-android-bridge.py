#!/usr/bin/env python3
"""Build the small Java bridge AAR and prepare Godot's official Gradle template.

Invoke inside the project's one-core resource scope. No keys/network service are
needed. Engine templates and SDK remain in the allowed local tools directory.
"""
import os
from pathlib import Path
import subprocess
import zipfile

ROOT = Path(__file__).resolve().parents[1]
TOOLS = ROOT.parent / '.dotworld-tools'
SDK = TOOLS / 'android-sdk'
JAVA = Path(os.environ.get('JAVA_HOME', '/var/home/linuxbrew/.linuxbrew/Cellar/openjdk@21/21.0.13.1/libexec'))
SOURCE = ROOT / 'android-bridge'
BUILD = SOURCE / 'build'
TEMPLATE = TOOLS / 'templates-4.6.3/templates/android_source.zip'
ANDROID_BUILD = ROOT / 'native/android/build'


def prepare():
    if not TEMPLATE.is_file():
        raise SystemExit('Install the official Godot 4.6.3 android_source.zip in the local tools directory first.')
    if not (ANDROID_BUILD / 'build.gradle').is_file():
        ANDROID_BUILD.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(TEMPLATE) as archive:
            archive.extractall(ANDROID_BUILD)
    (ROOT / 'native/android/.build_version').write_text('4.6.3.stable')
    (ROOT / 'native/android/.gdignore').touch()
    (ANDROID_BUILD / 'gradlew').chmod(0o755)
    properties = ANDROID_BUILD / 'gradle.properties'
    settings = {
        'org.gradle.jvmargs': '-Xmx1536m -Dfile.encoding=UTF-8',
        'org.gradle.workers.max': '1',
        'org.gradle.parallel': 'false',
        'org.gradle.daemon': 'false',
        'kotlin.compiler.execution.strategy': 'in-process',
    }
    lines = [line for line in properties.read_text().splitlines()
             if line.split('=', 1)[0].strip() not in settings]
    properties.write_text('\n'.join(lines + [f'{key}={value}' for key, value in settings.items()]) + '\n')
    (ANDROID_BUILD / 'local.properties').write_text('sdk.dir=' + str(SDK) + '\n')
    BUILD.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(ANDROID_BUILD / 'libs/release/godot-lib.template_release.aar') as archive:
        (BUILD / 'godot-classes.jar').write_bytes(archive.read('classes.jar'))
    classes = BUILD / 'classes'
    # Remove stale classes from this generated directory only.
    import shutil
    if classes.exists():
        shutil.rmtree(classes)
    classes.mkdir()
    subprocess.run([str(JAVA / 'bin/javac'), '-encoding', 'UTF-8', '-source', '17', '-target', '17',
                    '-classpath', os.pathsep.join([str(SDK / 'platforms/android-35/android.jar'), str(BUILD / 'godot-classes.jar')]),
                    '-d', str(classes), *map(str, sorted((SOURCE / 'src').rglob('*.java')))], check=True)
    with zipfile.ZipFile(BUILD / 'classes.jar', 'w', zipfile.ZIP_DEFLATED) as archive:
        for path in sorted(classes.rglob('*.class')):
            archive.write(path, path.relative_to(classes))
    output = ROOT / 'native/addons/dot_android/bin/DotWorldBridge.aar'
    output.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(output, 'w', zipfile.ZIP_DEFLATED) as archive:
        archive.write(SOURCE / 'AndroidManifest.xml', 'AndroidManifest.xml')
        archive.write(BUILD / 'classes.jar', 'classes.jar')
        archive.writestr('R.txt', '')
        for path in sorted((SOURCE / 'res').rglob('*')):
            if path.is_file():
                archive.write(path, path.relative_to(SOURCE))
    print('Built Android ChatGPT bridge AAR; Gradle limited to one worker and 1536 MiB heap.')


if __name__ == '__main__':
    prepare()
