extends Control
signal camera_changed(turn: float, tilt: float, zoom: float)
signal interact
signal bounce
signal world_tapped(point: Vector2)
const Layout=preload('res://scripts/mobile_layout.gd')
const ACTIONS=['dot_left','dot_right','dot_up','dot_down']
var preferences=Layout.DEFAULTS.duplicate()
var safe_area := Rect2()
var geometry := {}
var blocked := false
var fingers := {}
var stick_finger := -1
var stick_vector := Vector2.ZERO
var use_label := 'USE'
var hint_time := 8.0
var ui_hit_test: Callable

static func movement():
	for action in ACTIONS:
		if not InputMap.has_action(action):return Vector2.ZERO
	return Input.get_vector('dot_left','dot_right','dot_up','dot_down',0.0)

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	for action in ACTIONS:
		if not InputMap.has_action(action):InputMap.add_action(action)
	resized.connect(_layout)
	_layout()

func configure(prefs,area):
	preferences=Layout.settings(prefs)
	safe_area=area
	_layout()

func _layout():
	var area=safe_area if safe_area.has_area() else Rect2(Vector2.ZERO,size).grow(-14)
	geometry=Layout.controls(area,preferences)
	queue_redraw()

func set_blocked(value):
	if value==blocked:return
	blocked=value
	if blocked:release_all()
	queue_redraw()

func release_all():
	fingers.clear()
	stick_finger=-1
	_set_stick(Vector2.ZERO)

func _set_stick(value):
	stick_vector=value.limit_length()
	if stick_vector.length()<0.12:stick_vector=Vector2.ZERO
	for action in ACTIONS:Input.action_release(action)
	if stick_vector.x<0:Input.action_press('dot_left',-stick_vector.x)
	if stick_vector.x>0:Input.action_press('dot_right',stick_vector.x)
	if stick_vector.y<0:Input.action_press('dot_up',-stick_vector.y)
	if stick_vector.y>0:Input.action_press('dot_down',stick_vector.y)
	queue_redraw()

func _zone(point):
	if geometry.is_empty():return ''
	if point.distance_to(geometry.stick)<geometry.radius*1.3:return 'stick'
	if point.distance_to(geometry.use)<geometry.action_radius+10:return 'use'
	if point.distance_to(geometry.bounce)<geometry.action_radius+10:return 'bounce'
	return ''

func _input(event):
	if blocked:return
	# GUI widgets still receive normal emulated clicks. Never let a control
	# touch create a second click-to-walk behind the HUD.
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and not _zone(event.position).is_empty():
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			var zone=_zone(event.position)
			if zone.is_empty():return
			if zone=='stick' and stick_finger!=-1:
				get_viewport().set_input_as_handled()
				return
			fingers[event.index]={'kind':zone,'point':event.position,'start':event.position,'travel':0.0,'pinched':false}
			if zone=='stick':
				stick_finger=event.index
				_set_stick((event.position-geometry.stick)/geometry.radius)
			get_viewport().set_input_as_handled()
			queue_redraw()
		elif fingers.has(event.index):
			var finger=fingers[event.index]
			fingers.erase(event.index)
			if event.index==stick_finger:
				stick_finger=-1
				_set_stick(Vector2.ZERO)
			elif not event.canceled and finger.kind in ['use','bounce'] and _zone(event.position)==finger.kind:
				if finger.kind=='use':interact.emit()
				else:bounce.emit()
			elif not event.canceled and finger.kind=='look' and finger.travel<14 and not finger.pinched:world_tapped.emit(event.position)
			get_viewport().set_input_as_handled()
			queue_redraw()
	elif event is InputEventScreenDrag and fingers.has(event.index):
		var finger=fingers[event.index]
		finger.travel+=event.relative.length()
		if finger.kind=='stick':_set_stick((event.position-geometry.stick)/geometry.radius)
		elif finger.kind=='look':
			var other=-1
			for index in fingers:
				if index!=event.index and fingers[index].kind=='look':other=index
			if other>=0:
				var before=finger.point.distance_to(fingers[other].point)
				var after=event.position.distance_to(fingers[other].point)
				finger.pinched=true
				fingers[other].pinched=true
				camera_changed.emit(0,0,(before-after)*0.025)
			else:camera_changed.emit(-event.relative.x*0.005*preferences.sensitivity,event.relative.y*0.004*preferences.sensitivity,0)
		finger.point=event.position
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if blocked:return
	if event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed and not fingers.has(event.index):
		if ui_hit_test.is_valid() and ui_hit_test.call(event.position):return
		fingers[event.index]={'kind':'look','point':event.position,'start':event.position,'travel':0.0,'pinched':false}
		get_viewport().set_input_as_handled()

func _disc(center,radius,pressed=false):
	var alpha=clampf(preferences.opacity+(0.2 if pressed else 0.0),0,1)
	draw_circle(center,radius,Color(0.08,0.12,0.17,alpha*0.75),true,-1,true)
	draw_arc(center,radius,0,TAU,64,Color(0.90,0.95,1,alpha),2,true)

func _draw():
	if blocked or geometry.is_empty():return
	var stick=geometry.stick
	var radius=geometry.radius
	_disc(stick,radius,stick_finger>=0)
	draw_arc(stick,radius*0.66,0,TAU,48,Color(0.9,0.95,1,preferences.opacity*0.28),1,true)
	var thumb=stick+stick_vector*radius*0.64
	draw_circle(thumb,radius*0.35,Color(0.85,0.94,1,preferences.opacity*0.8),true,-1,true)
	draw_arc(thumb,radius*0.35,0,TAU,40,Color(1,1,1,preferences.opacity),2,true)
	for kind in ['use','bounce']:
		var held=false
		for finger in fingers.values():
			if finger.kind==kind:held=true
		var center=geometry[kind]
		_disc(center,geometry.action_radius,held)
		var font=ThemeDB.fallback_font
		var text=use_label if kind=='use' else 'HOP'
		var font_size=int(17*preferences.scale)
		var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
		draw_string(font,center+Vector2(-width*0.5,6),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color(0.95,0.98,1,clampf(preferences.opacity+0.3,0,1)))
	if hint_time>0:
		var area=safe_area if safe_area.has_area() else Rect2(Vector2.ZERO,size)
		var text='Swipe to look · Pinch to zoom'
		var font=ThemeDB.fallback_font
		var width=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x
		draw_string(font,Vector2(area.get_center().x-width/2,area.end.y-24),text,HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(1,1,1,minf(hint_time,1)*0.7))

func _process(delta):
	if hint_time>0:
		hint_time=maxf(0,hint_time-delta)
		queue_redraw()

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_EXIT_TREE]:release_all()
