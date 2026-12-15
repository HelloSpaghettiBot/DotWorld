#!/usr/bin/env python3
"""Stage desktop/APK exports from explicit inputs, never local saves or keys."""
import hashlib,re,shutil,zipfile,sys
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
ANDROID_CONNECTION="\nAndroid experimental actual-Dot connection:\n1. Install the official ChatGPT app, sign in to YOUR account and set up YOUR Dot.\n   The game requires Android 7+; the current ChatGPT app requires Android 10+.\n2. In Dot World, open Connect > Enable ChatGPT bridge. Read the local consent\n   dialog, then enable Dot World in Android Accessibility Settings.\n   Sideloaded apps may require App info > menu > Allow restricted settings\n   before Android lets you enable the service. Enable only if you trust this build.\n3. Write in the game chat. ChatGPT opens its Dot screen and the bridge prepares\n   your message in an empty supported message box. Check it is YOUR Dot, review\n   the message and tap Send in ChatGPT yourself. Existing drafts stay untouched.\n4. Wait for Dot's complete structured reply, then return to Dot World. A matching\n   reply should appear in chat and above the avatar; allowed actions enter the\n   normal game queue. No desktop PC, developer server or email account is used.\n5. To stop, use Connect > Stop waiting or Disconnect app bridge; disable the\n   Accessibility service in Android Settings to revoke Android access entirely.\n\nEXPERIMENTAL: the signed-in actual-Dot round trip is awaiting physical testing.\nEnglish composer detection only; app layout, Dot availability and sign-in matter.\nIf the message box is not recognized, use Connect > Copy pending game message,\nthen open your actual Dot, paste, review and send in ChatGPT yourself.\nThis is a visible-app handoff, not background chat, streaming voice, automatic\noutside-task tracking or an Android home-screen widget. No account tokens,\npasswords or other apps are read. Game chat and progress remain local.\nUpdate over the previous APK using the same signing key to preserve app data;\nuninstalling deletes the save. No storage/account permissions are requested;\nAccessibility access is optional and explicitly enabled for the app bridge.\n"
if __name__=='__main__':
 selected=set(sys.argv[1:] or ['windows-x86_64','macos-universal','android'])
 if not selected<={'windows-x86_64','macos-universal','android'}:raise SystemExit('Unknown release platform')
 if 'windows-x86_64' in selected:package('windows-x86_64',[(ROOT/'outputs/native-windows/DotWorld.exe','DotWorld.exe'),(ROOT/'outputs/native-windows/DotWorld.pck','DotWorld.pck')],COMMON+'''\nWindows x64: extract the whole folder and run DotWorld.exe.\nWASD/arrows move; click ground/objects to walk/use; E interacts; Shift runs.\nRight/middle drag rotates; wheel zooms. Close minimizes when the tray is ready;\nclick the Dot tray icon to restore. Connect > Settings contains Quit.\nSaves: %APPDATA%/Godot/app_userdata/Dot World/home.json.\nUnsigned early build; native Windows runtime has not been tested on this PC.\n''','[[actions]]\nname="Play"\npath="DotWorld.exe"\nplatform="windows"\n')
 if 'macos-universal' in selected:package('macos-universal',[(ROOT/'outputs/native-macos/DotWorld.zip','APP')],COMMON+'''\nmacOS Intel and Apple Silicon: extract, then open Dot World.app.\nWASD/arrows move; click ground/objects to walk/use; E interacts; Shift runs.\nRight/middle drag rotates; wheel zooms. Click the menu-bar Dot to restore.\nSaves: ~/Library/Application Support/Godot/app_userdata/Dot World/home.json.\nAd-hoc signed, NOT Apple notarized. Gatekeeper may block a downloaded copy.\nNo Apple Developer certificate was used. Review the source before allowing\nthis beta in System Settings > Privacy & Security. Do not disable Gatekeeper.\nThe bundle was exported and inspected on Linux, not run on a Mac.\n''','[[actions]]\nname="Play"\npath="Dot World.app"\nplatform="osx"\n')
 if 'android' in selected:package('android',[(ROOT/'outputs/native-android/DotWorld.apk','DotWorld.apk')],COMMON.replace('This platform currently supports local gameplay and local saves.\nActual ChatGPT Dot chat/task handoff currently requires the Linux/X11 desktop\nbridge. It is not included on this platform. No simulated AI replies are used.', 'Android includes an experimental handoff to your actual signed-in ChatGPT Dot.\nA real-account round trip remains unverified; see the setup steps below.\nNo simulated AI replies are used.')+ANDROID_CONNECTION+'''\nAndroid 7+ (arm64-v8a or x86_64), landscape, OpenGL ES 3 graphics required.\nInstall DotWorld.apk through Android's package installer. This is a signed\nrelease APK distributed directly on itch.io, not a Play Store app.\nLandscape fullscreen fills wide screens, with notch-safe HUD placement.\nLeft thumbstick moves; Use interacts nearby; Hop bounces in Homegrove.\nSwipe the world to look; pinch to zoom; tap ground or objects to walk/use.\nTop bar: Chat opens the translucent conversation; Dress customizes Dot;\nMenu opens worlds, care, trails, badges, connection and settings.\nMenu > Touch controls & settings adjusts opacity, size, edge spacing, camera\nsensitivity and left-handed placement. Back closes menus, then saves/quits.\nSaves are private app data, retained when updating with the same signing key.\nUninstalling deletes those saves. Optional Accessibility access is described above.\n''')
