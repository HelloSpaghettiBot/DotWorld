extends Node
signal status_changed(message: String)
signal connected(home: Dictionary)
const RESOURCE := 'https://dot-world-luls.elatedturnip17.chatgpt.site/mcp'
var access_token := ''
var listener := TCPServer.new()
var peers: Array[StreamPeerTCP] = []
var buffers := {}
var expected_state := ''
var verifier := ''
var callback_uri := ''
var deadline := 0
var pending_auth := false
var issued_client := ''
var rpc_id := 0

func _random():
	return Crypto.new().generate_random_bytes(32).hex_encode()

func _request(url,headers,method,payload):
	var http := HTTPRequest.new()
	http.timeout = 25
	add_child(http)
	var error = http.request(url,headers,method,payload)
	if error != OK:
		http.queue_free()
		return {'error':'Network request could not start.'}
	var result = await http.request_completed
	http.queue_free()
	var decoded = JSON.parse_string(result[3].get_string_from_utf8())
	if result[1] < 200 or result[1] >= 300:
		return {'error':'Server returned HTTP '+str(result[1])+'. Reconnect with your ChatGPT account.'}
	if not decoded is Dictionary: return {'error':'The server did not return JSON.'}
	return decoded

func call_tool(tool,args={}):
	if access_token.is_empty(): return {'error':'Connect your ChatGPT account first.'}
	rpc_id += 1
	var out = await _request(RESOURCE,PackedStringArray(['Content-Type: application/json','Accept: application/json','Authorization: Bearer '+access_token]),HTTPClient.METHOD_POST,JSON.stringify({'jsonrpc':'2.0','id':rpc_id,'method':'tools/call','params':{'name':tool,'arguments':args}}))
	if out.has('error'): return out
	var result = out.get('result',{})
	var content = result.get('content',[])
	if content.is_empty(): return {'error':'The Dot tool returned no result.'}
	if result.get('isError',false): return {'error':content[0].get('text','Activity could not be saved.')}
	var value = JSON.parse_string(content[0].get('text',''))
	return value if value is Dictionary else {'error':'Invalid home response.'}

func begin_sign_in():
	if pending_auth: return
	var error := listener.listen(0,'127.0.0.1')
	if error != OK:
		status_changed.emit('Could not open the local sign-in callback.')
		return
	var port := listener.get_local_port()
	callback_uri = 'http://127.0.0.1:'+str(port)+'/auth/callback'
	expected_state = _random()
	verifier = _random()
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(verifier.to_utf8_buffer())
	var challenge = Marshalls.raw_to_base64(context.finish()).replace('+','-').replace('/','_').replace('=','')
	var params = {'client_id':'dynamic_agent_client','agent_name_hint':'Dot World','ext_agent_host_id':'urn:uuid:'+_random(),'response_type':'code','redirect_uri':callback_uri,'scope':'openid profile email resource.invoke','resource':RESOURCE,'state':expected_state,'nonce':_random(),'code_challenge_method':'S256','code_challenge':challenge}
	var query: Array[String] = []
	for key in params: query.append(str(key).uri_encode()+'='+str(params[key]).uri_encode())
	pending_auth = true
	deadline = Time.get_ticks_msec()+180000
	status_changed.emit('Finish ChatGPT sign-in in your browser. Desktop authorization support is being verified.')
	OS.shell_open('https://auth.openai.com/api/accounts/authorize?'+'&'.join(query))

func _process(_delta):
	if not pending_auth: return
	if Time.get_ticks_msec()>deadline:
		_end_auth('Sign-in timed out. You can continue in the local studio.')
		return
	while listener.is_connection_available():
		var peer = listener.take_connection()
		peers.append(peer)
		buffers[peer.get_instance_id()] = ''
	for peer in peers.duplicate():
		peer.poll()
		if peer.get_status() != StreamPeerTCP.STATUS_CONNECTED: continue
		if peer.get_available_bytes() > 0:
			var key = peer.get_instance_id()
			buffers[key] += peer.get_utf8_string(peer.get_available_bytes())
			if buffers[key].length()>8192:
				peer.disconnect_from_host()
				peers.erase(peer)
				continue
			if '\r\n\r\n' in buffers[key]:
				var line = buffers[key].split('\r\n')[0].split(' ')
				var path = line[1] if line.size()>1 else ''
				var params := {}
				if path.begins_with('/auth/callback?'):
					for part in path.split('?',true,1)[1].split('&'):
						var pair = part.split('=',true,1)
						if pair.size()==2 and not params.has(pair[0]): params[pair[0]] = pair[1].uri_decode()
				var valid = params.get('state','')==expected_state and not expected_state.is_empty()
				var text = 'You can return to Dot World.' if valid else 'Invalid sign-in callback.'
				peer.put_data(('HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nConnection: close\r\nContent-Length: '+str(text.to_utf8_buffer().size())+'\r\n\r\n'+text).to_utf8_buffer())
				peers.erase(peer)
				if valid:
					pending_auth = false
					listener.stop()
					_exchange(params)

func _exchange(params):
	if params.has('error'):
		_end_auth('ChatGPT authorization was not completed. Your local studio is still available.')
		return
	issued_client = params.get('client_id','')
	if issued_client.is_empty() or issued_client=='dynamic_agent_client':
		_end_auth('Desktop authorization did not return a registered client. Cloud sign-in needs additional platform support.')
		return
	var values = {'grant_type':'authorization_code','client_id':issued_client,'code':params.get('code',''),'code_verifier':verifier,'redirect_uri':callback_uri,'resource':RESOURCE}
	var query: Array[String] = []
	for key in values: query.append(str(key).uri_encode()+'='+str(values[key]).uri_encode())
	var token = await _request('https://auth.openai.com/api/accounts/oauth/token',PackedStringArray(['Content-Type: application/x-www-form-urlencoded']),HTTPClient.METHOD_POST,'&'.join(query))
	verifier = ''
	expected_state = ''
	if token.has('error') or not token.has('access_token'):
		_end_auth(token.get('error','Desktop authorization is not available for this resource yet.'))
		return
	# The opaque access token is held only in memory; the MCP resource validates it.
	# No ID-token claims are consumed or treated as verified identity.
	access_token = token.access_token
	var home = await call_tool('get_dot_home')
	if home.has('error'):
		access_token = ''
		_end_auth(home.error)
		return
	status_changed.emit('Connected to your persistent Dot home.')
	connected.emit(home)

func _end_auth(message):
	pending_auth = false
	listener.stop()
	expected_state = ''
	verifier = ''
	status_changed.emit(message)
