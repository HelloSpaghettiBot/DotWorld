#!/usr/bin/env python3
"""Export a release APK; signing material stays in the private local tools store."""
import json,os,secrets,subprocess,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
TOOLS=ROOT.parent/'.dotworld-tools'
JAVA=Path(os.environ.get('JAVA_HOME','/var/home/linuxbrew/.linuxbrew/Cellar/openjdk@21/21.0.13.1/libexec'))
SIGN=TOOLS/'signing';SIGN.mkdir(exist_ok=True,mode=0o700)
CONFIG=SIGN/'dotworld-android.json'
if not CONFIG.exists():
 config={'path':str(SIGN/'dotworld-android.keystore'),'user':'dotworld','password':secrets.token_hex(24)}
 env=os.environ.copy();env['DOTWORLD_SIGN_PASSWORD']=config['password']
 subprocess.run([str(JAVA/'bin/keytool'),'-genkeypair','-keystore',config['path'],'-alias',config['user'],'-keyalg','RSA','-keysize','3072','-validity','10000','-dname','CN=Dot World, O=Luls, C=US','-storepass:env','DOTWORLD_SIGN_PASSWORD','-keypass:env','DOTWORLD_SIGN_PASSWORD'],env=env,check=True)
 Path(config['path']).chmod(0o600)
 with CONFIG.open('x') as f:json.dump(config,f)
 CONFIG.chmod(0o600)
config=json.loads(CONFIG.read_text())
env=os.environ.copy()
for suffix,key in [('PATH','path'),('USER','user'),('PASSWORD','password')]:env['GODOT_ANDROID_KEYSTORE_RELEASE_'+suffix]=config[key]
env['JAVA_HOME']=str(JAVA)
env['ANDROID_HOME']=str(TOOLS/'android-sdk')
env['GRADLE_USER_HOME']=str(TOOLS/'gradle-cache')
env['ANDROID_USER_HOME']=str(TOOLS/'android-user')
subprocess.run(['python3',str(ROOT/'scripts/prepare-android-bridge.py')],env=env,check=True)
godot=os.environ.get('GODOT_BIN',str(TOOLS/'godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64'))
subprocess.run([godot,'--headless','--path',str(ROOT/'native'),'--export-release','Android',str(ROOT/'outputs/native-android/DotWorld.apk')],env=env,check=True)
badging=subprocess.check_output([str(TOOLS/'android-sdk/build-tools/35.0.1/aapt2'),'dump','badging',str(ROOT/'outputs/native-android/DotWorld.apk')],env=env,text=True)
permissions=set(re.findall(r"^uses-permission: name='([^']+)'",badging,re.M))
if permissions!={'android.permission.INTERNET'}:
 raise SystemExit('Unexpected Android permissions: '+', '.join(sorted(permissions)))
print('Android release permission gate passed: INTERNET only.')
