#!/usr/bin/env python3
"""Real native-engine test with an isolated home, not a fake Dot responder."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time
import urllib.request
import uuid

ROOT=Path(__file__).resolve().parents[1]
GODOT=os.environ.get('GODOT_BIN','/run/media/Luls/SURFACE_DATA/Projects/.dotworld-tools/godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64')


def wait_for(function, seconds=20):
    deadline=time.monotonic()+seconds
    while time.monotonic()<deadline:
        value=function()
        if value:return value
        time.sleep(.2)
    raise AssertionError('Native DotLink check timed out')


(ROOT/'.data').mkdir(exist_ok=True)
with tempfile.TemporaryDirectory(dir=ROOT/'.data',prefix='dotlink-engine-') as temporary:
    data=Path(temporary)
    environment={**os.environ,'DOTWORLD_DATA_DIR':str(data)}
    process=None
    with (data/'engine.log').open('w') as log:
        def start():
            (data/'dotlink-status.json').unlink(missing_ok=True)
            return subprocess.Popen([GODOT,'--headless','--path',str(ROOT/'native'),'--','--dotlink-check'],env=environment,stdout=log,stderr=log)

        def ready():
            path=data/'dotlink-status.json'
            return json.loads(path.read_text()) if path.exists() else None

        def call(name,args):
            status=wait_for(ready)
            key=(data/'dotlink-key').read_text().strip()
            payload={'jsonrpc':'2.0','id':1,'method':'tools/call','params':{'name':name,'arguments':args}}
            request=urllib.request.Request(status['endpoint'],data=json.dumps(payload).encode(),headers={'Content-Type':'application/json','Authorization':'Bearer '+key})
            with urllib.request.urlopen(request,timeout=4) as response: result=json.load(response)['result']
            assert not result.get('isError'),result
            return json.loads(result['content'][0]['text'])

        def submit(name,args):
            args={**args,'event_id':uuid.uuid4().hex}
            queued=call(name,args)
            assert queued['status']=='queued'
            def complete():
                receipt=call('get_command_status',{'command_id':queued['command_id']})
                return receipt if receipt['status'] in ('completed','failed') else None
            return wait_for(complete),args

        try:
            process=start()
            wait_for(ready)
            receipt,_=submit('move_to',{'x':0,'z':-3.5})
            assert receipt['status']=='completed',receipt
            receipt,_=submit('move_to',{'x':0,'z':-12.0})
            assert receipt['status']=='failed',receipt
            receipt,_=submit('interact',{'target':'home'})
            assert receipt['status']=='completed',receipt
            assert not call('get_world_state',{})['runtime']['active']
            receipt,_=submit('interact',{'target':'wardrobe'})
            assert receipt['status']=='completed',receipt
            receipt,args=submit('write_journal',{'summary':'Isolated native integration check completed.'})
            assert receipt['status']=='completed',receipt
            receipt,quest_args=submit('neighbor_request',{'neighbor':'nori','operation':'accept'})
            assert receipt['status']=='completed',receipt
            assert call('get_world_state',{})['runtime']['trail_chapter']['quests']['nori']=='active'
            assert call('neighbor_request',quest_args)['status']=='completed'
            time.sleep(.9)
            receipt,_=submit('neighbor_request',{'neighbor':'nori','operation':'claim'})
            assert receipt['status']=='failed',receipt
            xp=call('get_character_state',{})['xp']
            assert call('write_journal',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==xp
            before=call('get_world_state',{})['runtime']['position']
            process.terminate();process.wait(timeout=5);time.sleep(1.2)
            process=start();wait_for(ready)
            after=call('get_world_state',{})['runtime']['position']
            assert abs(before['x']-after['x'])<.05 and abs(before['z']-after['z'])<.05,(before,after)
            assert call('write_journal',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==xp
            receipt,_=submit('interact',{'target':'meadow'})
            assert receipt['status']=='completed',receipt
            time.sleep(.9)
            receipt,args=submit('interact',{'target':'gather:32:12'})
            assert receipt['status']=='completed',receipt
            gathered=call('get_character_state',{})
            assert call('interact',args)['status']=='completed'
            assert call('get_character_state',{})['xp']==gathered['xp']
            time.sleep(.9)
            receipt,_=submit('interact',{'target':'gather:32:12'})
            assert receipt['status']=='failed',receipt
            assert call('get_character_state',{})['xp']==gathered['xp']
            baseline=call('get_character_state', {})
            movement=call('move_to', {'x': 0, 'z': 90, 'event_id': uuid.uuid4().hex})
            task={'task_id':'activity-check','category':'development','summary':'Checking the native activity integration','status':'working','sequence':1}
            began=time.monotonic()
            receipt,working_args=submit('report_activity',task)
            assert receipt['status']=='completed' and time.monotonic()-began<4,receipt
            assert call('get_world_state',{})['runtime']['activity']['mode']=='working'
            assert call('get_command_status',{'command_id':movement['command_id']})['status']=='queued'
            receipt,_=submit('report_activity',{**task,'sequence':2,'status':'waiting'})
            assert receipt['status']=='completed',receipt
            assert call('get_world_state',{})['runtime']['activity']['mode']=='waiting'
            receipt,_=submit('report_activity',{**task,'sequence':3,'status':'completed'})
            assert receipt['status']=='completed',receipt
            assert call('get_world_state',{})['runtime']['activity']['mode']=='celebrating'
            assert call('report_activity',working_args)['status']=='completed'
            assert call('get_world_state',{})['runtime']['activity']['mode']=='celebrating'
            current=call('get_character_state', {})
            assert baseline['xp']==current['xp'] and baseline['coins']==current['coins']
            print('Native DotLink end-to-end checks passed: walk/arrival, blocked destination, approach/use wardrobe, reward retry, restart position, durable receipts, portal travel, physical gathering, live work/wait/finish during movement, stale retry and no activity rewards.')
        except Exception:
            log.flush()
            print((data/'engine.log').read_text()[-6000:])
            raise
        finally:
            if process and process.poll() is None:
                process.terminate();process.wait(timeout=5)
            time.sleep(1.2)
