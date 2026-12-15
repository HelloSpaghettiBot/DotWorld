extends Node
# Opt-in QA entry point, excluded from public exports. Inject configuration only
# into the QA app's private data directory AFTER installation, never APK assets.
const Runtime=preload('res://scripts/dotlink_runtime.gd')
var app
var target=''
var elapsed=0.0
var sent=false
var finished_at=0.0
var phase=0

func _process(delta):
	elapsed+=delta
	if not is_instance_valid(app):
		var path=OS.get_user_data_dir().path_join('connection-test.json')
		var state_path=OS.get_user_data_dir().path_join('connection-test-state.json')
		var config={}
		if FileAccess.file_exists(path):
			config=JSON.parse_string(FileAccess.get_file_as_string(path))
			DirAccess.remove_absolute(path)
			if not config is Dictionary or not config.get('target') is String or not config.get('key') is String or not preload('res://scripts/dot_tunnel.gd').valid_id(config.get('tunnel_id')):
				push_error('Explicit private QA configuration required.')
				get_tree().quit(2)
				return
			target=config.target
			var store=preload('res://scripts/dot_credentials.gd')
			print('QA native plugin present: ',Engine.has_singleton('DotWorldBridge'),'; Keystore methods available: ',store.android_store())
			if not store.android_store() or not store.save(OS.get_user_data_dir(),config.tunnel_id,config.key) or store.load_saved(OS.get_user_data_dir())!= {'tunnel_id':config.tunnel_id,'key':config.key}:
				if Engine.has_singleton('DotWorldBridge'):print('QA storage status: ',Engine.get_singleton('DotWorldBridge').connectionStorageStatus())
				push_error('QA device Keystore save/load failed.')
				get_tree().quit(2)
				return
			Runtime.atomic_json(state_path,{'target':target,'phase':0})
			config.clear()
		elif FileAccess.file_exists(state_path):
			var saved=JSON.parse_string(FileAccess.get_file_as_string(state_path))
			target=saved.target
			phase=int(saved.phase)
		else:return
		if not target.is_empty():
			app=load('res://main.tscn').instantiate()
			get_tree().root.add_child(app)
			app.notifications_enabled=false
			app.chat_transport='tunnel'
			app.dot_tunnel.trace_enabled=true
			app.dot_tunnel.status_changed.connect(func(detail):print('QA connection: ',detail))
			app._restore_private_connection()
			if phase==1:target+=' after restart'
		return
	if not sent and app.dot_tunnel.available():
		sent=app._send_dot_message('Please greet me here in Dot World on Android, then use set_goal to set our world goal to "'+target+'". Check its receipt before saying it completed. This is your owner’s Android connection test: the ChatGPT app is absent, ChatGPT’s browser tab is closed, and there is no desktop game helper. Please keep your reply inside this game.')
		print('QA actual Android message queued: ',sent)
	if sent and finished_at==0 and app.chat_request.is_empty() and app.world_goal==target:
		finished_at=elapsed
		var name='first-result.json' if phase==0 else 'live-result.json'
		Runtime.atomic_json(app.data_dir.path_join(name),{'platform':OS.get_name(),'reply_received':true,'world_goal_saved':true,'keystore_reload':phase==1,'at':Time.get_unix_time_from_system()})
		if phase==0:Runtime.atomic_json(app.data_dir.path_join('connection-test-state.json'),{'target':target,'phase':1})
		print('QA actual Android Dot reply and world action received.')
		app.chat_overlay.focus_chat()
	if finished_at>0 and elapsed-finished_at>45:app._quit_application()
	if elapsed>1200:
		push_error('QA connection deadline reached; actual round trip incomplete.')
		get_tree().quit(2)
