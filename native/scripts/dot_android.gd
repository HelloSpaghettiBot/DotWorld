extends Node
signal status_changed(detail)
signal reply_received(reply)
var bridge
var current := {}
var timer := 0.0
var last_detail := ''
var last_flags := ''

func _ready():
	if Engine.has_singleton('DotWorldBridge'):bridge=Engine.get_singleton('DotWorldBridge')
	call_deferred('refresh')

func _process(delta):
	timer+=delta
	if timer<1.0:return
	timer=0.0
	refresh()

func refresh():
	if bridge==null:return
	var value=JSON.parse_string(bridge.status())
	if not value is Dictionary:return
	current=value
	var detail=str(current.get('detail',''))
	var flags=str([current.get('installed',false),current.get('enabled',false),current.get('consent',false)])
	if detail.is_empty():
		detail='App bridge ready. Messages open your Dot for review in ChatGPT.' if available() else 'Open Connect to install ChatGPT and enable its on-device bridge.'
	if detail!=last_detail or flags!=last_flags:
		last_detail=detail
		last_flags=flags
		status_changed.emit(detail)
	if current.get('phase')=='received' and current.get('reply') is Dictionary:
		reply_received.emit(current.reply)

func available():return bridge!=null and current.get('installed',false) and current.get('enabled',false) and current.get('consent',false)
func setup():
	if bridge!=null:bridge.setup()
func open_dot():return bridge!=null and bridge.openDot()
func begin(id,prompt):return available() and bridge.begin(id,prompt)
func copy_pending(id):return bridge!=null and bridge.copyPending(id)
func clear(id):
	if bridge!=null:bridge.clear(id)
	refresh()
func disconnect_bridge():
	if bridge!=null:bridge.disconnectBridge()
	refresh()
