#!/usr/bin/env python3
"""Stage desktop/APK exports from explicit inputs, never local saves or keys."""
import hashlib,re,shutil,zipfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
VERSION=re.search(r'^config/version="([^"]+)"',(ROOT/'native/project.godot').read_text(),re.M)[1]
RELEASES=ROOT/'outputs/releases'

def package(platform,files,readme,launch=None):
 name=f'DotWorld-{VERSION}-{platform}'
 target=RELEASES/name
 if target.exists():shutil.rmtree(target)
 target.mkdir(parents=True)
 for src,dst in files:
  if dst=='APP':
   with zipfile.ZipFile(src) as z:
    for info in z.infolist():
     path=Path(info.filename)
     assert not path.is_absolute() and '..' not in path.parts
     if info.is_dir():continue
     out=target/path;out.parent.mkdir(parents=True,exist_ok=True);out.write_bytes(z.read(info));out.chmod((info.external_attr>>16)&0o777 or 0o644)
  else:shutil.copy2(src,target/dst)
 (target/'README.txt').write_text(readme)
 shutil.copytree(ROOT/'native/licenses',target/'licenses')
 if launch:(target/'.itch.toml').write_text(launch)
 actual=[p for p in target.rglob('*') if p.is_file()]
 assert not any(p.name in ['home.json','dotlink-key'] or p.suffix in ['.keystore','.jks','.py'] for p in actual)
 archive=RELEASES/(name+'.zip')
 with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=1) as z:
  for p in sorted(actual):z.write(p,name+'/'+p.relative_to(target).as_posix())
 digest=hashlib.file_digest(archive.open('rb'),'sha256').hexdigest()
 archive.with_suffix('.zip.sha256').write_text(digest+'  '+archive.name+'\n')
 print(archive.name,archive.stat().st_size,len(actual),'files')

COMMON=f'''Dot World {VERSION} — early prototype\n\nExplore Homegrove, personalize your Dot and cottage, complete neighbor requests,\ncook, care, earn badges and enter the three-court Prism Isles puzzle world.\nThe luls splash and footless animated Dot are included.\n\nThis platform currently supports local gameplay and local saves.\nActual ChatGPT Dot chat/task handoff currently requires the Linux/X11 desktop\nbridge. It is not included on this platform. No simulated AI replies are used.\nCloud save sync, multiplayer and the Android widget are not implemented.\nDo not overwrite or publish your private saves. Credits are in licenses/.\n'''
if __name__=='__main__':
 package('windows-x86_64',[(ROOT/'outputs/native-windows/DotWorld.exe','DotWorld.exe'),(ROOT/'outputs/native-windows/DotWorld.pck','DotWorld.pck')],COMMON+'''\nWindows x64: extract the whole folder and run DotWorld.exe.\nWASD/arrows move; click ground/objects to walk/use; E interacts; Shift runs.\nRight/middle drag rotates; wheel zooms. Close minimizes when the tray is ready;\nclick the Dot tray icon to restore. Connect > Settings contains Quit.\nSaves: %APPDATA%/Godot/app_userdata/Dot World/home.json.\nUnsigned early build; native Windows runtime has not been tested on this PC.\n''','[[actions]]\nname="Play"\npath="DotWorld.exe"\nplatform="windows"\n')
 package('macos-universal',[(ROOT/'outputs/native-macos/DotWorld.zip','APP')],COMMON+'''\nmacOS Intel and Apple Silicon: extract, then open Dot World.app.\nWASD/arrows move; click ground/objects to walk/use; E interacts; Shift runs.\nRight/middle drag rotates; wheel zooms. Click the menu-bar Dot to restore.\nSaves: ~/Library/Application Support/Godot/app_userdata/Dot World/home.json.\nAd-hoc signed, NOT Apple notarized. Gatekeeper may block a downloaded copy.\nNo Apple Developer certificate was used. Review the source before allowing\nthis beta in System Settings > Privacy & Security. Do not disable Gatekeeper.\nThe bundle was exported and inspected on Linux, not run on a Mac.\n''','[[actions]]\nname="Play"\npath="Dot World.app"\nplatform="osx"\n')
 package('android',[(ROOT/'outputs/native-android/DotWorld.apk','DotWorld.apk')],COMMON+'''\nAndroid 7+ (arm64-v8a or x86_64), landscape, OpenGL ES 3 graphics required.\nInstall DotWorld.apk through Android's package installer. This is a signed\nrelease APK distributed directly on itch.io, not a Play Store app.\nTap ground to walk, tap objects to use. The arrow pad moves Dot; Use interacts\nwith nearby outdoor/puzzle objects. Camera buttons rotate, tilt and zoom.\nChat starts collapsed; tap + to expand. Back closes menus, then saves/quits.\nSaves are private app data, retained when updating with the same signing key.\nUninstalling deletes those saves. No storage/account permissions are requested.\n''')
