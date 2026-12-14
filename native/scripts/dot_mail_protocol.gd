extends RefCounted
# Mail is a channel to the real Dot, never an alternative model responder.
const MAX_MAIL=262144

static func matches(pattern,text):
	var regex=RegEx.new()
	regex.compile(pattern)
	return regex.search(text)

static func valid_id(value):
	return value is String and matches('^[a-f0-9]{32}$',value)!=null

static func valid_profile(profile):
	if not profile is Dictionary: return false
	var email=str(profile.get('owner',''))
	var dot=str(profile.get('dot',''))
	return email.length()<=254 and dot.length()<=254 and matches('^[A-Za-z0-9.!#$%&\'*+/=?^_`{|}~-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$',email)!=null and matches('^[a-zA-Z0-9._+-]+@([a-zA-Z0-9-]+\\.)*dotmail\\.com$',dot)!=null

static func binding(profile):
	return (str(profile.get('owner','')).to_lower()+'|'+str(profile.get('dot','')).to_lower()).sha256_text()

static func message_id(request_id):
	return '<'+request_id+'@dotworld.local>'

static func request_body(request_id,text,context):
	return text+'\n\n[Dot World private game request '+request_id+']\n'+\
		'This is your owner writing from their standalone Dot World game. You are the same actual ChatGPT Dot; do not start another agent. Reply to this email with one JSON object in the text/plain body, no prose outside it: '+\
		JSON.stringify({'source':'actual_chatgpt_dot','request_id':request_id,'text':'Your actual answer','commands':[]})+'\n'+\
		'Optional game commands are bounded local actions, not shell commands: {"tool":"move_to","arguments":{"x":0,"z":10}}, {"tool":"interact","arguments":{"target":"home"}}, {"tool":"set_goal","arguments":{"goal":"Explore together"}}. '+\
		'Only request actions the owner asked for or ordinary in-game exploration. A command is queued, not completed; do not claim arrival or rewards before game receipts. Email is asynchronous, so this is not a live activity heartbeat. '+\
		'This message contains only current game observations, not credentials or private outside work. Game context: '+JSON.stringify(context)

static func outgoing(profile,request_id,text,context):
	if not valid_profile(profile) or not valid_id(request_id) or text.is_empty() or text.length()>6000:return ''
	var body=Marshalls.raw_to_base64(request_body(request_id,text,context).to_utf8_buffer())
	var wrapped=PackedStringArray()
	for offset in range(0,body.length(),76):wrapped.append(body.substr(offset,76))
	var now=Time.get_datetime_dict_from_system(true)
	var month=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][now.month-1]
	var date='%02d %s %04d %02d:%02d:%02d +0000' % [now.day,month,now.year,now.hour,now.minute,now.second]
	return 'From: <'+profile.owner+'>\r\nTo: <'+profile.dot+'>\r\nDate: '+date+'\r\nSubject: Dot World '+request_id+'\r\nMessage-ID: '+message_id(request_id)+'\r\nMIME-Version: 1.0\r\nContent-Type: text/plain; charset=UTF-8\r\nContent-Transfer-Encoding: base64\r\n\r\n'+'\r\n'.join(wrapped)+'\r\n'

static func headers(raw):
	var split=raw.find('\r\n\r\n')
	if split<0 or split>32768:return {}
	var output={}
	var name=''
	for line in raw.substr(0,split).split('\r\n'):
		if (line.begins_with(' ') or line.begins_with('\t')) and not name.is_empty():
			output[name][-1]+=' '+line.strip_edges()
			continue
		var colon=line.find(':')
		if colon<1:return {}
		name=line.substr(0,colon).to_lower()
		if not output.has(name):output[name]=[]
		output[name].append(line.substr(colon+1).strip_edges())
	return output

static func _quoted_printable(body):
	var clean=body.replace('=\r\n','')
	var output=PackedByteArray()
	var input=clean.to_utf8_buffer()
	var i=0
	while i<input.size():
		if input[i]==61:
			if i+2>=input.size():return ''
			var hex=String.chr(input[i+1])+String.chr(input[i+2])
			if not hex.is_valid_hex_number(false):return ''
			output.append(hex.hex_to_int())
			i+=3
		else:
			output.append(input[i])
			i+=1
	return output.get_string_from_utf8()

static func plain_text(raw,depth=0):
	if depth>4 or raw.length()>MAX_MAIL:return ''
	var head=headers(raw)
	if head.is_empty():return ''
	if head.get('content-disposition',[''])[0].to_lower().begins_with('attachment'):return ''
	var content_type=str(head.get('content-type',['text/plain'])[0]).to_lower()
	var body=raw.substr(raw.find('\r\n\r\n')+4)
	if content_type.begins_with('multipart/'):
		var boundary=matches('(?i)boundary\\s*=\\s*(?:"([^"\\r\\n]{1,100})"|([^;\\s]{1,100}))',str(head.get('content-type',[''])[0]))
		if boundary==null:return ''
		var token=boundary.get_string(1) if not boundary.get_string(1).is_empty() else boundary.get_string(2)
		for part in ('\r\n'+body).split('\r\n--'+token):
			if not part.begins_with('\r\n'):continue
			var text=plain_text(part.substr(2),depth+1)
			if not text.is_empty():return text
		return ''
	if not content_type.begins_with('text/plain'):return ''
	if 'charset=' in content_type and matches('charset\\s*=\\s*"?(utf-8|us-ascii)(?:[";\\s]|$)',content_type)==null:return ''
	var encoding=str(head.get('content-transfer-encoding',['7bit'])[0]).to_lower()
	if encoding=='base64':
		var encoded=body.replace('\r','').replace('\n','').replace(' ','').replace('\t','')
		if encoded.length()%4!=0 or matches('^[A-Za-z0-9+/]*={0,2}$',encoded)==null:return ''
		return Marshalls.base64_to_raw(encoded).get_string_from_utf8()
	if encoding=='quoted-printable':return _quoted_printable(body)
	return body if encoding in ['7bit','8bit','binary'] else ''

static func accept(raw,profile,request_id):
	if raw.length()>MAX_MAIL or not valid_profile(profile) or not valid_id(request_id):return {}
	var head=headers(raw)
	if head.get('from',[]).size()!=1 or head.get('in-reply-to',[]).size()!=1:return {}
	var sender=matches('^(?:[^<>\\r\\n]*<([^<>]+)>|([^<>\\s]+))$',head['from'][0])
	if sender==null:return {}
	var address=sender.get_string(1) if not sender.get_string(1).is_empty() else sender.get_string(2)
	if address.to_lower()!=profile.dot.to_lower():return {}
	if head['in-reply-to'][0]!=message_id(request_id):return {}
	# Only Gmail's receiver-side authentication result is trusted. Do not trust
	# arbitrary sender headers, forwarded attachments, or a From display name.
	var auth=''
	for candidate in head.get('authentication-results',[]):
		if candidate.begins_with('mx.google.com;'):
			auth=candidate
			break
	var domain=profile.dot.get_slice('@',1).to_lower()
	if matches('(?:^|;)\\s*dmarc=pass(?:\\s|\\()',auth)==null:return {}
	var aligned=matches('(?:^|[;\\s])header\\.from=([a-zA-Z0-9.-]+)(?:[;\\s]|$)',auth)
	if aligned==null or aligned.get_string(1).to_lower()!=domain:return {}
	var body=plain_text(raw).strip_edges()
	# Some Dot email clients wrap JSON in a fenced code block.
	if body.begins_with('```json\r\n') or body.begins_with('```json\n'):
		body=body.substr(body.find('\n')+1)
		if not body.ends_with('```'):return {}
		body=body.substr(0,body.length()-3).strip_edges()
	var json=JSON.new()
	if json.parse(body)!=OK:return {}
	var reply=json.data
	if not preload('res://scripts/dot_protocol.gd').accept_reply(reply,request_id):return {}
	var commands=reply.get('commands',[])
	if not commands is Array or commands.size()>8:return {}
	for command in commands:
		if not valid_command(command):return {}
	return reply

static func valid_command(command):
	if not command is Dictionary or command.size()!=2 or not command.get('arguments') is Dictionary:return false
	var args=command.arguments
	match command.get('tool'):
		'move_to':
			if args.size()!=2 or not args.get('x') is float and not args.get('x') is int or not args.get('z') is float and not args.get('z') is int:return false
			return is_finite(float(args.x)) and is_finite(float(args.z)) and absf(float(args.x))<=512 and absf(float(args.z))<=512
		'interact':return args.size()==1 and args.get('target') is String and args.target.length()>0 and args.target.length()<=64
		'set_goal':return args.size()==1 and args.get('goal') is String and args.goal.length()>0 and args.goal.length()<=240
	return false
