#!/usr/bin/env python3
"""Exercise the real Godot TLS/mail client against isolated protocol fixtures.
No real account is accessed and fixture replies are never called actual Dot QA.
"""
import base64, json, os, pathlib, shutil, socket, ssl, subprocess, tempfile, threading
ROOT=pathlib.Path(__file__).resolve().parents[1]
GODOT=os.environ.get('GODOT_BIN',str(ROOT.parent/'.dotworld-tools/godot-4.6.3/Godot_v4.6.3-stable_linux.x86_64'))
REQUEST='a'*32
PROFILE={'owner':'fixture@example.com','dot':'fixture@dotmail.com'}

class Fixture:
 def __init__(self,cert,key,kind,reply,bind='127.0.0.1'):
  self.socket=socket.socket();self.socket.bind((bind,0));self.socket.listen(1);self.socket.settimeout(300)
  self.port=self.socket.getsockname()[1];self.kind=kind;self.reply=reply;self.error=None
  self.context=ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER);self.context.load_cert_chain(cert,key)
  self.thread=threading.Thread(target=self.run,daemon=True);self.thread.start()
 def run(self):
  try:
   connection,_=self.socket.accept();connection.settimeout(15)
   try: tls=self.context.wrap_socket(connection,server_side=True)
   except ssl.SSLError:
    if self.kind=='reject-cert':return
    raise
   with tls:
    stream=tls.makefile('rb')
    def line():
     data=stream.readline(65536)
     if not data:raise AssertionError('Unexpected client disconnect')
     return data.rstrip(b'\r\n').decode()
    def send(value):
     data=value.encode()
     # Fragment writes; the client cannot assume a line or literal fits a packet.
     for index in range(0,len(data),19):tls.sendall(data[index:index+19])
    if self.kind.startswith('smtp'):
     send('220 fixture ready\r\n');assert line()=='EHLO dotworld.local'
     send('250-fixture\r\n250 AUTH PLAIN\r\n')
     auth=line();assert base64.b64decode(auth.removeprefix('AUTH PLAIN '))==b'\0fixture@example.com\0fixture-only-secret'
     if self.kind=='smtp-auth-reject':send('535 not accepted\r\n');return
     send('235 authenticated\r\n');assert line()=='MAIL FROM:<fixture@example.com>'
     send('250 accepted\r\n');assert line()=='RCPT TO:<fixture@dotmail.com>'
     send('250 accepted\r\n');assert line()=='DATA';send('354 send message\r\n')
     lines=[]
     while (entry:=line())!='.':lines.append(entry)
     raw='\r\n'.join(lines)
     assert 'Bcc:' not in raw and f'Message-ID: <{REQUEST}@dotworld.local>' in raw
     body=base64.b64decode(raw.split('\r\n\r\n',1)[1]);assert 'Mail fixture request' in body.decode()
     if self.kind=='smtp-ambiguous':return
     send('250 queued\r\n')
    elif self.kind=='reject-cert':
     assert not tls.recv(1),'Client sent data with wrong TLS hostname'
    else:
     send('* OK fixture IMAP\r\n')
     assert line()=='D1 LOGIN "fixture@example.com" "fixture-only-secret"';send('D1 OK login\r\n')
     assert line()=='D2 EXAMINE "INBOX"';send('* 1 EXISTS\r\nD2 OK examined read-only\r\n')
     assert line()==f'D3 UID SEARCH HEADER FROM "fixture@dotmail.com" HEADER IN-REPLY-TO "<{REQUEST}@dotworld.local>"'
     send('* SEARCH 7\r\nD3 OK searched\r\n')
     assert line()=='D4 UID FETCH 7 (BODY.PEEK[]<0.262144>)'
     send('* 1 FETCH (UID 7 BODY[] {'+str(len(self.reply.encode()))+'}\r\n'+self.reply+'\r\n)\r\nD4 OK fetched\r\n')
  except Exception as error:self.error=error
  finally:self.socket.close()
 def finish(self):
  self.thread.join(timeout=20)
  assert not self.thread.is_alive(),'Mail fixture did not finish'
  if self.error:raise self.error

RUNNER='''extends SceneTree
const Client=preload('res://scripts/dot_mail_client.gd')
const Protocol=preload('res://scripts/dot_mail_protocol.gd')
func _initialize():call_deferred('run')
func run():
 var cert=X509Certificate.new()
 if cert.load('res://fixture-ca.pem')!=OK:
  push_error('Fixture CA could not load')
  quit(1)
  return
 var profile={'owner':'fixture@example.com','dot':'fixture@dotmail.com'}
 var id='a'.repeat(32)
 var outcomes=[]
 for spec in JSON.parse_string(FileAccess.get_file_as_string('res://fixture.json')):
  var client=Client.new()
  client.options=TLSOptions.client(cert,'wrong-host.example') if spec.kind=='reject-cert' else TLSOptions.client(cert)
  client.timeout_ms=4000
  var result
  if spec.kind.begins_with('gmail-'):
   client.options=TLSOptions.client()
   var connected=client._connect(spec.host,spec.port)
   var greeting=false
   if connected:greeting=client._smtp_expect(220) if spec.kind=='gmail-smtp-probe' else client._line().begins_with('* OK')
   result={'tls_and_greeting':connected and greeting}
   client.close()
  elif spec.kind.begins_with('smtp'):
   result=client.smtp(profile,'fixture-only-secret',Protocol.outgoing(profile,id,'Mail fixture request',{}),spec.host,spec.port)
  elif spec.kind=='reject-cert':
   result={'rejected':not client._connect(spec.host,spec.port)}
   client.close()
  else:result=client.imap(profile,'fixture-only-secret',id,spec.host,spec.port)
  outcomes.append({'kind':spec.kind,'result':result})
 var path=OS.get_environment('DOTWORLD_MAIL_QA_RESULT')
 if path.is_empty():path='user://mail-fixture-result.json'
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify(outcomes))
 file.close()
 print('Native TLS/mail fixture checks finished (synthetic account only).')
 quit()
'''

def prepare(directory,host='127.0.0.1'):
 project=pathlib.Path(directory)
 (project/'scripts').mkdir(parents=True,exist_ok=True)
 for name in ('dot_mail_protocol.gd','dot_mail_client.gd','dot_protocol.gd'):
  shutil.copy2(ROOT/'native/scripts'/name,project/'scripts'/name)
 (project/'runner.gd').write_text(RUNNER)
 (project/'main.tscn').write_text('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://app.gd" id="1"]\n[node name="Fixture" type="Node"]\nscript=ExtResource("1")\n')
 # SceneTree runner is used on desktop. Android's launcher requires a Node scene.
 app=RUNNER.replace('extends SceneTree','extends Node').replace("func _initialize():call_deferred('run')","func _ready():call_deferred('run')").replace('quit(', 'get_tree().quit(')
 (project/'app.gd').write_text(app)
 (project/'project.godot').write_text('config_version=5\n[application]\nconfig/name="Dot Mail Transport QA"\nrun/main_scene="res://main.tscn"\n[rendering]\nrenderer/rendering_method="gl_compatibility"\nrenderer/rendering_method.mobile="gl_compatibility"\nrenderer/render_thread_model=0\ntextures/vram_compression/import_etc2_astc=true\n[display]\nwindow/size/window_width_override=480\nwindow/size/window_height_override=320\n')
 cert=project/'fixture-ca.pem';key=project/'fixture-key.pem'
 subprocess.run(['openssl','req','-x509','-newkey','rsa:2048','-nodes','-keyout',str(key),'-out',str(cert),'-days','1','-subj','/CN=localhost','-addext','subjectAltName=DNS:localhost,IP:127.0.0.1,IP:10.0.2.2'],check=True,capture_output=True)
 reply='From: <fixture@dotmail.com>\r\nIn-Reply-To: <'+REQUEST+'@dotworld.local>\r\nAuthentication-Results: mx.google.com; dmarc=pass header.from=dotmail.com\r\nContent-Type: text/plain; charset=utf-8\r\n\r\n'+json.dumps({'source':'actual_chatgpt_dot','request_id':REQUEST,'text':'Synthetic mail transport fixture, not a real Dot reply.','commands':[]})
 fixtures=[Fixture(cert,key,kind,reply) for kind in ('smtp','imap','smtp-auth-reject','smtp-ambiguous','reject-cert')]
 (project/'fixture.json').write_text(json.dumps([{'kind':f.kind,'host':host,'port':f.port} for f in fixtures]))
 return project,fixtures

def verify(results):
 rows={row['kind']:row['result'] for row in results}
 assert rows['smtp'].get('sent'),rows
 assert rows['imap'].get('reply',{}).get('request_id')==REQUEST,rows
 assert rows['smtp-auth-reject'].get('error') and not rows['smtp-auth-reject'].get('uncertain'),rows
 assert rows['smtp-ambiguous'].get('uncertain'),rows
 assert rows['reject-cert'].get('rejected'),rows
 print('Verified native mail wire: TLS, fragmented SMTP/IMAP, MIME reply, auth rejection, uncertain send and certificate rejection.',flush=True)

if __name__=='__main__':
 (ROOT/'.data').mkdir(exist_ok=True)
 with tempfile.TemporaryDirectory(dir=ROOT/'.data',prefix='mail-wire-') as directory:
  project,fixtures=prepare(directory)
  result_path=project/'result.json';env={**os.environ,'DOTWORLD_MAIL_QA_RESULT':str(result_path),'WINEDEBUG':'-all'}
  command=[GODOT,'--headless','--path',str(project),'--script','res://runner.gd']
  result=subprocess.run(command,env=env,capture_output=True,text=True,timeout=60)
  output=result.stdout+result.stderr
  assert result.returncode==0 and 'SCRIPT ERROR' not in output,output[-6000:]
  assert result_path.exists(),output[-6000:]
  verify(json.loads(result_path.read_text()))
  for fixture in fixtures:fixture.finish()
