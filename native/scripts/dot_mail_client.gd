extends RefCounted
# Blocking protocol work runs in one bounded worker thread, never the game loop.
# No credentials, server response bodies or mail are written to logs.
const Protocol=preload('res://scripts/dot_mail_protocol.gd')
var tcp=StreamPeerTCP.new()
var tls=StreamPeerTLS.new()
var incoming=PackedByteArray()
var error=''
var uncertain=false
var tag_count=0
var deadline=0
var cancelled: Callable
var options: TLSOptions
var timeout_ms=12000

func _alive():
	if cancelled.is_valid() and cancelled.call():
		error='Mail connection stopped.'
		return false
	if Time.get_ticks_msec()>deadline:
		error='Mail connection timed out. Check connectivity and provider settings.'
		return false
	return error.is_empty()

func _connect(host,port):
	deadline=Time.get_ticks_msec()+timeout_ms
	if tcp.connect_to_host(host,port)!=OK:
		error='Cannot open the mail connection.'
		return false
	while _alive():
		tcp.poll()
		if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTED:break
		if tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTING:
			error='The mail provider is unreachable.'
			return false
		OS.delay_msec(10)
	if not _alive():return false
	# Always validate the peer certificate and hostname, including exports.
	if tls.connect_to_stream(tcp,host,options if options!=null else TLSOptions.client())!=OK:
		error='Cannot start a verified TLS mail connection.'
		return false
	while _alive():
		tls.poll()
		if tls.get_status()==StreamPeerTLS.STATUS_CONNECTED:return true
		if tls.get_status()!=StreamPeerTLS.STATUS_HANDSHAKING:
			error='The mail provider’s TLS certificate could not be verified.'
			return false
		OS.delay_msec(10)
	return false

func _receive():
	if not _alive():return false
	tls.poll()
	if tls.get_status()!=StreamPeerTLS.STATUS_CONNECTED:
		error='Mail connection interrupted.'
		return false
	var available=tls.get_available_bytes()
	if available>0:
		var result=tls.get_partial_data(mini(available,16384))
		if result[0]!=OK:
			error='Mail connection interrupted.'
			return false
		incoming.append_array(result[1])
		if incoming.size()>Protocol.MAX_MAIL+32768:
			error='Mail response exceeds the permitted size.'
			return false
		return true
	OS.delay_msec(10)
	return true

func _line():
	while _alive():
		var end=incoming.find(10)
		if end>=0:
			var line=incoming.slice(0,end+1).get_string_from_utf8().trim_suffix('\n').trim_suffix('\r')
			incoming=incoming.slice(end+1)
			return line
		if incoming.size()>32768:
			error='Mail protocol line is too large.'
			return ''
		if not _receive():return ''
	return ''

func _literal(size):
	if size<0 or size>Protocol.MAX_MAIL:
		error='Mail message exceeds the permitted size.'
		return ''
	while incoming.size()<size:
		if not _receive():return ''
	var text=incoming.slice(0,size).get_string_from_utf8()
	incoming=incoming.slice(size)
	return text

func _write(text):
	deadline=Time.get_ticks_msec()+timeout_ms
	var bytes=text.to_utf8_buffer()
	var offset=0
	while offset<bytes.size() and _alive():
		tls.poll()
		var result=tls.put_partial_data(bytes.slice(offset))
		if result[0]!=OK:
			error='Mail connection interrupted while writing.'
			return false
		offset+=result[1]
		if result[1]==0:OS.delay_msec(10)
	return error.is_empty()

func _smtp_expect(code):
	for _i in range(64):
		var line=_line()
		if not error.is_empty():return false
		if line.length()<4 or not line.substr(0,3).is_valid_int():break
		if int(line.substr(0,3))!=code:break
		if line[3]==' ':return true
		if line[3]!='-':break
	if error.is_empty():error='Mail provider rejected the request. Check your account and app password.'
	return false

func _smtp(command,code):
	return _write(command+'\r\n') and _smtp_expect(code)

func smtp(profile,secret,message='',host='smtp.gmail.com',port=465):
	if not _connect(host,port) or not _smtp_expect(220):return _result()
	if not _smtp('EHLO dotworld.local',250):return _result()
	var login=Marshalls.raw_to_base64(PackedByteArray([0])+profile.owner.to_utf8_buffer()+PackedByteArray([0])+secret.to_utf8_buffer())
	if not _smtp('AUTH PLAIN '+login,235):return _result()
	if message.is_empty():
		close()
		return {'ok':true}
	if not _smtp('MAIL FROM:<'+profile.owner+'>',250) or not _smtp('RCPT TO:<'+profile.dot+'>',250) or not _smtp('DATA',354):return _result()
	# Losing the connection after DATA is ambiguous. Never automatically resend.
	uncertain=true
	if not _write(message+'\r\n.\r\n') or not _smtp_expect(250):return _result()
	uncertain=false
	close()
	return {'ok':true,'sent':true}

func _imap(command):
	tag_count+=1
	var tag='D'+str(tag_count)
	if not _write(tag+' '+command+'\r\n'):return {}
	var lines=[]
	var literals=[]
	for _i in range(256):
		var line=_line()
		if not error.is_empty():return {}
		if line.begins_with(tag+' '):
			if not line.begins_with(tag+' OK'):
				error='Mail provider rejected the request. Check your account and app password.'
				return {}
			return {'lines':lines,'literals':literals}
		lines.append(line)
		if line.ends_with('}'):
			var literal=Protocol.matches('\\{([0-9]{1,10})\\}$',line)
			if literal==null:
				error='Unsupported mail protocol literal.'
				return {}
			literals.append(_literal(int(literal.get_string(1))))
			if not error.is_empty():return {}
	error='Mail response exceeds the permitted command limit.'
	return {}

func imap(profile,secret,request_id='',host='imap.gmail.com',port=993):
	if not _connect(host,port):return _result()
	if not _line().begins_with('* OK'):
		error='The mail provider did not send a supported greeting.'
		return _result()
	# LOGIN is inside verified implicit TLS. Inputs cannot inject IMAP commands.
	var quoted_secret=secret.replace('\\','\\\\').replace('"','\\"')
	if _imap('LOGIN "'+profile.owner+'" "'+quoted_secret+'"').is_empty():return _result()
	if request_id.is_empty():
		close()
		return {'ok':true}
	if _imap('EXAMINE "INBOX"').is_empty():return _result()
	var search=_imap('UID SEARCH HEADER FROM "'+profile.dot+'" HEADER IN-REPLY-TO "'+Protocol.message_id(request_id)+'"')
	if search.is_empty():return _result()
	var uids=[]
	for line in search.lines:
		if line.begins_with('* SEARCH '):
			for uid in line.substr(9).split(' ',false):
				if uid.is_valid_int() and int(uid)>0:uids.append(uid)
	uids.reverse()
	for uid in uids.slice(0,8):
		# PEEK and EXAMINE keep messages unread and never mutate the inbox.
		var fetched=_imap('UID FETCH '+uid+' (BODY.PEEK[]<0.'+str(Protocol.MAX_MAIL)+'>)')
		if fetched.is_empty():return _result()
		for raw in fetched.literals:
			var reply=Protocol.accept(raw,profile,request_id)
			if not reply.is_empty():
				close()
				return {'ok':true,'reply':reply}
	close()
	return {'ok':true,'waiting':true}

func close():
	tls.disconnect_from_stream()
	tcp.disconnect_from_host()

func _result():
	close()
	return {'error':error if not error.is_empty() else 'Mail connection failed.','uncertain':uncertain}
