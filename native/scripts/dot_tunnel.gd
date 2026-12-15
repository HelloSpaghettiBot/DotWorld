extends Node
signal status_changed(detail)
const Events=preload('res://scripts/dot_events.gd')
const Runtime=preload('res://scripts/dotlink_runtime.gd')
const API='https://api.openai.com/v1/tunnels/'
var main
var events
var tunnel_id=''
var runtime_key=''
var running=false
var authenticated=false
var polling=false
var retry_at=0.0
var failures=0
var generation=0
var status='Private Dot connection is not configured.'
var tools=[]
var requests=[]
var delivery_clock=0.0
var health={'polls':0,'methods':{},'last_upload':0,'invalid_commands':0}
var instance_id=Crypto.new().generate_random_bytes(16).hex_encode()
var poll_hint=''
var upload_method=''
var trace_enabled=false # Explicit QA only; records method names and HTTP codes.

func configure(game):
	main=game
	trace_enabled=OS.get_environment('DOTWORLD_CONNECTION_TRACE')=='1'
	tools=JSON.parse_string(FileAccess.get_file_as_string('res://assets/dotlink-tools.json'))

static func valid_id(value):
	var expression=RegEx.new()
	expression.compile('^tunnel_(?:[a-z0-9]{4}_)?[a-z0-9]{32}$')
	return value is String and expression.search(value)!=null

func connect_tunnel(identity,key):
	if not valid_id(identity) or not key is String or key.length()<20 or key.length()>512 or '\n' in key or '\r' in key:return false
	disconnect_tunnel()
	tunnel_id=identity
	runtime_key=key
	poll_hint=''
	events=Events.new()
	add_child(events)
	events.configure(main.data_dir,identity)
	events.changed.connect(func():
		_recover_pending()
		_status(events.status))
	_recover_pending()
	running=true
	retry_at=0
	_status('Connecting your private game to OpenAI…')
	return true

func _recover_pending():
	var pending=main.chat_request if main.chat_transport=='tunnel' and main.chat_binding==tunnel_id else ''
	for id in events.outbox.keys():
		if id!=pending:events.cancel(id)
	if not pending.is_empty() and not events.outbox.has(pending):
		for message in main.chat_messages:
			if message.get('role')=='user' and message.get('id')==pending:
				events.enqueue(pending,message.text,Runtime.snapshot(main))
				break

func disconnect_tunnel():
	generation+=1
	running=false
	authenticated=false
	polling=false
	runtime_key=''
	for request in requests.duplicate():
		if is_instance_valid(request):
			request.cancel_request()
			request.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED,0,PackedStringArray(),PackedByteArray())
	requests.clear()
	if is_instance_valid(events):
		events.stop()
		events.queue_free()
	events=null
	_status('Private Dot connection disconnected.')

func available():return running and authenticated and is_instance_valid(events) and events.active()

func _status(detail):
	if status==detail:return
	status=detail
	status_changed.emit(detail)

func _confirmed_connection(recovering):
	authenticated=true
	if recovering and events.active():
		_status('Your Dot is connected. Chat here in the game.' if main.chat_request.is_empty() else 'Your private connection resumed. Waiting for your Dot’s reply.')

func _process(delta):
	if not running:return
	if not polling and Time.get_ticks_msec()>=retry_at:_poll()
	delivery_clock+=delta
	if delivery_clock>=1:
		delivery_clock=0
		if authenticated and is_instance_valid(events):events.deliver()

func _http(path,method,body='',extra=PackedStringArray(),deadline=-1):
	if deadline>=0 and Time.get_ticks_usec()>=deadline:return {'code':0}
	var request=HTTPRequest.new()
	request.timeout=minf(20,maxf(0.001,(deadline-Time.get_ticks_usec())/1000000.0)) if deadline>=0 else 20
	request.max_redirects=0
	request.body_size_limit=10485760
	add_child(request)
	requests.append(request)
	var headers=PackedStringArray(['Authorization: Bearer '+runtime_key,'Content-Type: application/json','Accept: application/json','User-Agent: DotWorld/0.1.0','X-Tunnel-Client-Name: dot-world-native','X-Tunnel-Client-Version: 0.1.0','X-Tunnel-Client-Wire-Protocol-Version: 2026-08-25','X-Tunnel-MCP-Server-Info: {"version":2,"channels":[{"name":"main","stateless":true,"proc_affinity":true}]}'])
	headers.append_array(extra)
	headers.append('X-Tunnel-Client-Instance-Id: '+instance_id)
	if path.begins_with('/poll') and not poll_hint.is_empty():headers.append('X-Tunnel-Shard-Token: '+poll_hint)
	if request.request(API+tunnel_id+path,headers,method,body)!=OK:
		requests.erase(request)
		request.queue_free()
		return {'code':0}
	var response=await request.request_completed
	requests.erase(request)
	request.queue_free()
	if response[0]!=HTTPRequest.RESULT_SUCCESS:return {'code':int(response[1])}
	return {'code':int(response[1]),'body':response[3].get_string_from_utf8(),'headers':response[2],'received_us':Time.get_ticks_usec()}

static func timeout_us(value):
	# The public wire grammar is integer + unit; malformed values retain the
	# legacy no-deadline behavior. Guard Go duration's signed-64-bit ns range.
	if not value is String:return -1
	var regex=RegEx.new()
	regex.compile('^([0-9]+)(ns|us|ms|s|m|h)$')
	var found=regex.search(value)
	if found==null:return -1
	var digits=found.get_string(1).lstrip('0')
	if digits.is_empty():return 0
	var scale={'ns':1,'us':1000,'ms':1000000,'s':1000000000,'m':60000000000,'h':3600000000000}[found.get_string(2)]
	var limit=str(9223372036854775807/scale)
	if digits.length()>limit.length() or digits.length()==limit.length() and digits>limit:return -1
	return int(digits)*scale/1000

func _learn_hint(headers):
	var values=[]
	for header in headers:
		var split=header.find(':')
		if split>=0 and header.substr(0,split).to_lower()=='x-tunnel-shard-token':values.append(header.substr(split+1).strip_edges())
	if values.size()!=1 or values[0].is_empty() or values[0].length()>4096:return
	for byte in values[0].to_utf8_buffer():
		if byte<0x21 or byte>0x7e or byte==0x2c:return
	poll_hint=values[0]

func _poll():
	polling=true
	var epoch=generation
	var result=await _http('/poll?limit=8&timeout_ms=15000',HTTPClient.METHOD_GET)
	if epoch!=generation:return
	if result.code in [401,403]:
		running=false
		authenticated=false
		runtime_key=''
		_status('OpenAI denied the tunnel connection. Check the runtime key and Tunnels Read + Use permission.')
	elif result.code==204 or result.code==200:
		health.polls+=1
		var recovering=not authenticated or failures>0
		if result.code==204:
			_confirmed_connection(recovering)
			_learn_hint(result.get('headers',[]))
		failures=0
		if not events.active():_status('Private tunnel connected. Pair this game with your Dot once in ChatGPT.')
		if result.code==200:
			var received=result.get('received_us',Time.get_ticks_usec())
			var envelope=JSON.parse_string(result.get('body',''))
			health.envelope_is_object=envelope is Dictionary
			if envelope is Dictionary and envelope.get('commands') is Array:
				_confirmed_connection(recovering)
				_learn_hint(result.get('headers',[]))
				health.batch_size=envelope.commands.size()
				# Process the entire server batch, even if it exceeds the requested limit.
				for command in envelope.commands:
					if epoch!=generation:return
					await _command(command,epoch,received)
			else:
				failures=mini(failures+1,6)
				_status('OpenAI returned an unreadable tunnel response; retrying.')
	else:
		failures=mini(failures+1,6)
		_status('Private connection interrupted; reconnecting in the background.')
	_trace()
	retry_at=Time.get_ticks_msec()+(minf(60,pow(2,failures))*1000 if failures else 250)
	polling=false

func _command(command,epoch,received=-1):
	health.commands_seen=health.get('commands_seen',0)+1
	_trace()
	if not command is Dictionary or not command.get('request_id') is String or not command.get('shard_token') is String:
		health.invalid_commands+=1
		_trace()
		return
	var duration=timeout_us(command.get('response_timeout'))
	var deadline=(received if received>=0 else Time.get_ticks_usec())+duration if duration>=0 else -1
	if deadline>=0 and Time.get_ticks_usec()>=deadline:return
	var token=command.shard_token
	if token.length()>4096 or '\n' in token or '\r' in token:return
	var payload={'request_id':command.request_id,'channel':command.get('channel','main'),'resp_code':200,'resp_type':'jsonrpc_response','resp_headers':{'Content-Type':['application/json']}}
	if command.get('channel','main')!='main':return
	if command.get('command_type')=='session_termination':
		payload.resp_code=204
		payload.resp_type='session_termination_response'
	elif command.get('command_type')=='jsonrpc':
		var rpc=command.get('jsonrpc')
		if not rpc is Dictionary:return
		var method=rpc.get('method','')
		if method in ['initialize','notifications/initialized','server/discover','tools/list','tools/call','events/list','events/subscribe','events/unsubscribe','ping']:
			health.methods[method]=health.methods.get(method,0)+1
		_trace()
		if not rpc.has('id'):
			payload.resp_code=202
			payload.resp_type='notify_ack'
		else:payload.resp_json=await dispatch(rpc,deadline)
		upload_method=rpc.get('method','') if rpc.get('method','') in health.methods else 'notification'
	else:return
	if epoch!=generation or deadline>=0 and Time.get_ticks_usec()>=deadline:return
	if trace_enabled and upload_method in ['server/discover','tools/list','events/list']:
		Runtime.atomic_json(main.data_dir.path_join(upload_method.replace('/','-')+'-response.json'),payload)
	# Retry upload only: never execute a mutating MCP call twice on an upload error.
	var body=JSON.stringify(payload)
	for attempt in range(3):
		if deadline>=0 and Time.get_ticks_usec()>=deadline:return
		var response=await _http('/response',HTTPClient.METHOD_POST,body,PackedStringArray(['X-Tunnel-Shard-Token: '+token]),deadline)
		health.last_upload=response.code
		if not health.has('uploads'):health.uploads=[]
		health.uploads.append({'method':upload_method,'code':response.code})
		health.uploads=health.uploads.slice(maxi(0,health.uploads.size()-10))
		_trace()
		if epoch!=generation:return
		if response.code==200:_learn_hint(response.get('headers',[]))
		if response.code>=200 and response.code<300 or response.code>=400 and response.code<500 and response.code!=429:return
		await get_tree().create_timer(pow(2,attempt)).timeout

func _trace():
	if trace_enabled:Runtime.atomic_json(main.data_dir.path_join('connection-health.json'),health)

func dispatch(rpc,deadline=-1):
	# Godot parses every JSON number as float. Preserve integral RPC IDs on the
	# wire: strict MCP clients cannot correlate an integer ID with 0.0.
	var rpc_id=rpc.get('id')
	if rpc_id is float and is_finite(rpc_id) and rpc_id==floor(rpc_id) and absf(rpc_id)<=9007199254740991:rpc_id=int(rpc_id)
	var response={'jsonrpc':'2.0','id':rpc_id}
	if rpc.get('jsonrpc')!='2.0' or not rpc.get('method') is String:
		response.error={'code':-32600,'message':'Expected JSON-RPC 2.0.'}
		return response
	var params=rpc.get('params',{})
	match rpc.method:
		'initialize':response.result={'protocolVersion':'2025-03-26','capabilities':{'tools':{},'events':{}},'serverInfo':{'name':'Dot World private device','version':'0.1.0'}}
		'server/discover':response.result={'resultType':'complete','supportedVersions':['2026-07-28'],'capabilities':{'tools':{},'events':{}},'cacheScope':'private','ttlMs':60000}
		'ping':response.result={}
		'tools/list':response.result={'tools':tools}
		'events/list':response.result={'events':events.catalog()}
		'events/subscribe':
			response.merge(await events.subscribe(params,deadline))
			if response.has('error'):
				health.subscription_error=response.error
				_trace()
		'events/unsubscribe':response.merge(events.unsubscribe(params))
		'tools/call':
			var value=call_tool(params)
			response.result={'content':[{'type':'text','text':JSON.stringify(value)}],'isError':value.has('error')}
		_:response.error={'code':-32601,'message':'Method not implemented.'}
	# Additive result fields are also understood by legacy MCP clients. Some
	# discovery callers negotiate the version in transport headers rather than
	# repeating it in params, so list replies must be self-contained.
	if response.has('result'):
		response.result.resultType='complete'
		if rpc.method in ['tools/list','events/list']:
			response.result.cacheScope='private'
			response.result.ttlMs=60000
	return response

func call_tool(params):
	if not params is Dictionary:return {'error':'Tool arguments must be an object.'}
	var name=params.get('name','')
	var arguments=params.get('arguments',{})
	var spec={}
	for tool in tools:
		if tool.name==name:spec=tool.inputSchema
	if spec.is_empty() or not valid_arguments(arguments,spec):return {'error':'Unknown tool or invalid arguments.'}
	if not health.has('tools'):health.tools={}
	health.tools[name]=health.tools.get(name,0)+1
	_trace()
	if name=='get_world_state':return {'world':Runtime.snapshot(main),'pending_message':main.chat_request,'connection':'Private tunnel; game simulation and saves are local.'}
	if name=='get_character_state':
		var character={}
		for key in ['name','xp','coins','bond','food','joy','energy','color','accent','shape','eyes','marking','hat','accessory','owned','inventory','achievements']:
			if main.state.has(key):character[key]=main.state[key]
		return character
	if name=='reply_to_player':return main._accept_tunnel_reply(arguments)
	if name=='get_command_status':
		if main.dotlink_receipts.has(arguments.command_id):return main.dotlink_receipts[arguments.command_id]
		for folder in ['inbox','activity-inbox']:
			if FileAccess.file_exists(main.data_dir.path_join('dotlink/'+folder+'/'+arguments.command_id+'.json')):return {'command_id':arguments.command_id,'status':'queued'}
		return {'command_id':arguments.command_id,'status':'unknown'}
	var id=arguments.event_id
	if main.dotlink_receipts.has(id):return main.dotlink_receipts[id]
	var command={'id':id,'tool':name,'arguments':arguments}
	var folder='activity-inbox' if name=='report_activity' else 'inbox'
	var path=main.data_dir.path_join('dotlink/'+folder+'/'+id+'.json')
	for other in ['inbox','activity-inbox']:
		var other_path=main.data_dir.path_join('dotlink/'+other+'/'+id+'.json')
		if FileAccess.file_exists(other_path):
			var existing=JSON.parse_string(FileAccess.get_file_as_string(other_path))
			if existing!=command:return {'error':'This event_id belongs to another command.'}
			return {'command_id':id,'status':'queued'}
	if DirAccess.get_files_at(path.get_base_dir()).size()>=2000:return {'error':'Command queue is full.'}
	if not Runtime.atomic_json(path,command):return {'error':'Device storage could not save the command.'}
	return {'command_id':id,'status':'queued','message':'Check get_command_status before claiming completion.'}

static func valid_arguments(arguments,spec):
	if not arguments is Dictionary:return false
	for key in spec.get('required',[]):
		if not arguments.has(key):return false
	for key in arguments:
		if not spec.properties.has(key):return false
		var value=arguments[key]
		var rule=spec.properties[key]
		if rule.type=='string':
			if not value is String or value.strip_edges().is_empty() or value.length()<rule.get('minLength',0) or value.length()>rule.get('maxLength',10000):return false
			if rule.has('pattern'):
				var regex=RegEx.new();regex.compile(rule.pattern)
				if regex.search(value)==null:return false
		elif rule.type in ['number','integer']:
			if not value is int and not value is float or not is_finite(float(value)):return false
			if rule.type=='integer' and float(value)!=floor(float(value)):return false
			if value<rule.minimum or value>rule.maximum:return false
		else:return false
		if rule.has('enum') and not value in rule.enum:return false
	return true

func _exit_tree():
	running=false
	runtime_key=''
