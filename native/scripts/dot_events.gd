extends Node
signal changed
const Webhook=preload('res://scripts/dot_webhook.gd')
const Runtime=preload('res://scripts/dotlink_runtime.gd')
var root=''
var principal=''
var subscriptions={}
var outbox={}
var sender
var delivering=false
var generation=0
var subscription_versions={}
var status='Waiting for your Dot to subscribe.'

func configure(directory,owner):
	root=directory
	principal=owner
	sender=Webhook.new()
	add_child(sender)
	var path=root.path_join('dot-events.json')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	if saved is Dictionary and saved.get('principal')==principal:
		if saved.get('subscriptions') is Dictionary:subscriptions=saved.subscriptions
		if saved.get('outbox') is Dictionary:outbox=saved.outbox
	for id in subscriptions.keys():
		var item=subscriptions[id]
		if not item is Dictionary or item.get('id')!=id or not item.get('secret') is String or not item.secret.begins_with('whsec_') or Webhook.target(item.get('url')).is_empty():
			subscriptions.erase(id)
			continue
		if not item.get('expires') is float and not item.get('expires') is int or not is_finite(float(item.expires)) or item.expires<=Time.get_unix_time_from_system():subscriptions.erase(id)
	for id in outbox.keys():
		var item=outbox[id]
		if not item is Dictionary or not item.get('event') is Dictionary or item.event.get('eventId')!=id or not item.get('targets') is Array or not item.get('attempts') is float and not item.get('attempts') is int or not item.get('next') is float and not item.get('next') is int:outbox.erase(id)

func persist():
	return Runtime.atomic_json(root.path_join('dot-events.json'),{'principal':principal,'subscriptions':subscriptions,'outbox':outbox})

func active():
	for subscription in subscriptions.values():
		if subscription.expires>Time.get_unix_time_from_system():return true
	return false

func catalog():
	return [{'name':'message.created','description':'A message the owner typed in this local Dot World game. Subscribe once to answer in the game using reply_to_player; world actions are separate tools with durable receipts.','delivery':['webhook'],'inputSchema':{'type':'object','properties':{},'additionalProperties':false},'payloadSchema':{'type':'object','properties':{'request_id':{'type':'string'},'text':{'type':'string'},'world':{'type':'object'}},'required':['request_id','text','world'],'additionalProperties':false}}]

func subscribe(params,deadline=-1):
	if not params is Dictionary or params.get('name')!='message.created' or params.get('arguments',{})!={} or params.get('cursor')!=null:return {'error':{'code':-32602,'message':'Expected message.created, empty arguments and no replay cursor.'}}
	var delivery=params.get('delivery',{})
	if not delivery is Dictionary or delivery.get('mode')!='webhook' or Webhook.target(delivery.get('url','')).is_empty():return {'error':{'code':-32602,'message':'An HTTPS webhook destination is required.'}}
	var secret=delivery.get('secret','')
	if not secret is String or not secret.begins_with('whsec_') or secret.length()>100:return {'error':{'code':-32602,'message':'Invalid webhook signing secret.'}}
	var key=Marshalls.base64_to_raw(secret.substr(6))
	if key.size()<24 or key.size()>64 or Marshalls.raw_to_base64(key)!=secret.substr(6):return {'error':{'code':-32602,'message':'Invalid webhook signing secret.'}}
	var ttl=86400.0
	if params.has('ttlMs') and params.ttlMs!=null:
		if not params.ttlMs is int and not params.ttlMs is float or not is_finite(float(params.ttlMs)) or params.ttlMs<=0:return {'error':{'code':-32602,'message':'ttlMs must be a positive duration or null.'}}
		ttl=clampf(float(params.ttlMs)/1000.0,60.0,86400.0)
	var subscription={'id':'sub_'+JSON.stringify([principal,delivery.url,'message.created',{}]).sha256_text().substr(0,32),'url':delivery.url,'secret':secret,'expires':Time.get_unix_time_from_system()+ttl}
	var version=subscription_versions.get(subscription.id,0)+1
	subscription_versions[subscription.id]=version
	var challenge=Crypto.new().generate_random_bytes(32).hex_encode()
	var body=JSON.stringify({'type':'verification','challenge':challenge})
	var event_id='verify_'+Crypto.new().generate_random_bytes(16).hex_encode()
	var epoch=generation
	var result=await sender.post(subscription.url,Webhook.signed_headers(subscription,event_id,body,int(Time.get_unix_time_from_system())),body,deadline)
	if epoch!=generation or subscription_versions.get(subscription.id)!=version:return {'error':{'code':-32015,'message':'Subscription was cancelled or superseded.','data':{'reason':'cancelled'}}}
	if deadline>=0 and Time.get_ticks_usec()>=deadline:return {'error':{'code':-32015,'message':'Subscription verification expired.','data':{'reason':'deadline'}}}
	if not result is Dictionary:return {'error':{'code':-32015,'message':'Callback transport failed.','data':{'reason':'transport_internal'}}}
	var response=JSON.parse_string(result.get('body',''))
	if result.code<200 or result.code>=300 or not response is Dictionary or not response.get('challenge') is String or not Crypto.new().constant_time_compare(response.challenge.to_utf8_buffer(),challenge.to_utf8_buffer()):return {'error':{'code':-32015,'message':'Webhook verification failed.','data':{'reason':result.get('reason','challenge_failed'),'http_status':result.code,'transport_result':result.get('transport_result',0)}}}
	var previous=subscriptions.duplicate(true)
	if subscriptions.has(subscription.id) and subscriptions[subscription.id].secret!=secret:
		subscription.previous_secret=subscriptions[subscription.id].secret
		subscription.rotate_until=Time.get_unix_time_from_system()+300
	subscriptions[subscription.id]=subscription
	if not persist():
		subscriptions=previous
		return {'error':{'code':-32603,'message':'Could not persist the subscription.'}}
	status='Your Dot subscribed. Game messages can now be delivered.'
	changed.emit()
	return {'result':{'id':subscription.id,'refreshBefore':Time.get_datetime_string_from_unix_time(int(subscription.expires))+'Z','cursor':null,'truncated':false}}

func unsubscribe(params):
	if not params is Dictionary or params.get('name')!='message.created' or params.get('arguments',{})!={} or not params.get('delivery') is Dictionary or params.delivery.get('mode')!='webhook' or Webhook.target(params.delivery.get('url','')).is_empty():return {'error':{'code':-32602,'message':'Original event name, arguments and callback URL required.'}}
	var id='sub_'+JSON.stringify([principal,params.delivery.url,'message.created',{}]).sha256_text().substr(0,32)
	subscription_versions[id]=subscription_versions.get(id,0)+1
	var previous=subscriptions.duplicate(true)
	subscriptions.erase(id)
	if not persist():
		subscriptions=previous
		return {'error':{'code':-32603,'message':'Could not persist unsubscribe.'}}
	changed.emit()
	return {'result':{}}

func enqueue(id,text,world):
	if not active() or outbox.size()>=100 or outbox.has(id):return false
	var targets=[]
	for subscription in subscriptions.values():
		if subscription.expires>Time.get_unix_time_from_system():targets.append(subscription.id)
	var event={'eventId':id,'name':'message.created','timestamp':Time.get_datetime_string_from_system(true)+'Z','data':{'request_id':id,'text':text,'world':world},'cursor':null}
	outbox[id]={'event':event,'targets':targets,'attempts':0,'next':0,'state':'pending'}
	if persist():return true
	outbox.erase(id)
	return false

func cancel(id):
	var previous=outbox.duplicate(true)
	outbox.erase(id)
	if persist():return true
	outbox=previous
	return false

func retry(id):
	if not outbox.has(id) or outbox[id].get('state')!='failed' or not active():return false
	var previous=outbox.duplicate(true)
	var targets=[]
	for subscription in subscriptions.values():
		if subscription.expires>Time.get_unix_time_from_system():targets.append(subscription.id)
	outbox[id].merge({'targets':targets,'attempts':0,'next':0,'state':'pending'},true)
	if persist():return true
	outbox=previous
	return false

func stop():
	generation+=1
	if is_instance_valid(sender) and sender.has_method('cancel_all'):sender.cancel_all()

func deliver():
	if delivering:return
	delivering=true
	var epoch=generation
	for id in outbox.keys():
		if not outbox.has(id):continue
		var item=outbox[id]
		if item.get('state','pending')!='pending':continue
		if item.next>Time.get_unix_time_from_system():continue
		for target_id in item.targets.duplicate():
			if not subscriptions.has(target_id) or subscriptions[target_id].expires<=Time.get_unix_time_from_system():
				item.targets.erase(target_id)
				continue
			var subscription=subscriptions[target_id]
			var body=JSON.stringify(item.event)
			var response=await sender.post(subscription.url,Webhook.signed_headers(subscription,id,body,int(Time.get_unix_time_from_system())),body)
			if epoch!=generation:
				delivering=false
				return
			if not outbox.has(id):break # Cancelled while HTTP was in flight.
			if response.code>=200 and response.code<300:
				item.targets.erase(target_id)
				item.accepted=true
				status='Message delivered to ChatGPT. Waiting for your Dot’s reply.'
			elif response.code in [410,413] or response.code>=300 and response.code<500 and response.code!=429:
				item.targets.erase(target_id)
				status='ChatGPT rejected the event. Reconnect your Dot before sending again.'
				if response.code==410:subscriptions.erase(target_id)
			else:status='Message delivery interrupted; the same event will retry.'
		if not outbox.has(id):continue
		item.attempts+=1
		item.next=Time.get_unix_time_from_system()+minf(60,pow(2,item.attempts))
		if item.targets.is_empty():
			# Keep the acknowledgement until the actual reply is safely saved.
			# Restart must not resend a message ChatGPT already accepted.
			item.state='delivered' if item.get('accepted',false) else 'failed'
			if item.state=='failed':status='Message delivery stopped. Reconnect your Dot, then use Retry in Connect.'
		elif item.attempts>=8:
			item.state='failed'
			status='Message delivery stopped after repeated network failures. Use Retry in Connect.'
		persist()
		changed.emit()
	delivering=false
