extends SceneTree
const Protocol=preload('res://scripts/dot_app_protocol.gd')
var checked=0
var failed=0

class NativeFixture extends RefCounted:
	var value={'installed':true,'enabled':true,'consent':true}
	var starts=0
	var cleared=[]
	func status():return JSON.stringify(value)
	func begin(id,_prompt):
		starts+=1
		value.id=id
		value.phase='review'
		return true
	func clear(id):
		cleared.append(id)
		if value.get('id')==id:value={'installed':true,'enabled':true,'consent':true}
	func disconnectBridge():value={'installed':true,'enabled':true,'consent':false}

func check(value,message):
	if value:checked+=1
	else:
		push_error(message)
		failed+=1

func _initialize():call_deferred('run')

func run():
	var id='a'.repeat(32)
	var prompt=Protocol.request_body(id,'Hello, my Dot',{'world':'home'})
	check(prompt.contains(id) and prompt.contains('Hello, my Dot'),'User message and fresh request ID are included')
	check(not prompt.contains('"request_id"') and not prompt.contains('"source"'),'Outgoing prompt cannot echo a complete matching response example')
	check(Protocol.request_body('wrong','hello',{}).is_empty(),'Invalid request ID rejected')
	check(Protocol.request_body(id,'',{}).is_empty(),'Empty message rejected')
	check(Protocol.request_body(id,'x'.repeat(6001),{}).is_empty(),'Oversized user message rejected')
	check(Protocol.request_body(id,'hello',{'huge':'x'.repeat(24000)}).is_empty(),'Oversized context rejected')
	var reply={'source':'actual_chatgpt_dot','request_id':id,'text':'Synthetic bridge test only','commands':[{'tool':'set_goal','arguments':{'goal':'Bridge fixture goal'}}]}
	check(Protocol.accept_reply(reply,id),'Matching bounded reply accepted')
	check(not Protocol.accept_reply(reply,'b'.repeat(32)),'Other request rejected')
	check(not Protocol.accept_reply(reply,''),'Unsolicited reply rejected')
	for command in [{'tool':'exec','arguments':{'code':'arbitrary'}},{'tool':'move_to','arguments':{'x':9999,'z':0}},{'tool':'move_to','arguments':{'x':true,'z':0}},{'tool':'interact','arguments':{'target':'home','extra':1}}]:
		var invalid=reply.duplicate(true)
		invalid.commands=[command]
		check(not Protocol.accept_reply(invalid,id),'Unsafe or malformed game action rejected')
	var many=reply.duplicate(true)
	many.commands=[]
	for index in range(9):many.commands.append(reply.commands[0])
	check(not Protocol.accept_reply(many,id),'Command batch bounded')
	var app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	var fixture=NativeFixture.new()
	app.dot_android.bridge=fixture
	app.dot_android.refresh()
	app.chat_transport='android'
	app.chat_request=''
	app._update_chat()
	check(app.chat_overlay.input.editable,'Game chat enables with local ChatGPT permission')
	check(app._send_dot_message('Fixture request; no real Dot contacted'),'Game durably starts Android handoff')
	var pending=app.chat_request
	check(pending.length()==32 and fixture.starts==1,'One fresh request reaches native bridge')
	check(not app._send_dot_message('duplicate') and fixture.starts==1,'Pending message cannot be sent twice')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(saved.chat_request==pending and saved.chat_transport=='android','Request survives game process restart')
	app._accept_android_reply(reply)
	check(app.chat_request==pending,'Mismatched native reply ignored')
	reply.request_id=pending
	fixture.value.reply=reply
	fixture.value.phase='received'
	app.dot_android.refresh()
	check(app.chat_request.is_empty() and pending in fixture.cleared,'Accepted reply saves before native acknowledgment')
	check(app.chat_messages[-1].channel=='android' and app.chat_messages[-1].text==reply.text,'Reply reaches existing native chat')
	app._poll_dotlink()
	check(app.world_goal=='Bridge fixture goal','Reply action reaches real game rules')
	var count=app.chat_messages.size()
	app._accept_android_reply(reply)
	check(app.chat_messages.size()==count,'Repeated reply cannot duplicate chat')
	saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(saved.chat_request.is_empty() and saved.chat_messages[-1].channel=='android','Accepted transcript persists')
	check(not JSON.stringify(saved).contains('password') and not saved.has('token'),'Account credentials absent from game save')
	app.chat_request='c'.repeat(32)
	fixture.value.id=app.chat_request
	app._stop_chat_wait()
	check(app.chat_request.is_empty() and fixture.value.get('id','').is_empty(),'Cancellation clears only local pending handoff')
	app.dot_android.disconnect_bridge()
	check(not app.dot_android.available(),'Disconnect disables future handoffs')
	app._connect_panel()
	var connection_text=''
	for child in app.panel_body.get_children():
		if child is Label:connection_text+=child.text
	check(not connection_text.contains('Gmail') and not connection_text.contains('app password'),'Default Connect excludes email setup')
	app.queue_free()
	await process_frame
	print('Android app-bridge checks: ',checked,' passed, ',failed,' failed (synthetic; no actual Dot contacted).')
	quit(1 if failed else 0)
