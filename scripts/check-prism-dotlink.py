#!/usr/bin/env python3
"""Exercise real native Prism movement, switches, receipts and restart state."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import urllib.request
import uuid

ROOT = Path(__file__).resolve().parents[1]
GODOT = os.environ.get('GODOT_BIN', '/run/media/Luls/SURFACE_DATA/Projects/.dotworld-tools/godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64')


def wait_for(function, seconds=30):
    end=time.monotonic()+seconds
    while time.monotonic()<end:
        result=function()
        if result:return result
        time.sleep(.15)
    raise AssertionError('Prism integration timeout')


(ROOT/'.data').mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=ROOT/'.data', prefix='prism-dotlink-') as directory:
    data=Path(directory)
    # Initial QA state; no owner conversation or real-Dot impersonation.
    home={'state':{'name':'QA Dot','xp':25,'coins':30,'bond':0,'food':80,'joy':80,'energy':80,'color':'#a6d9bd','hat':'bare','accessory':'none','owned':['bare','none','tuft','ribbon'],'furniture':[],'world':'puzzle','x':0,'y':0,'visited':['home','puzzle'],'discoveries':[],'inventory':{'berries':4,'grain':2,'mushrooms':0,'crystals':0},'counts':{'care':0,'explore':0,'puzzle':0,'battle':0,'cook':0,'moments':0,'arcade':0},'achievements':[],'moments':[],'challenge':None,'combat':None}}
    home['state']['world']='puzzle'
    home['state']['prism']={'position':{'x':0,'z':-12}}
    home['chat_messages']=[]
    home['chat_request']=''
    home['dotlink_receipts']={}
    home['pending']=[]
    (data/'home.json').write_text(json.dumps(home))
    process=None
    with (data/'engine.log').open('w') as log:
        def start():
            (data/'dotlink-status.json').unlink(missing_ok=True)
            return subprocess.Popen([GODOT,'--headless','--path',str(ROOT/'native'),'--','--dotlink-check'], env={**os.environ,'DOTWORLD_DATA_DIR':str(data)}, stdout=log, stderr=log)
        def ready():
            path=data/'dotlink-status.json'
            return json.loads(path.read_text()) if path.exists() else None
        def call(name,args):
            status=wait_for(ready)
            key=(data/'dotlink-key').read_text().strip()
            request=urllib.request.Request(status['endpoint'], data=json.dumps({'jsonrpc':'2.0','id':1,'method':'tools/call','params':{'name':name,'arguments':args}}).encode(), headers={'Content-Type':'application/json','Authorization':'Bearer '+key})
            with urllib.request.urlopen(request, timeout=5) as response:result=json.load(response)['result']
            assert not result.get('isError'),result
            return json.loads(result['content'][0]['text'])
        def submit(target):
            args={'target':target,'event_id':uuid.uuid4().hex}
            result=call('interact',args)
            def finished():
                status=call('get_command_status',{'command_id':result['command_id']})
                return status if status['status'] in ['completed','failed'] else None
            return wait_for(finished),args
        try:
            process=start();wait_for(ready)
            runtime=call('get_world_state',{})['runtime']
            assert runtime['region']=='Prism Isles' and runtime['active']
            assert any(m['id']=='prism:switch:0:0' for m in runtime['markers'])
            before=call('get_character_state',{})['xp']
            status,_=submit('prism:switch:1:0')
            assert status['status']=='failed',status
            status,args=submit('prism:switch:0:0')
            assert status['status']=='completed',status
            assert call('interact',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==before
            status,args=submit('prism:switch:0:4')
            assert status['status']=='completed',status
            runtime=call('get_world_state',{})['runtime']
            assert runtime['prism']['boards'][0]['cleared']
            earned=call('get_character_state',{})['xp']
            assert earned==before+15
            assert call('interact',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==earned
            position=runtime['position']
            process.terminate();process.wait(timeout=5);time.sleep(1.2)
            process=start();wait_for(ready)
            restored=call('get_world_state',{})['runtime']
            assert restored['region']=='Prism Isles' and restored['prism']['boards'][0]['cleared']
            assert abs(restored['position']['x']-position['x'])<.05 and abs(restored['position']['z']-position['z'])<.05
            assert call('interact',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==earned
            status,_=submit('home')
            assert status['status']=='completed',status
            assert call('get_world_state',{})['runtime']['region']=='Homegrove Frontier'
            print('Prism DotLink passed: distinct realm/markers, locked bridge, actual walk/switch, one-time court reward, durable retry/restart and return home.')
        except Exception:
            log.flush();print((data/'engine.log').read_text()[-4000:]);raise
        finally:
            if process and process.poll() is None:process.terminate();process.wait(timeout=5)
            time.sleep(1.2)
