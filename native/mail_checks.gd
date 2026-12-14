extends SceneTree
const Protocol=preload('res://scripts/dot_mail_protocol.gd')
var checked=0
var failed=0
var profile={'owner':'player@example.com','dot':'companion@dotmail.com'}
var id='a'.repeat(32)
func check(value,message):
	if value:checked+=1
	else:
		push_error(message)
		failed+=1
func raw_reply(body,extra=''):
	return 'From: "My Dot" <companion@dotmail.com>\r\nIn-Reply-To: '+Protocol.message_id(id)+'\r\nAuthentication-Results: mx.google.com;\r\n dkim=pass header.i=@dotmail.com;\r\n dmarc=pass (p=REJECT) header.from=dotmail.com\r\n'+extra+'Content-Type: text/plain; charset=UTF-8\r\n\r\n'+body
func _initialize():call_deferred('run')
func run():
	check(Protocol.valid_profile(profile),'Owner and actual Dot mail profile accepted')
	for invalid in ['name@example.com\r\nBcc: anyone@example.com','other@example.com','dot@dotmail.com.evil.test','x@evil-dotmail.com','x@y.dotmail.com.bad']:
		check(not Protocol.valid_profile({'owner':profile.owner,'dot':invalid}),'Unrelated/injected Dot recipient rejected')
	check(Protocol.valid_profile({'owner':profile.owner,'dot':'companion@work.dotmail.com'}),'Workspace Dot email accepted')
	var message=Protocol.outgoing(profile,id,'Hello Dot',{'world':'home'})
	check(message.contains('To: <companion@dotmail.com>') and not message.contains('Cc:'),'Mail has only the configured Dot recipient')
	check(Protocol.plain_text(message).contains('Hello Dot') and Protocol.plain_text(message).contains(id),'UTF8 request survives MIME encoding')
	var reply={'source':'actual_chatgpt_dot','request_id':id,'text':'Hello from a protocol test','commands':[]}
	var raw=raw_reply(JSON.stringify(reply))
	check(Protocol.accept(raw,profile,id)==reply,'Matching authenticated reply accepted')
	check(Protocol.accept(raw.replace('companion@','somebody@'),profile,id).is_empty(),'Different Dot sender rejected')
	check(Protocol.accept(raw.replace('mx.google.com;','sender.example;'),profile,id).is_empty(),'Sender-provided authentication claim rejected')
	check(Protocol.accept(raw.replace('dmarc=pass','dmarc=fail'),profile,id).is_empty(),'Failed sender authentication rejected')
	check(Protocol.accept(raw.replace('header.from=dotmail.com','header.from=example.com'),profile,id).is_empty(),'Unaligned authentication rejected')
	check(Protocol.accept(raw,profile,'b'.repeat(32)).is_empty(),'Cross-request reply rejected')
	check(Protocol.accept(raw,{'owner':profile.owner,'dot':'another@dotmail.com'},id).is_empty(),'Cross-account Dot reply rejected')
	check(Protocol.accept(raw+'x',profile,id).is_empty(),'Trailing content cannot smuggle a second payload')
	check(Protocol.accept(raw_reply('```json\n'+JSON.stringify(reply)+'\n```'),profile,id)==reply,'Fenced JSON body accepted')
	check(Protocol.accept(raw_reply(JSON.stringify(reply),'From: other@dotmail.com\r\n'),profile,id).is_empty(),'Duplicate From headers rejected')
	check(Protocol.accept(raw_reply('x'.repeat(Protocol.MAX_MAIL)),profile,id).is_empty(),'Oversized mail rejected')
	var b64=raw_reply(Marshalls.raw_to_base64(JSON.stringify(reply).to_utf8_buffer()),'Content-Transfer-Encoding: base64\r\n')
	check(Protocol.accept(b64,profile,id)==reply,'Base64 reply decoded')
	check(Protocol.plain_text('Content-Type: text/plain\r\nContent-Transfer-Encoding: quoted-printable\r\n\r\nhello=20Dot=21')=='hello Dot!','Quoted-printable text decoded')
	var mime='Content-Type: multipart/alternative; boundary="AaB"\r\n\r\n--AaB\r\nContent-Type: text/html\r\n\r\n<b>ignored</b>\r\n--AaB\r\nContent-Type: text/plain; charset=utf-8\r\n\r\nhello Dot\r\n--AaB--\r\n'
	check(Protocol.plain_text(mime).strip_edges()=='hello Dot','Multipart plain text selected without rendering HTML')
	check(Protocol.plain_text('Content-Type: text/plain\r\nContent-Disposition: attachment\r\n\r\nignore').is_empty(),'Attachments cannot act as Dot replies')
	check(Protocol.valid_command({'tool':'move_to','arguments':{'x':1,'z':2}}),'Bounded movement accepted')
	for command in [{'tool':'move_to','arguments':{'x':9999,'z':2}},{'tool':'move_to','arguments':{'x':'1','z':2}},{'tool':'exec','arguments':{'code':'test'}},{'tool':'interact','arguments':{'target':'home','extra':'x'}},{'tool':'move_to','arguments':{'x':true,'z':2}}]:
		check(not Protocol.valid_command(command),'Invalid/unapproved command rejected')
	var channel=preload('res://scripts/dot_mail.gd').new()
	root.add_child(channel)
	check(not channel.account_ready and not channel.can_send(),'No platform starts with a connected owner account')
	check(not channel.connect_account('owner','dot','secret'),'Invalid setup cannot contact a mail provider')
	channel.queue_free()
	var app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	app.chat_transport='mail'
	app.mail_profile=profile
	app.chat_binding=Protocol.binding(profile)
	app.chat_request=id
	app.dot_mail.profile=profile
	app.dot_mail.account_ready=true
	app._update_chat()
	check(app.chat_overlay.input.editable,'Shared in-game chat enables the native mail channel')
	reply.commands=[{'tool':'set_goal','arguments':{'goal':'Protocol-test goal'}}]
	app._accept_mail_reply(reply)
	check(app.chat_request.is_empty() and app.mail_verified,'Matching email completes pending chat and records verification')
	app._poll_dotlink()
	check(app.world_goal=='Protocol-test goal','Authenticated bounded command reaches native game rules')
	var count=app.chat_messages.size()
	app._accept_mail_reply(reply)
	check(app.chat_messages.size()==count,'Duplicate reply cannot duplicate chat or commands')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(saved.chat_transport=='mail' and saved.mail_profile==profile,'Restart stores only the selected profile and channel')
	check(not JSON.stringify(saved).contains('password') and not saved.has('secret'),'Mail secret is absent from the game save')
	app.chat_request='b'.repeat(32)
	app.dot_mail.pending=app.chat_request
	app._stop_chat_wait()
	check(app.chat_request.is_empty() and app.dot_mail.pending.is_empty(),'Stop waiting does not accidentally resume a mail poll')
	app.dot_mail.pending='c'.repeat(32)
	app.dot_mail.disconnect_account()
	check(app.dot_mail.pending.is_empty() and not app.dot_mail.account_ready,'Disconnect releases the session for later reconnect')
	app.queue_free()
	await process_frame
	print('Native mail protocol checks passed: ',checked)
	var result_dir=OS.get_environment('DOTWORLD_DATA_DIR')
	if result_dir.is_empty():result_dir=OS.get_user_data_dir()
	var result=FileAccess.open(result_dir.path_join('mail-checks-result.json'),FileAccess.WRITE)
	if result:
		result.store_string(JSON.stringify({'passed':checked,'failed':failed,'synthetic_only':true,'platform':OS.get_name()}))
		result.close()
	quit(1 if failed else 0)
