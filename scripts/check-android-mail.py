#!/usr/bin/env python3
"""Run shared native mail code on Android, with synthetic account fixtures.
Also probe Gmail TLS/greetings without authenticating or sending any mail.
Run under the project one-core/4-GiB aggregate resource scope.
"""
import importlib.util,json,os,pathlib,subprocess,tempfile,time
ROOT=pathlib.Path(__file__).resolve().parents[1];TOOLS=ROOT.parent/'.dotworld-tools';SDK=TOOLS/'android-sdk'
spec=importlib.util.spec_from_file_location('mail_wire',ROOT/'scripts/check-mail-transport.py');wire=importlib.util.module_from_spec(spec);spec.loader.exec_module(wire)
GODOT=wire.GODOT
JAVA='/var/home/linuxbrew/.linuxbrew/Cellar/openjdk@21/21.0.13.1/libexec'
env={**os.environ,'ANDROID_HOME':str(SDK),'ANDROID_AVD_HOME':str(TOOLS/'avds'),'ANDROID_ADB_SERVER_PORT':'5681','JAVA_HOME':JAVA}
adb=[str(SDK/'platform-tools/adb'),'-P','5681','-s','emulator-5564']
def call(*args,check=True):return subprocess.run(adb+list(args),env=env,capture_output=True,check=check,timeout=30)
(ROOT/'.data').mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=ROOT/'.data',prefix='android-mail-') as directory:
 project,fixtures=wire.prepare(directory,'10.0.2.2')
 jobs=json.loads((project/'fixture.json').read_text())
 jobs += [{'kind':'gmail-smtp-probe','host':'smtp.gmail.com','port':465},{'kind':'gmail-imap-probe','host':'imap.gmail.com','port':993}]
 (project/'fixture.json').write_text(json.dumps(jobs))
 preset=(ROOT/'native/export_presets.cfg').read_text().split('[preset.3]')[1].replace('preset.3','preset.0')
 preset=preset.replace('include_filter="licenses/*"','include_filter="fixture-ca.pem,fixture.json"')
 preset=preset.replace('package/unique_name="lol.luls.dotworld"','package/unique_name="lol.luls.dotworld.mailqa"')
 preset=preset.replace('export_path="../outputs/native-android/DotWorld.apk"','export_path="MailQA.apk"')
 (project/'export_presets.cfg').write_text('[preset.0]'+preset)
 signing=json.loads((TOOLS/'signing/dotworld-android.json').read_text())
 export_env=env.copy()
 for suffix,key in [('PATH','path'),('USER','user'),('PASSWORD','password')]:export_env['GODOT_ANDROID_KEYSTORE_RELEASE_'+suffix]=signing[key]
 result=subprocess.run([GODOT,'--headless','--verbose','--path',str(project),'--export-release','Android',str(project.parent/'DotWorldMailQA.apk')],env=export_env,capture_output=True,text=True,timeout=120)
 (ROOT/'.data/android-mail-export.log').write_text(result.stdout+result.stderr)
 if result.returncode or 'SCRIPT ERROR' in result.stdout+result.stderr:raise RuntimeError((result.stdout+result.stderr)[-7000:])
 print('Android mail QA APK exported.',flush=True)
 # Export a second isolated APK from the actual game project to exercise chat,
 # bounded commands and local persistence on Android, not just the wire library.
 game_apk=project.parent/'DotWorldAndroidMailGameQA.apk'
 presets_path=ROOT/'native/export_presets.cfg'
 original_presets=presets_path.read_text()
 project_path=ROOT/'native/project.godot'
 original_project=project_path.read_text()
 qa_script=ROOT/'native/_generated_mail_qa.gd'
 qa_scene=ROOT/'native/_generated_mail_qa.tscn'
 if qa_script.exists() or qa_scene.exists():raise RuntimeError('Generated QA scene already exists')
 qa_code=(ROOT/'native/mail_checks.gd').read_text().replace('extends SceneTree','extends Node').replace("func _initialize():call_deferred('run')","func _ready():call_deferred('run')").replace('root.add_child','get_tree().root.add_child').replace('await process_frame','await get_tree().process_frame').replace('quit(', 'get_tree().quit(')
 game_preset=preset.replace('preset.0','preset.4').replace('name="Android"','name="Android Mail Game QA"').replace('lol.luls.dotworld.mailqa','lol.luls.dotworld.mailgameqa').replace('include_filter="fixture-ca.pem,fixture.json"','include_filter="licenses/*"')
 game_preset += '\ncommand_line/extra_args="--script res://mail_checks.gd -- --chapter-check"\n'
 try:
  presets_path.write_text(original_presets+'\n[preset.4]'+game_preset)
  qa_script.write_text(qa_code)
  qa_scene.write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://_generated_mail_qa.gd" id="1"]\n[node name="MailQA" type="Node"]\nscript=ExtResource("1")\n')
  project_path.write_text(original_project.replace('run/main_scene="res://main.tscn"','run/main_scene="res://_generated_mail_qa.tscn"'))
  game_export=subprocess.run([GODOT,'--headless','--path',str(ROOT/'native'),'--export-release','Android Mail Game QA',str(game_apk)],env=export_env,capture_output=True,text=True,timeout=180)
  (ROOT/'.data/android-mail-game-export.log').write_text(game_export.stdout+game_export.stderr)
  if game_export.returncode or 'SCRIPT ERROR' in game_export.stdout+game_export.stderr:raise RuntimeError((game_export.stdout+game_export.stderr)[-6000:])
 finally:
  presets_path.write_text(original_presets)
  project_path.write_text(original_project)
  for path in [qa_script,qa_scene,pathlib.Path(str(qa_script)+'.uid')]:path.unlink(missing_ok=True)
 print('Actual Android game mail-integration QA APK exported.',flush=True)
 call('start-server')
 emulator=None
 with (ROOT/'.data/android-mail-emulator.log').open('w') as log:
  try:
   # Refuse to reuse an unrelated running emulator or device.
   if b'emulator-5564\tdevice' in call('devices').stdout:raise RuntimeError('QA emulator port already occupied')
   emulator=subprocess.Popen([str(SDK/'emulator/emulator'),'-avd','dotworld-qa','-port','5564','-no-window','-no-audio','-no-snapshot','-no-boot-anim','-cores','1','-memory','1536','-gpu','host','-feature','-Vulkan'],env=env,stdout=log,stderr=log)
   for _ in range(120):
    if emulator.poll() is not None:raise RuntimeError('QA emulator exited')
    if call('shell','getprop','sys.boot_completed',check=False).stdout.strip()==b'1':break
    time.sleep(1)
   else:raise RuntimeError('Android boot timeout')
   call('root',check=False)
   for _ in range(30):
    if call('shell','getprop','sys.boot_completed',check=False).stdout.strip()==b'1':break
    time.sleep(1)
   call('install','-r',str(project.parent/'DotWorldMailQA.apk'))
   call('shell','rm','-f','/data/user/0/lol.luls.dotworld.mailqa/files/mail-fixture-result.json')
   call('logcat','-c')
   call('shell','am','start','-n','lol.luls.dotworld.mailqa/com.godot.game.GodotAppLauncher')
   results=None
   for _ in range(100):
    data=call('shell','cat','/data/user/0/lol.luls.dotworld.mailqa/files/mail-fixture-result.json',check=False).stdout
    if data.strip().startswith(b'['):
     results=json.loads(data);break
    time.sleep(1)
   logcat=call('logcat','-d').stdout.decode(errors='replace')
   (ROOT/'.data/android-mail-logcat.txt').write_text(logcat)
   if results is None:raise RuntimeError('Android mail QA timed out; inspect private logcat.')
   (ROOT/'.data/android-mail-results.json').write_text(json.dumps(results,indent=2))
   wire.verify(results)
   for fixture in fixtures:fixture.finish()
   for row in results:
    if row['kind'].startswith('gmail-'):assert row['result'].get('tls_and_greeting'),row
   print('Android Gmail SMTP+IMAP verified TLS and greeting passed, without mail credentials or sending.',flush=True)
   call('install','-r',str(game_apk))
   call('shell','rm','-f','/data/user/0/lol.luls.dotworld.mailgameqa/files/mail-checks-result.json')
   call('shell','am','start','-n','lol.luls.dotworld.mailgameqa/com.godot.game.GodotAppLauncher')
   game_result=None
   for _ in range(100):
    data=call('shell','cat','/data/user/0/lol.luls.dotworld.mailgameqa/files/mail-checks-result.json',check=False).stdout
    if data.strip().startswith(b'{'):game_result=json.loads(data);break
    time.sleep(1)
   (ROOT/'.data/android-mail-game-logcat.txt').write_bytes(call('logcat','-d').stdout)
   if game_result is None:raise RuntimeError('Android game mail checks timed out; inspect private logcat.')
   assert game_result['failed']==0 and game_result['synthetic_only'],game_result
   (ROOT/'.data/android-mail-game-results.json').write_text(json.dumps(game_result,indent=2))
   print('Actual Android game mail integration checks passed: '+str(game_result['passed'])+' (synthetic replies only).',flush=True)
  finally:
   if emulator is not None:
    call('shell','am','force-stop','lol.luls.dotworld.mailgameqa',check=False)
    call('uninstall','lol.luls.dotworld.mailgameqa',check=False)
    call('shell','am','force-stop','lol.luls.dotworld.mailqa',check=False)
    call('uninstall','lol.luls.dotworld.mailqa',check=False)
    call('emu','kill',check=False)
    try:emulator.wait(timeout=15)
    except subprocess.TimeoutExpired:emulator.terminate();emulator.wait(timeout=10)
   call('kill-server',check=False)
