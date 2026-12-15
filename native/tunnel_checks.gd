extends SceneTree
const Tunnel=preload('res://scripts/dot_tunnel.gd')
const Events=preload('res://scripts/dot_events.gd')
const Webhook=preload('res://scripts/dot_webhook.gd')
var passed=0
var failed=0

class CallbackFixture extends Node:
	var requests=[]
	var code=200
	var echo=true
	var on_post:Callable
	func post(url,headers,body,_deadline=-1):
		requests.append({'url':url,'headers':headers,'body':body})
		if on_post.is_valid():on_post.call()
		var value=JSON.parse_string(body)
		return {'code':code,'body':JSON.stringify({'challenge':value.get('challenge','') if echo else 'wrong'})}

func check(value,message):
	if value:passed+=1
	else:
		failed+=1
		push_error(message)

func _initialize():call_deferred('run')

func run():
	check(Tunnel.timeout_us('30s')==30000000 and Tunnel.timeout_us('4500ms')==4500000 and Tunnel.timeout_us('0s')==0,'Wire response timeouts preserve durations and immediate expiry')
	for value in [null,30,'4.5s','-1s','1m30s',' 1s','999999999999999999999h']:
		check(Tunnel.timeout_us(value)==-1,'Malformed response timeout retains legacy behavior')
	for address in ['127.0.0.1','10.1.2.3','172.16.1.1','192.168.1.1','169.254.169.254','100.64.1.1','192.0.2.1','198.18.0.1','198.51.100.1','203.0.113.1','224.0.0.1','::1','::ffff:127.0.0.1','fc00::1','fe80::1','2001:db8::1','2002:c000:0201::1','3fff::1']:
		check(not Webhook.public_address(address),'Nonpublic or transition destination blocked: '+address)
	for address in ['1.1.1.1','8.8.8.8','2606:4700:4700::1111']:check(Webhook.public_address(address),'Public destination allowed: '+address)
	for url in ['http://example.com/x','https://user:pass@example.com/x','https://example.com/x#fragment','https://127.0.0.1/x','https://example.com:8443/x','https://example.com/x\r\nInjected: yes']:
		check(Webhook.target(url).is_empty(),'Invalid webhook URL rejected')
	var key='whsec_'+Marshalls.raw_to_base64('k'.repeat(32).to_utf8_buffer())
	var headers=Webhook.signed_headers({'id':'sub_fixture','secret':key},'evt_fixture','{"text":"hello"}',1700000000)
	check(headers[3]=='webhook-signature: v1,S724Cjgeeg+ULgzTUhuhEIC/Ft5HmGcvhKU913v2btc=','Standard Webhooks exact-byte signature matches independent fixture')
	var app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	app.notifications_enabled=false
	var tunnel=app.dot_tunnel
	var credentials=preload('res://scripts/dot_credentials.gd')
	var fixture_identity='tunnel_'+'a'.repeat(32)
	var fixture_runtime='synthetic_runtime_'+'x'.repeat(32)
	check(credentials.save(app.data_dir,fixture_identity,fixture_runtime,'synthetic long passphrase for tests'),'Desktop credential file saves with explicit passphrase')
	check(not FileAccess.get_file_as_bytes(app.data_dir.path_join(credentials.FILE)).hex_encode().contains(fixture_runtime.to_utf8_buffer().hex_encode()),'Encrypted desktop file excludes the plaintext runtime key')
	check(credentials.load_saved(app.data_dir,'synthetic long passphrase for tests').get('key')==fixture_runtime,'Desktop credential unlock restores the same private runtime key')
	check(credentials.forget(app.data_dir) and not credentials.exists(app.data_dir),'Forget removes the saved private connection')
	tunnel.tunnel_id='tunnel_'+'a'.repeat(32)
	var events=Events.new()
	tunnel.add_child(events)
	tunnel.events=events
	events.configure(app.data_dir,tunnel.tunnel_id)
	events.sender.queue_free()
	var fixture=CallbackFixture.new()
	events.add_child(fixture)
	events.sender=fixture
	var params={'name':'message.created','arguments':{},'delivery':{'mode':'webhook','url':'https://callback.example.com/incoming','secret':key},'ttlMs':120000}
	fixture.echo=false
	check((await events.subscribe(params)).has('error') and not events.active(),'Failed challenge never activates subscription')
	fixture.echo=true
	var response=await events.subscribe(params)
	check(response.has('result') and events.active(),'Verified subscription activates delivery')
	var subscription=response.result.id
	check((await events.subscribe(params)).result.id==subscription and events.subscriptions.size()==1,'Subscription refresh is idempotent')
	check(events.subscriptions[subscription].expires<Time.get_unix_time_from_system()+121,'Requested subscription lifetime is honored')
	var restored=Events.new()
	tunnel.add_child(restored)
	restored.configure(app.data_dir,tunnel.tunnel_id)
	check(restored.active(),'Subscription survives native process-state reload')
	restored.queue_free()
	var stranger=Events.new()
	tunnel.add_child(stranger)
	stranger.configure(app.data_dir,'tunnel_'+'b'.repeat(32))
	check(not stranger.active(),'Different connection cannot inherit another player subscription')
	stranger.queue_free()
	fixture.on_post=func():events.unsubscribe(params)
	check((await events.subscribe(params)).has('error') and not events.active(),'Unsubscribe during callback verification prevents late reactivation')
	fixture.on_post=Callable()
	await events.subscribe(params)
	var rotated=params.duplicate(true)
	rotated.delivery.secret='whsec_'+Marshalls.raw_to_base64('r'.repeat(32).to_utf8_buffer())
	await events.subscribe(rotated)
	var rotation_headers=Webhook.signed_headers(events.subscriptions[subscription],'rotation','{}',int(Time.get_unix_time_from_system()))
	check(rotation_headers[3].count('v1,')==2,'Signing-key rotation overlaps old and new signatures briefly')
	rotation_headers=Webhook.signed_headers(events.subscriptions[subscription],'rotation','{}',int(Time.get_unix_time_from_system())+301)
	check(rotation_headers[3].count('v1,')==1,'Old signing key stops being used after the rotation window')
	tunnel.running=true
	tunnel.polling=true # No external network in this synthetic suite.
	check(not tunnel.available(),'A saved callback cannot send messages before the runtime key is authenticated')
	tunnel._confirmed_connection(true)
	check(tunnel.available() and tunnel.status.contains('Chat here'),'Restored connection enables chat and reports readiness after authentication')
	app.chat_transport='tunnel'
	app.chat_request=''
	check(app._send_dot_message('Synthetic protocol check; no real Dot contacted'),'Chat request durably enters native event outbox')
	var id=app.chat_request
	check(events.outbox.has(id) and events.outbox[id].event.data.text=='Synthetic protocol check; no real Dot contacted','Event contains user data and correlated request ID')
	events.cancel(id)
	tunnel._recover_pending()
	check(events.outbox.has(id) and app.chat_request==id,'Crash between saving chat and queuing its event recovers the same request ID')
	fixture.code=503
	await events.deliver()
	check(events.outbox.has(id) and events.outbox[id].attempts==1,'Transient callback failure retains same event for retry')
	events.outbox[id].attempts=7
	events.outbox[id].next=0
	await events.deliver()
	check(events.outbox[id].state=='failed','Repeated delivery failures have a durable failed state')
	check(events.retry(id) and events.outbox[id].event.eventId==id and events.outbox[id].attempts==0,'Explicit retry reuses the original event ID')
	events.outbox[id].next=0
	fixture.code=202
	await events.deliver()
	check(events.outbox[id].state=='delivered' and app.chat_request==id,'Webhook acceptance is durably remembered while waiting for the actual reply')
	var delivery_count=fixture.requests.size()
	await events.deliver()
	check(fixture.requests.size()==delivery_count,'Accepted event is never resent while waiting for Dot')
	var value=tunnel.call_tool({'name':'reply_to_player','arguments':{'request_id':'c'.repeat(32),'text':'wrong request'}})
	check(value.has('error') and app.chat_request==id,'Unrelated reply cannot consume pending message')
	value=tunnel.call_tool({'name':'reply_to_player','arguments':{'request_id':id,'text':'Synthetic callback reply'}})
	check(value.get('status')=='received' and app.chat_request.is_empty(),'Correlated tool reply reaches native transcript')
	var count=app.chat_messages.size()
	value=tunnel.call_tool({'name':'reply_to_player','arguments':{'request_id':id,'text':'Synthetic callback reply'}})
	check(value.get('status')=='already_received' and app.chat_messages.size()==count,'Retried reply is acknowledged without duplicating chat')
	check(app._send_dot_message('Synthetic cancellation race'),'Second fixture message queues')
	var cancelled=app.chat_request
	fixture.on_post=func():app._stop_chat_wait()
	await events.deliver()
	fixture.on_post=Callable()
	check(app.chat_request.is_empty() and not events.outbox.has(cancelled),'Cancellation during HTTP delivery cannot resurrect the event')
	var action_id='d'.repeat(32)
	await tunnel._command({'request_id':'expired_fixture','shard_token':'original_fixture_token','command_type':'jsonrpc','response_timeout':'0s','jsonrpc':{'jsonrpc':'2.0','id':12,'method':'tools/call','params':{'name':'set_goal','arguments':{'event_id':action_id,'goal':'Expired command must not execute'}}}},tunnel.generation,Time.get_ticks_usec())
	check(not FileAccess.file_exists(app.data_dir.path_join('dotlink/inbox/'+action_id+'.json')),'Expired poll command cannot execute a world action or upload a late response')
	value=tunnel.call_tool({'name':'set_goal','arguments':{'event_id':action_id,'goal':'Native tunnel fixture goal'}})
	check(value.get('status')=='queued' and app.world_goal!='Native tunnel fixture goal','Tool result reports queued work truthfully')
	app._poll_dotlink()
	value=tunnel.call_tool({'name':'get_command_status','arguments':{'command_id':action_id}})
	check(value.get('status')=='completed' and app.world_goal=='Native tunnel fixture goal','Command executes through real native world rules and receipt')
	var discovery=await tunnel.dispatch({'jsonrpc':'2.0','id':9,'method':'initialize'})
	check(discovery.result.capabilities.has('events'),'MCP discovery advertises implemented events')
	discovery=await tunnel.dispatch({'jsonrpc':'2.0','id':10,'method':'server/discover','params':{}})
	check(discovery.result.resultType=='complete' and discovery.result.supportedVersions==['2026-07-28'] and discovery.result.has('cacheScope') and discovery.result.has('ttlMs'),'Modern discovery includes the required result and cache fields')
	discovery=await tunnel.dispatch({'jsonrpc':'2.0','id':11,'method':'tools/list','params':{}})
	check(discovery.result.resultType=='complete' and discovery.result.has('ttlMs') and discovery.result.has('cacheScope'),'Modern tools/list works when the caller negotiated outside params')
	var numeric_rpc=JSON.parse_string('{"jsonrpc":"2.0","id":0,"method":"tools/list"}')
	discovery=await tunnel.dispatch(numeric_rpc)
	check(discovery.id is int and JSON.stringify(discovery).contains('"id":0,'),'JSON numeric IDs retain integer wire representation for strict clients')
	tunnel._learn_hint(PackedStringArray(['X-Tunnel-Shard-Token: poll-owner']))
	check(tunnel.poll_hint=='poll-owner','Valid polling hint learned')
	tunnel._learn_hint(PackedStringArray(['X-Tunnel-Shard-Token: first','X-Tunnel-Shard-Token: second']))
	check(tunnel.poll_hint=='poll-owner','Duplicate shard headers do not replace the polling hint')
	tunnel._learn_hint(PackedStringArray(['X-Tunnel-Shard-Token: unsafe,combined']))
	check(tunnel.poll_hint=='poll-owner','Combined or malformed polling hint rejected')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(not JSON.stringify(saved).contains(key) and not saved.has('runtime_key'),'Game save excludes webhook and API credentials')
	check(events.unsubscribe(params).has('result') and not events.active(),'Protocol unsubscribe stops matching subscription')
	check(events.unsubscribe(params).has('result'),'Repeated unsubscribe is idempotent')
	tunnel.running=false
	app.queue_free()
	await process_frame
	print('Native private-tunnel checks: ',passed,' passed, ',failed,' failed (synthetic; no actual Dot contacted).')
	quit(1 if failed else 0)
