extends Node
var requests=[]
# Public HTTPS only. Resolve once, validate every address, dial a validated IP,
# and retain the original TLS identity and Host. No redirects or system proxy.
static func public_address(address: String):
	if not address.is_valid_ip_address():return false
	if ':' in address:
		# Only global IPv6 unicast; exclude transition and special-use allocations.
		var words=address.to_lower().split(':')
		var first=words[0].hex_to_int()
		var second=words[1].hex_to_int() if words.size()>1 and not words[1].is_empty() else 0
		return first>=0x2000 and first<=0x3fff and first!=0x2002 and not (first==0x2001 and (second<0x200 or second==0xdb8)) and not (first==0x3fff and second<0x1000)
	var parts=address.split('.')
	if parts.size()!=4:return false
	var a=int(parts[0]);var b=int(parts[1]);var c=int(parts[2])
	if a==0 or a==10 or a==127 or a>=224:return false
	if a==100 and b>=64 and b<=127:return false
	if a==169 and b==254 or a==172 and b>=16 and b<=31:return false
	if a==192 and (b==168 or b==0 and c in [0,2] or b==88 and c==99):return false
	if a==198 and (b in [18,19] or b==51 and c==100):return false
	if a==203 and b==0 and c==113:return false
	return true

static func target(url):
	if not url is String or url.length()>2048:return {}
	var regex=RegEx.new()
	regex.compile('^https://([A-Za-z0-9](?:[A-Za-z0-9.-]*[A-Za-z0-9])?)(?::443)?(/[^\\s#]*)?$')
	var found=regex.search(url)
	if found==null:return {}
	var host=found.get_string(1).to_lower()
	if host.is_valid_ip_address() or '..' in host or not '.' in host:return {}
	return {'host':host,'path':found.get_string(2) if not found.get_string(2).is_empty() else '/'}

static func signed_headers(subscription,event_id,body,timestamp):
	var key=Marshalls.base64_to_raw(str(subscription.secret).trim_prefix('whsec_'))
	var payload=(event_id+'.'+str(timestamp)+'.'+body).to_utf8_buffer()
	var signature=Marshalls.raw_to_base64(Crypto.new().hmac_digest(HashingContext.HASH_SHA256,key,payload))
	var signatures='v1,'+signature
	if subscription.get('rotate_until',0)>timestamp and subscription.get('previous_secret','').begins_with('whsec_'):
		var previous=Marshalls.base64_to_raw(subscription.previous_secret.substr(6))
		signatures+=' v1,'+Marshalls.raw_to_base64(Crypto.new().hmac_digest(HashingContext.HASH_SHA256,previous,payload))
	return PackedStringArray(['Content-Type: application/json','webhook-id: '+event_id,'webhook-timestamp: '+str(timestamp),'webhook-signature: '+signatures,'X-MCP-Subscription-Id: '+subscription.id])

func cancel_all():
	for request in requests.duplicate():
		if is_instance_valid(request):
			request.cancel_request()
			request.request_completed.emit(HTTPRequest.RESULT_REQUEST_FAILED,0,PackedStringArray(),PackedByteArray())
	requests.clear()

func post(url,headers,body,deadline=-1):
	if deadline>=0 and Time.get_ticks_usec()>=deadline:return {'code':0,'reason':'deadline'}
	var destination=target(url)
	if destination.is_empty():return {'code':0,'reason':'invalid_url'}
	var addresses=Array(IP.resolve_hostname_addresses(destination.host,IP.TYPE_ANY))
	if addresses.is_empty():return {'code':0,'reason':'dns'}
	for address in addresses:
		if not public_address(address):return {'code':0,'reason':'non_public_address'}
	# Prefer IPv4 when both families exist, including desktop networks whose
	# resolver returns IPv6 despite having no working IPv6 route.
	addresses.sort_custom(func(a,b):return not ':' in a and ':' in b)
	var request=HTTPRequest.new()
	request.timeout=minf(10,maxf(0.001,(deadline-Time.get_ticks_usec())/1000000.0)) if deadline>=0 else 10
	request.max_redirects=0
	request.body_size_limit=16384
	request.set_tls_options(TLSOptions.client(null,destination.host))
	add_child(request)
	requests.append(request)
	var address=addresses[0]
	if ':' in address:address='['+address+']'
	var sent=headers.duplicate()
	sent.append('Host: '+destination.host)
	var started=request.request('https://'+address+destination.path,sent,HTTPClient.METHOD_POST,body)
	if started!=OK:
		requests.erase(request)
		request.queue_free()
		return {'code':0,'reason':'connect'}
	var result=await request.request_completed
	requests.erase(request)
	request.queue_free()
	if result[0]!=HTTPRequest.RESULT_SUCCESS:return {'code':int(result[1]),'reason':'transport','transport_result':int(result[0])}
	return {'code':int(result[1]),'body':result[3].get_string_from_utf8()}
