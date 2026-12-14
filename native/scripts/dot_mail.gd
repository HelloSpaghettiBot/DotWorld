extends Node
signal status_changed(text: String)
signal reply_received(reply: Dictionary)
const Protocol=preload('res://scripts/dot_mail_protocol.gd')
var profile={}
var account_ready=false
var status='Mail channel is not configured.'
var pending=''
var secret=''
var worker: Thread
var operation=''
var next_poll=0
var stopped=false
var stop_mutex=Mutex.new()

func connect_account(owner,dot,password):
	if is_busy() or not pending.is_empty():return false
	var candidate={'owner':owner.strip_edges().to_lower(),'dot':dot.strip_edges().to_lower()}
	if not Protocol.valid_profile(candidate) or password.is_empty() or password.length()>256 or '\n' in password or '\r' in password:
		_set_status('Enter your ChatGPT account’s mail address, its Dot email address and your mail app password.')
		return false
	profile=candidate
	secret=password.replace(' ','')
	account_ready=false
	stopped=false
	return _start('check',{})

func is_busy():return worker!=null

func disconnect_account():
	account_ready=false
	secret=''
	pending=''
	stop_mutex.lock()
	stopped=true
	stop_mutex.unlock()
	_set_status('Mail channel disconnected. Saved conversation remains on this device.')

func can_send():return account_ready and not is_busy() and pending.is_empty()

func send_message(id,text,context):
	if not can_send() or not Protocol.valid_id(id):return false
	var message=Protocol.outgoing(profile,id,text,context)
	if message.is_empty():return false
	pending=id
	if not _start('send',{'message':message}):
		pending=''
		return false
	return true

func resume_request(id):
	if not account_ready or not Protocol.valid_id(id):return false
	pending=id
	next_poll=0
	return true

func stop_waiting():
	pending=''
	_set_status('Stopped waiting here. This does not cancel work already sent to Dot.')

func _set_status(text):
	status=text
	status_changed.emit(text)

func _cancelled():
	stop_mutex.lock()
	var value=stopped
	stop_mutex.unlock()
	return value

func _start(kind,job):
	operation=kind
	job=job.duplicate(true)
	job.profile=profile.duplicate(true)
	job.secret=secret
	job.request_id=pending
	_set_status({'check':'Checking your own mail account over TLS…','send':'Sending to your own Dot by email…','poll':'Waiting for your own Dot’s email reply…'}[kind])
	worker=Thread.new()
	if worker.start(_work.bind(kind,job))!=OK:
		worker=null
		_set_status('The mail worker could not start.')
		return false
	return true

func _work(kind,job):
	var client=preload('res://scripts/dot_mail_client.gd').new()
	client.cancelled=_cancelled
	if kind=='send':return client.smtp(job.profile,job.secret,job.message)
	if kind=='check':
		var result=client.smtp(job.profile,job.secret)
		if result.has('error'):return result
		client=preload('res://scripts/dot_mail_client.gd').new()
		client.cancelled=_cancelled
	return client.imap(job.profile,job.secret,job.request_id if kind=='poll' else '')

func _process(_delta):
	if worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish()
		worker=null
		if _cancelled():return
		if result.has('error'):
			if operation=='check':account_ready=false
			_set_status(result.error+(' Delivery is uncertain; no automatic resend.' if result.get('uncertain',false) else ''))
			next_poll=Time.get_ticks_msec()+60000
		elif operation=='check':
			account_ready=true
			_set_status('Mail account ready. Actual-Dot round trip is not yet verified.')
		elif result.has('reply'):
			if result.reply.get('request_id')==pending:
				pending=''
				reply_received.emit(result.reply)
		else:
			_set_status('Mail accepted by your provider; waiting for your actual Dot.' if operation=='send' else 'Waiting for a matching authenticated Dot email reply…')
			next_poll=Time.get_ticks_msec()+30000
	if account_ready and not pending.is_empty() and worker==null and Time.get_ticks_msec()>=next_poll:
		_start('poll',{})

func _exit_tree():
	disconnect_account()
	if worker!=null:
		worker.wait_to_finish()
		worker=null
