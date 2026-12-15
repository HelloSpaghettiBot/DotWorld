extends SceneTree
# Explicit opt-in development harness. Reads a private key file without logging
# its content; never auto-loads a developer account in a distributed game.
var app
var elapsed=0.0
var sent=false
var finished_at=0.0
var target=''
func _initialize():call_deferred('run')
func run():
	var identity=OS.get_environment('DOTWORLD_TEST_TUNNEL_ID')
	var path=OS.get_environment('DOTWORLD_TEST_TUNNEL_KEY_FILE')
	if not preload('res://scripts/dot_tunnel.gd').valid_id(identity) or not FileAccess.file_exists(path):
		push_error('Explicit private test tunnel configuration required.')
		quit(2)
		return
	app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	app.notifications_enabled=false
	target=OS.get_environment('DOTWORLD_TEST_GOAL')
	if target.is_empty():target='Explore together through our private connection'
	app.chat_transport='tunnel'
	app.dot_tunnel.status_changed.connect(func(detail):print('Connection: ',detail))
	app.dot_tunnel.connect_tunnel(identity,FileAccess.get_file_as_string(path).strip_edges())

func _process(delta):
	if not is_instance_valid(app):return false
	elapsed+=delta
	if not sent and app.dot_tunnel.available():
		sent=app._send_dot_message('Please reply here in Dot World with a short greeting, then use set_goal to set our world goal to "'+target+'". Check its receipt before saying it completed. This is the connection verification requested by your owner. ChatGPT is closed; keep the reply here in the game.')
		print('Live game message queued: ',sent)
	if sent and finished_at==0 and app.chat_request.is_empty() and app.world_goal==target:
		print('Real message/reply/action round trip observed. Verify the subscribed conversation belongs to the existing Dot before marking acceptance complete.')
		preload('res://scripts/dotlink_runtime.gd').atomic_json(app.data_dir.path_join('live-result.json'),{'reply_received':true,'world_goal_saved':true,'at':Time.get_unix_time_from_system()})
		finished_at=elapsed
	# Allow Dot to check the durable action receipt before closing the transport.
	if finished_at>0 and elapsed-finished_at>30:app._quit_application()
	if elapsed>1800:
		print('Live verification time limit reached; real connection is incomplete.')
		app._quit_application()
	return false
