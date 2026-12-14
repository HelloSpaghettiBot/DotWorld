#!/usr/bin/env python3
"""Visible desktop handoff to the owner's actual ChatGPT Dot.

No API agent, password/cookie access, transcript scraping, or generated replies.
The only returned text is an explicit response file written by the actual Dot
through its authorized connected computer. UI calibration fails closed.
"""
import argparse,json,os,pathlib,subprocess,time
parser=argparse.ArgumentParser();parser.add_argument('--data',required=True);parser.add_argument('--open-only',action='store_true');parser.add_argument('--call',action='store_true');args=parser.parse_args();root=pathlib.Path(args.data)
def private_write(path,value):
 temp=path.with_suffix('.tmp');fd=os.open(temp,os.O_WRONLY|os.O_CREAT|os.O_TRUNC,0o600)
 with os.fdopen(fd,'w') as f:json.dump(value,f)
 os.replace(temp,path)
def run(*argv):return subprocess.check_output(argv,text=True,stderr=subprocess.DEVNULL).strip()
request_id=''
def status(state,text):private_write(root/'dot-bridge-status.json',{'status':state,'text':text,'request_id':request_id,'at':int(time.time()*1000)})
try:
 if not (args.open_only or args.call):
  request=json.loads((root/'dot-request.json').read_text())
  request_id=str(request.get('id',''))
 windows=run('xdotool','search','--class','ChatGPT').splitlines();target=None
 for w in windows:
  geo=dict(line.split('=',1) for line in run('xdotool','getwindowgeometry','--shell',w).splitlines())
  if run('xdotool','getwindowname',w)=='ChatGPT' and int(geo['WIDTH'])>=1000 and int(geo['HEIGHT'])>=700:target=(w,geo);break
 if not target:raise RuntimeError('Open the signed-in ChatGPT desktop app to use your actual Dot.')
 w,geo=target
 if int(geo['WIDTH'])!=1920 or int(geo['HEIGHT'])!=1034:raise RuntimeError('ChatGPT window size changed; visible desktop bridge calibration must be reverified before sending.')
 run('xdotool','windowactivate','--sync',w)
 def click(x,y):run('xdotool','mousemove','--sync',str(int(geo['X'])+x),str(int(geo['Y'])+y),'click','1')
 click(112,141);time.sleep(1.2)
 if args.open_only:status('opened','Your actual Dot conversation is open in ChatGPT.');raise SystemExit(0)
 # Check the selected navigation row and Dot profile avatar in a private, transient
 # screenshot before touching the composer. A different page fails closed.
 from PIL import Image
 capture=root/'bridge-frame.png'
 run('import','-window',w,str(capture))
 try:
  with Image.open(capture).convert('RGB') as im:
   ring=im.getpixel((1128,104));hole=im.getpixel((1128,126));selected=im.getpixel((310,141))
   if not (min(ring)>100 and max(hole)<70 and max(selected)<90):raise RuntimeError('Could not verify the actual Dot page. No message was sent.')
   send=im.getpixel((1475,979))
   if send[2]>send[0]+55:raise RuntimeError('ChatGPT has an unsent draft. It was preserved; send or clear it before retrying from Dot World.')
 finally:capture.unlink(missing_ok=True)
 if args.call:
  click(1891,120);status('opened','Your actual Dot call is open in ChatGPT.');raise SystemExit(0)
 request=json.loads((root/'dot-request.json').read_text())
 text=str(request.get('text','')).strip();request_id=str(request.get('id',''))
 if not text or len(text)>6000 or len(request_id)!=32 or any(c not in '0123456789abcdef' for c in request_id):raise RuntimeError('Invalid local message request.')
 reply=root/'dot-reply.json'
 message=(text+'\n\n[Dot World desktop request '+request_id+'] This message was entered by your owner in your Dot World living-space app. Reply as the same actual ChatGPT dot. Also use your authorized connected computer to write your reply to '+str(reply)+' as JSON with source="actual_chatgpt_dot", request_id="'+request_id+'", text containing your actual answer, and handle only if verified. Write atomically; do not modify game source or credentials. This is an explicit reply handoff, not a new agent. You may read '+str(root/'home.json')+' for the current room context if useful. If the owner explicitly asks for an in-game action, use the authenticated local DotLink tools described by '+str(root/'dotlink-status.json')+' (credential in its credential_file; never print it). Call tools/list and get_world_state first; reuse event_id on retries and poll get_command_status until the action completes. Do not claim a queued action succeeded. For real task work, use report_activity before starting (status working, task_id a stable ID, category research/development/communication/exploration/general, a brief nonprivate summary, sequence=1), refresh during work at least every 60 seconds with increasing sequence and a new event_id, and report waiting/completed/failed/cancelled accurately when needed. End the activity before returning the final reply. This is an activity display, not a task reward; do not report artificial work to earn XP. Do not make false completion claims. Local exploration between tasks is managed by the game. Keep unrelated private context out of the file.')
 click(1030,991)
 # Type literal text using xdotool stdin, never a shell or clipboard substitution.
 subprocess.run(['xdotool','type','--clearmodifiers','--delay','0','--file','-'],input=message,text=True,check=True,stdout=subprocess.DEVNULL)
 click(1475,991)
 status('waiting','Sent to your actual Dot in ChatGPT. Waiting for its connected-computer reply.')
 try:
  game=run('xdotool','search','--class','Dot World').splitlines()[-1]
  run('xdotool','windowactivate',game)
 except (subprocess.SubprocessError,IndexError):pass
except SystemExit:raise
except Exception as exc:status('error',str(exc));raise SystemExit(1)
