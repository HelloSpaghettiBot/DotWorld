extends Node3D
const Chapter=preload('res://scripts/world_chapter.gd')
const Room = preload('res://scripts/room.gd')
const Outdoor = preload('res://scripts/outdoor.gd')
const Local = preload('res://scripts/local_state.gd')
const DotChat = preload('res://scripts/dot_chat.gd')
const DotProtocol = preload('res://scripts/dot_protocol.gd')
const Neighborhood = preload('res://scripts/neighborhood.gd')
var room
var outdoor
var prism
var state: Dictionary
var catalog: Dictionary
var revision := 0
var busy := false
var tab := 'home'
var data_dir := ''
var ui: Control
var panel: PanelContainer
var panel_body: VBoxContainer
var title_label: Label
var subtitle: Label
var balance: Label
var status_label: Label
var needs_label: Label
var toast_label: Label
var toast_time := 0.0
var last_action := 0
var preview_color := ''
var local_base: Dictionary
var pending: Array = []
var tray_pid := -1
var tray_ready := false
var tray_poll := 0.0
var tray_command := ''
var notifications_enabled := true
var tray_hidden := false
var chat_messages: Array = []
var chat_request := ''
var chat_reply_seen := ''
var chat_delivery := 'Actual Dot conversation uses the signed-in ChatGPT desktop app.'
var bridge_poll := 0.0
var dot_reply_label: Label
var local_conflicts: Array = []
var chat_overlay
var neighborhood
var at_neighborhood := false
var outside_button: Button
var neighbor_id := ''
var dotlink_pid := -1
var dotlink_poll := 0.0
var world_save_time := 0.0
var world_goal := ''
var dotlink_receipts := {}
var dotlink_active := {}
var dotlink_running := false
var roam_button: Button
var activity_model=preload('res://scripts/dot_activity.gd').new()
var activity_view := {}
var trail_target := ''
var widget_mode := false
var widget_pinned := true
var widget_shell
var widget_ui_visibility := {}
var full_window_size := Vector2i(1280,853)
var full_window_position := Vector2i.ZERO
var full_window_mode := Window.MODE_WINDOWED
var full_window_minimum := Vector2i.ZERO
var full_window_pinned := false
var dot_mail
var chat_transport := 'desktop'
var chat_binding := ''
var mail_profile := {}
var mail_verified := false
var mail_status_label: Label
var dot_android
var android_status_label: Label
var mobile_mode := false
var touch_controls
var mobile_preferences := {}
var mobile_widgets := {}
var mobile_safe := Rect2()
var mobile_layout_poll := 0.0
var dot_tunnel
var tunnel_status_label: Label

func _ready():
	Engine.max_fps=30
	mobile_mode=OS.has_feature('android') or '--touch-preview' in OS.get_cmdline_user_args()
	if mobile_mode:
		get_window().content_scale_size=Vector2i(1280,720)
		get_window().content_scale_aspect=Window.CONTENT_SCALE_ASPECT_EXPAND
		if OS.has_feature('android'):DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_tree().auto_accept_quit=false
	data_dir=OS.get_environment('DOTWORLD_DATA_DIR')
	if data_dir.is_empty(): data_dir=OS.get_user_data_dir()
	if not _desktop_bridge_available(): chat_delivery='Open Connect to set up your own Dot. Actual-Dot delivery on this platform is not yet verified.'
	DirAccess.make_dir_recursive_absolute(data_dir)
	var file=data_dir.path_join('home.json')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(file)) if FileAccess.file_exists(file) else null
	var first_home=not saved is Dictionary
	if not saved is Dictionary:
		saved={'state':Local.fresh(),'catalog':JSON.parse_string(FileAccess.get_file_as_string('res://assets/catalog.json')),'revision':0,'pending':[]}
	state=saved.get('state',Local.fresh())
	Chapter.ensure(state)
	preload('res://scripts/prism_rules.gd').ensure(state)
	catalog=saved.get('catalog',JSON.parse_string(FileAccess.get_file_as_string('res://assets/catalog.json')))
	var bundled_catalog=JSON.parse_string(FileAccess.get_file_as_string('res://assets/catalog.json'))
	if int(bundled_catalog.get('native_content_version',1))>int(catalog.get('native_content_version',1)): catalog=bundled_catalog
	revision=int(saved.get('revision',0))
	pending=saved.get('pending',[])
	notifications_enabled=saved.get('notifications_enabled',true)
	mobile_preferences=preload('res://scripts/mobile_layout.gd').settings(saved.get('mobile_controls',{}))
	widget_pinned=saved.get('widget_pinned',true)
	local_base=saved.get('base',state.duplicate(true))
	chat_messages=saved.get('chat_messages',[])
	chat_request=saved.get('chat_request','')
	if not chat_request.is_empty(): chat_delivery='Waiting for your actual Dot’s connected-computer reply. Open My Dot for controls.'
	chat_reply_seen=saved.get('chat_reply_seen','')
	chat_transport=saved.get('chat_transport','android' if OS.has_feature('android') else 'desktop')
	if chat_request.is_empty() and OS.get_environment('DOTWORLD_LEGACY_HANDOFF')!='1':chat_transport='tunnel'
	if chat_request.is_empty() and chat_transport=='mail':chat_transport='android' if OS.has_feature('android') else 'desktop'
	chat_binding=saved.get('chat_binding','')
	mail_profile=saved.get('mail_profile',{})
	mail_verified=saved.get('mail_verified',false)
	if chat_transport=='mail':chat_delivery='An older channel has a pending message. Open Connect to stop waiting before using the app connection.'
	if chat_transport=='android':chat_delivery='Connect your own Dot in the ChatGPT Android app. Review and send there; matching replies return here.'
	if chat_transport=='tunnel':chat_delivery='Open Connect to pair or unlock your own Dot. Messages and replies stay in this game.'
	dot_mail=preload('res://scripts/dot_mail.gd').new()
	add_child(dot_mail)
	dot_mail.status_changed.connect(_mail_status)
	dot_mail.reply_received.connect(_accept_mail_reply)
	dot_android=preload('res://scripts/dot_android.gd').new()
	dot_android.status_changed.connect(_android_status)
	dot_android.reply_received.connect(_accept_android_reply)
	add_child(dot_android)
	dot_tunnel=preload('res://scripts/dot_tunnel.gd').new()
	add_child(dot_tunnel)
	dot_tunnel.configure(self)
	dot_tunnel.status_changed.connect(_tunnel_status)
	for directory in ['dotlink/inbox','dotlink/receipts','dotlink/activity-inbox']:DirAccess.make_dir_recursive_absolute(data_dir.path_join(directory))
	local_conflicts=saved.get('local_conflicts',[])
	at_neighborhood=saved.get('at_neighborhood',true) if int(saved.get('world_view_version',0))>=2 else true
	world_goal=saved.get('world_goal','')
	activity_model.restore(saved.get('activity_tasks',{}))
	dotlink_receipts=saved.get('dotlink_receipts',{})
	room=Room.new()
	add_child(room)
	room.interacted.connect(_room_action)
	room.set_appearance(state)
	outdoor=Outdoor.new()
	outdoor.visible=false
	add_child(outdoor)
	neighborhood=Neighborhood.new()
	neighborhood.visible=false
	add_child(neighborhood)
	neighborhood.chosen.connect(_travel_from_neighborhood)
	neighborhood.neighbor_met.connect(_meet_neighbor)
	neighborhood.navigation_finished.connect(_dotlink_arrived)
	neighborhood.restore_position(saved.get('world_position',{}))
	neighborhood.autonomy_enabled=saved.get('autonomy_enabled',true)
	neighborhood.exploration_stops=saved.get('exploration_stops',[])
	prism=preload('res://scripts/prism_world.gd').new()
	add_child(prism)
	prism.refresh(state)
	prism.restore_position()
	prism.chosen.connect(_prism_interact)
	prism.navigation_finished.connect(_dotlink_arrived)
	_update_task_activity()
	_build_ui()
	if '--world-preview' in OS.get_cmdline_user_args():
		state.world='home'
		at_neighborhood=true
		neighborhood.restore_position({'x':0,'z':10})
		if '--trail-preview' in OS.get_cmdline_user_args():
			neighborhood.restore_position({'x':38,'z':35})
			neighborhood.camera_yaw=2.1
	if '--prism-preview' in OS.get_cmdline_user_args():
		state.world='puzzle'
		state.xp=maxi(25,state.xp)
		at_neighborhood=false
	_refresh()
	if '--atlas-preview' in OS.get_cmdline_user_args():_open('trails')
	_update_chat()
	if first_home and not '--capture' in OS.get_cmdline_user_args() and not '--smoke-test' in OS.get_cmdline_user_args() and not '--dotlink-check' in OS.get_cmdline_user_args() and not '--chapter-check' in OS.get_cmdline_user_args(): _open('wardrobe')
	if saved.get('widget_mode',false) or '--widget' in OS.get_cmdline_user_args(): set_widget_mode(true)
	_save()
	if not '--smoke-test' in OS.get_cmdline_user_args() and not '--capture' in OS.get_cmdline_user_args() and not '--chapter-check' in OS.get_cmdline_user_args():
		if not '--dotlink-check' in OS.get_cmdline_user_args(): _start_tray()
		if OS.get_environment('DOTWORLD_LEGACY_HANDOFF')=='1':_start_dotlink()
	if '--smoke-test' in OS.get_cmdline_user_args(): _smoke_test()
	if '--capture' in OS.get_cmdline_user_args(): _capture()
	if not '--chapter-check' in OS.get_cmdline_user_args():call_deferred('_restore_private_connection')
	if '--dot-roundtrip' in OS.get_cmdline_user_args():
		await get_tree().create_timer(1).timeout
		_open('talk')
		_send_dot_message('Say hello to your Dot World home in one short sentence. This is a real desktop connection test; no game source changes are needed.')

func _style(bg,border=Color('#e9d7bf'),radius=18):
	var s=StyleBoxFlat.new()
	s.bg_color=bg
	s.border_color=border
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left=18
	s.content_margin_right=18
	s.content_margin_top=13
	s.content_margin_bottom=13
	s.shadow_color=Color(0.08,0.05,0.12,0.25)
	s.shadow_size=8
	s.shadow_offset=Vector2(0,4)
	return s

func _label(text,size=18,color=Color('#574761')):
	var l=Label.new()
	l.text=text
	l.add_theme_font_size_override('font_size',size)
	l.add_theme_color_override('font_color',color)
	return l

func _button(text,callback,tint=Color('#eee3cf'),disabled=false):
	var b=Button.new()
	b.text=text
	b.custom_minimum_size=Vector2(0,46)
	b.add_theme_font_size_override('font_size',17)
	b.add_theme_color_override('font_color',Color('#554257'))
	b.add_theme_color_override('font_hover_color',Color('#443449'))
	b.add_theme_stylebox_override('normal',_style(tint,tint.darkened(0.18),13))
	b.add_theme_stylebox_override('hover',_style(tint.lightened(0.13),Color('#e5bd76'),13))
	b.add_theme_stylebox_override('pressed',_style(tint.darkened(0.08),Color('#c9b1d8'),13))
	b.add_theme_stylebox_override('disabled',_style(tint.darkened(0.08),Color('#a89aa9'),13))
	b.disabled=disabled
	b.pressed.connect(callback)
	return b

func _build_ui():
	var layer=CanvasLayer.new()
	add_child(layer)
	ui=Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var title=VBoxContainer.new()
	title.position=Vector2(48,35)
	title.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(title)
	title_label=_label('Dot’s little world',32,Color('#fff1d9'))
	title.add_child(title_label)
	subtitle=_label('A place to call your own.',17,Color('#d6c5df'))
	title.add_child(subtitle)
	var stats=VBoxContainer.new()
	stats.position=Vector2(1030,40)
	stats.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(stats)
	balance=_label('',23,Color('#f4d898'))
	stats.add_child(balance)
	needs_label=_label('',16,Color('#dfcfe7'))
	stats.add_child(needs_label)
	var minimize=_button('Save & quit' if OS.has_feature('android') else 'Hide to tray',_quit_application if OS.has_feature('android') else _hide_to_tray,Color('#ded3ee'))
	minimize.position=Vector2(1260,113)
	ui.add_child(minimize)
	if not mobile_mode:
		var widget_button=_button('Desktop widget',func(): set_widget_mode(true),Color('#d1dfd7'))
		widget_button.position=Vector2(1260,169)
		ui.add_child(widget_button)
	status_label=_label('',14,Color('#cfbfdd'))
	status_label.position=Vector2(48,113)
	ui.add_child(status_label)
	outside_button=_button('Go outside',_toggle_neighborhood,Color('#cddfb7'))
	outside_button.position=Vector2(48,169)
	ui.add_child(outside_button)
	roam_button=_button('Roam: on',func():
		neighborhood.autonomy_enabled=not neighborhood.autonomy_enabled
		if not neighborhood.autonomy_enabled and neighborhood.movement_source in ['Local routine','Local exploring','Dot activity']: neighborhood.cancel_route()
		_save()
		_refresh(),Color('#d1dfd7'))
	roam_button.position=Vector2(48,226)
	ui.add_child(roam_button)
	var trails=_button('Trails & requests',func(): _open('trails'),Color('#e4d29e'))
	trails.position=Vector2(48,283)
	ui.add_child(trails)
	var dock=PanelContainer.new()
	dock.position=Vector2(72,842)
	dock.size=Vector2(1296,90)
	dock.add_theme_stylebox_override('panel',_style(Color('#f8edd8'),Color('#c9ab9c'),24))
	ui.add_child(dock)
	var row=HBoxContainer.new()
	row.add_theme_constant_override('separation',9)
	dock.add_child(row)
	var tabs=[['Home','home'],['Worlds','worlds'],['Dress up','wardrobe'],['Kitchen','kitchen'],['Arcade','arcade'],['Badges','achievements'],['My Dot','talk'],['Connect','connect']]
	for entry in tabs:
		var key=entry[1]
		var b=_button(entry[0],func():
			if key=='home': _go_home()
			else: _open(key),Color('#d9d0e9') if key=='home' else Color('#f0dfc3'))
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(b)
	var actions=HBoxContainer.new()
	actions.position=Vector2(440,757)
	actions.add_theme_constant_override('separation',12)
	ui.add_child(actions)
	actions.add_child(_button('Feed a berry',func(): activity('care',{'kind':'feed'}),Color('#efd6b7')))
	actions.add_child(_button('Play together',func(): activity('care',{'kind':'play'}),Color('#e9c7d0')))
	actions.add_child(_button('Cozy rest',func(): activity('care',{'kind':'rest'}),Color('#d1d2ec')))
	toast_label=_label('',18,Color('#fff2cf'))
	toast_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	toast_label.position=Vector2(200,704)
	toast_label.size=Vector2(1040,45)
	ui.add_child(toast_label)
	panel=PanelContainer.new()
	panel.position=Vector2(270,160)
	panel.size=Vector2(900,535)
	panel.add_theme_stylebox_override('panel',_style(Color('#fff1d7'),Color('#ccac90'),25))
	panel.visible=false
	ui.add_child(panel)
	var scroll=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(855,485)
	panel.add_child(scroll)
	panel_body=VBoxContainer.new()
	panel_body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override('separation',13)
	scroll.add_child(panel_body)
	chat_overlay=DotChat.new()
	ui.add_child(chat_overlay)
	chat_overlay.message_submitted.connect(func(text):
		if _send_dot_message(text):
			chat_overlay.input.clear()
			chat_overlay.input.release_focus())
	chat_overlay.conversation_requested.connect(func(): _open_actual_dot())
	# Menus remain above chat; room chat is always available after closing them.
	if mobile_mode:
		touch_controls=preload('res://scripts/touch_controls.gd').new()
		ui.add_child(touch_controls)
		touch_controls.camera_changed.connect(_touch_camera)
		touch_controls.interact.connect(func():
			var event=InputEventKey.new()
			event.pressed=true
			event.physical_keycode=KEY_E
			if prism.active: prism._unhandled_input(event)
			elif neighborhood.active: neighborhood._unhandled_input(event))
		touch_controls.bounce.connect(func():
			if neighborhood.active and neighborhood.jump_height<=0:neighborhood.jump_speed=4)
		touch_controls.world_tapped.connect(func(point):
			if panel.visible:return
			var event=InputEventMouseButton.new()
			event.position=point
			event.button_index=MOUSE_BUTTON_LEFT
			event.pressed=true
			if prism.active:prism._unhandled_input(event)
			elif neighborhood.active:neighborhood._unhandled_input(event)
			else:room._unhandled_input(event))
		chat_overlay.collapsed=true
		chat_overlay.fold.text='+'
		chat_overlay.body.hide()
		chat_overlay.chat_panel.reset_size()
		for control in [minimize,outside_button,roam_button,trails,dock,actions,status_label,subtitle]:control.hide()
		title_label.add_theme_font_size_override('font_size',24)
		balance.add_theme_font_size_override('font_size',18)
		needs_label.add_theme_font_size_override('font_size',14)
		var mobile_bar=HBoxContainer.new()
		mobile_bar.add_theme_constant_override('separation',10)
		ui.add_child(mobile_bar)
		for entry in [['Chat','chat'],['Dress','wardrobe'],['Menu','menu']]:
			var key=entry[1]
			var button=_button(entry[0],func():
				if key=='chat':
					_open('home')
					chat_overlay.focus_chat()
				else:_open(key),Color(0.13,0.18,0.24,0.65))
			button.custom_minimum_size=Vector2(80,54)
			button.add_theme_color_override('font_color',Color('#eff6fc'))
			mobile_bar.add_child(button)
		mobile_widgets={'title':title,'stats':stats,'bar':mobile_bar}
		touch_controls.ui_hit_test=func(point):return mobile_bar.get_global_rect().has_point(point) or (chat_overlay.chat_panel.visible and chat_overlay.chat_panel.get_global_rect().has_point(point))
		get_viewport().size_changed.connect(_layout_mobile_ui)
		call_deferred('_layout_mobile_ui')
	ui.move_child(panel,-1)
	widget_shell=preload('res://scripts/widget_shell.gd').new()
	ui.add_child(widget_shell)
	widget_shell.hide()
	widget_shell.action_requested.connect(_widget_action)

func _layout_mobile_ui():
	if not mobile_mode or mobile_widgets.is_empty():return
	var layout=preload('res://scripts/mobile_layout.gd')
	var viewport_size=get_viewport().get_visible_rect().size
	var physical=Vector2(DisplayServer.window_get_size())
	var safe=Rect2(DisplayServer.get_display_safe_area()) if OS.has_feature('android') else Rect2()
	mobile_safe=layout.safe_rect(viewport_size,physical,safe)
	var area=mobile_safe
	mobile_widgets.title.position=area.position+Vector2(14,8)
	mobile_widgets.stats.position=area.position+Vector2(14,42)
	mobile_widgets.bar.position=Vector2(area.end.x-284,area.position.y+8)
	toast_label.position=Vector2(area.position.x+200,area.position.y+90)
	toast_label.size=Vector2(maxf(200,area.size.x-400),42)
	panel.get_child(0).custom_minimum_size=Vector2.ZERO
	panel.custom_minimum_size=Vector2.ZERO
	panel.size=Vector2(minf(1060,area.size.x-36),maxf(240,area.size.y-110))
	panel.position=area.position+(area.size-panel.size)*0.5+Vector2(0,25)
	chat_overlay.set_mobile(area)
	touch_controls.configure(mobile_preferences,area)

func _mobile_menu():
	_text('Explore, care for Dot and make this world yours.')
	for entry in [['Go home','go_home'],['Outside / inside','outside'],['Worlds & portals','worlds'],['Trails & requests','trails'],['Dress up','wardrobe'],['Kitchen','kitchen'],['Arcade','arcade'],['Badges','achievements'],['My Dot connection','connect'],['Touch controls & settings','settings']]:
		var key=entry[1]
		panel_body.add_child(_button(entry[0],func():
			if key=='go_home':_go_home()
			elif key=='outside':_toggle_neighborhood()
			else:_open(key)))
	var care=HBoxContainer.new()
	panel_body.add_child(care)
	for kind in ['feed','play','rest']:
		var action=kind
		care.add_child(_button(kind.capitalize(),func():activity('care',{'kind':action})))
	panel_body.add_child(_button('Roam: '+('on' if neighborhood.autonomy_enabled else 'off'),func():
		neighborhood.autonomy_enabled=not neighborhood.autonomy_enabled
		if not neighborhood.autonomy_enabled:neighborhood.cancel_route()
		_save()
		_fill_panel()))

func set_widget_mode(enabled):
	if OS.has_feature('android') or enabled==widget_mode: return
	var window=get_window()
	if enabled:
		# Close menus before changing the canvas; the active scene is preserved.
		_open('home')
		full_window_size=window.size
		full_window_position=window.position
		full_window_mode=window.mode
		full_window_minimum=window.min_size
		full_window_pinned=window.always_on_top
		widget_ui_visibility.clear()
		for child in ui.get_children():
			if child==chat_overlay or child==widget_shell: continue
			widget_ui_visibility[child]=child.visible
			child.hide()
		window.mode=Window.MODE_WINDOWED
		window.min_size=Vector2i(360,480)
		window.content_scale_size=Vector2i(480,640)
		window.size=Vector2i(480,640)
		window.always_on_top=widget_pinned
	else:
		window.always_on_top=full_window_pinned
		window.min_size=full_window_minimum
		window.content_scale_size=Vector2i(1440,960)
		window.size=full_window_size
		window.position=full_window_position
		window.mode=full_window_mode
		for child in widget_ui_visibility:
			if is_instance_valid(child): child.visible=widget_ui_visibility[child]
	widget_mode=enabled
	room.compact_view=enabled
	room._update_camera()
	neighborhood.compact_view=enabled
	prism.compact_view=enabled
	chat_overlay.set_compact(enabled)
	widget_shell.visible=enabled
	if enabled: widget_shell.refresh(self)
	else: _refresh()
	_save()

func _widget_action(action):
	match action:
		'expand': set_widget_mode(false)
		'hide': _hide_to_tray()
		'pin':
			widget_pinned=not widget_pinned
			get_window().always_on_top=widget_pinned
			_save()
		'outside': _toggle_neighborhood()
		'feed', 'rest', 'play': activity('care',{'kind':action})
		_: _open(action)

func _touch_camera(turn, tilt, zoom):
	if panel.visible: return
	if prism.active:
		prism.yaw+=turn
		prism.pitch=clampf(prism.pitch+tilt,0.25,1.2)
		prism.distance=clampf(prism.distance+zoom,7,27)
	elif neighborhood.active:
		neighborhood.camera_yaw+=turn
		neighborhood.camera_pitch=clampf(neighborhood.camera_pitch+tilt,0.16,1.15)
		neighborhood.camera_distance=clampf(neighborhood.camera_distance+zoom,4,24)
	else:
		room.angle+=turn
		room.pitch=clampf(room.pitch+tilt,0.25,1.2)
		room.distance=clampf(room.distance+zoom,6,17)
		room._update_camera()

func _update_chat():
	if is_instance_valid(chat_overlay):
		chat_overlay.update_conversation(chat_messages,chat_delivery,not chat_request.is_empty())
		if not _chat_available():
			chat_overlay.send.disabled=true
			chat_overlay.send.text='Connect'
		chat_overlay.input.editable=_chat_available()

func _chat_available():
	if chat_transport=='tunnel':return is_instance_valid(dot_tunnel) and dot_tunnel.available()
	if chat_transport=='android':return is_instance_valid(dot_android) and dot_android.available()
	return dot_mail.account_ready if chat_transport=='mail' else _desktop_bridge_available()

func _refresh():
	title_label.text=state.name+' · Dot World'
	balance.text='Level '+str(Local.level(state))+'     '+str(int(state.coins))+' petals'
	needs_label.text='Food '+str(int(state.food))+'   Joy '+str(int(state.joy))+'   Energy '+str(int(state.energy))
	status_label.text='Saved on this device'
	room.set_appearance(state)
	for label in [title_label,subtitle,status_label,balance,needs_label]:
		label.add_theme_color_override('font_outline_color',Color('#282b30'))
		label.add_theme_constant_override('outline_size',5)
	prism.active=state.world=='puzzle'
	prism.visible=prism.active
	prism.interactive=tab=='home'
	prism.refresh(state)
	neighborhood.active=(at_neighborhood or state.world in ['meadow','moon']) and not prism.active
	neighborhood.interactive=tab=='home'
	room.interactive=tab=='home'
	neighborhood.visible=neighborhood.active
	var outdoors_now=neighborhood.active or (state.world in ['meadow','moon'] and tab=='home')
	room.environment.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	room.environment.tonemap_exposure=0.95 if outdoors_now else 0.9
	room.environment.ambient_light_energy=0.6 if outdoors_now else (0.2 if room.night else 0.4)
	room.environment.background_color=Color('#29243c')
	room.environment.background_mode=Environment.BG_SKY if outdoors_now else Environment.BG_COLOR
	room.environment.fog_enabled=outdoors_now
	room.environment.fog_density=0.0025
	room.environment.fog_light_color=Color('#b8c9c6')
	if room.environment.sky==null:
		var sky=Sky.new()
		var atmosphere=ProceduralSkyMaterial.new()
		atmosphere.sky_top_color=Color('#648ea8')
		atmosphere.sky_horizon_color=Color('#d2dfd5')
		atmosphere.ground_horizon_color=Color('#b8c7ba')
		atmosphere.sky_energy_multiplier=0.8
		sky.sky_material=atmosphere
		room.environment.sky=sky
	title_label.add_theme_color_override('font_color',Color('#fff1d9'))
	subtitle.add_theme_color_override('font_color',Color('#d6c5df'))
	status_label.add_theme_color_override('font_color',Color('#cfbfdd'))
	balance.add_theme_color_override('font_color',Color('#f4d898'))
	needs_label.add_theme_color_override('font_color',Color('#dfcfe7'))
	roam_button.visible=neighborhood.active and not mobile_mode
	roam_button.text='Roam: '+('on' if neighborhood.autonomy_enabled else 'off')
	outside_button.text='Enter my home' if neighborhood.active else 'Go outside'
	if neighborhood.active:
		room.visible=false
		room.set_process_unhandled_input(false)
		outdoor.visible=false
		neighborhood.camera.make_current()
		neighborhood.update_gates(state)
		subtitle.text='Homegrove · WASD walk · Shift run · E use · Right/middle-drag rotate · Wheel zoom'

	elif prism.active:
		room.visible=false
		room.interactive=false
		room.set_process_unhandled_input(false)
		outdoor.visible=false
		prism.camera.make_current()
		room.environment.background_mode=Environment.BG_COLOR
		room.environment.background_color=Color('#14172f')
		room.environment.ambient_light_color=Color('#939bcc')
		room.environment.ambient_light_energy=0.65
		room.environment.tonemap_exposure=0.9
		room.environment.fog_enabled=false
		outside_button.text='Return to Homegrove'
		subtitle.text='Prism Isles · Light every prism · WASD walk · E use · Right/middle-drag orbit'
	else:
		room.environment.ambient_light_color=Color.WHITE
		room.set_process_unhandled_input(true)
		room.visible=true
		outdoor.visible=false
		room.camera.make_current()
		subtitle.text='Click Dot, the bed, food bowl, desk or wardrobe · Right/middle-drag rotate · Wheel zoom'
	if panel.visible: _fill_panel()
	if widget_mode:
		outside_button.hide()
		roam_button.hide()

func _go_home():
	if prism.active:_save_prism_position()
	prism.cancel_route()
	neighborhood.cancel_route()
	if state.world!='home': await activity('travel',{'world':'home'})
	at_neighborhood=false
	_open('home')
	_save()

func _toggle_neighborhood():
	if prism.active:
		await _leave_prism()
		return
	if neighborhood.active:
		_go_home()
		return
	if state.world!='home': await activity('travel',{'world':'home'})
	if state.world!='home': return
	at_neighborhood=true
	_open('home')
	_save()

func _travel_from_neighborhood(destination):
	if _is_chapter_target(destination):
		await _chapter_interact(destination)
		return
	if destination.begins_with('gather:'):
		await _gather_trail(destination)
		return
	if destination in ['library','workshop']:
		_open('journal')
		return
	if destination=='wardrobe':
		_open('wardrobe')
		return
	if destination=='bench':
		if state.energy<100: await activity('care',{'kind':'rest'})
		else: notify('A quiet moment beside the fountain.')
		return
	if destination=='home':
		_go_home()
		return
	await activity('travel',{'world':destination})
	if state.world!=destination: return
	if destination=='puzzle':
		prism.refresh(state)
		prism.restore_position()
		_open('home')
		return
	at_neighborhood=true
	if destination in ['rpg','memory']: _open('arcade')
	elif destination=='garden': _open('garden')
	elif destination=='kitchen': _open('kitchen')
	else:
		if destination in ['meadow','moon']:
			neighborhood.restore_position({'x':32 if destination=='meadow' else 42,'z':12 if destination=='meadow' else -38})
		_open('home')
	_save()

func _gather_trail(destination,command_id=''):
	var point=destination.split(':')
	if not state.world in ['meadow','moon']:
		var traveled=await activity('travel',{'world':'meadow'})
		if traveled.has('error'):return traveled
		await get_tree().create_timer(0.85).timeout
	state.x=int(point[1])
	state.y=int(point[2])
	return await activity('gather',{},command_id)

func _meet_neighbor(id):
	await activity('meet_neighbor',{'neighbor':id})
	neighbor_id=id
	_open('neighbor')

func _neighbor_panel():
	var names={'pippa':'Pippa','mallow':'Mallow','nori':'Nori'}
	var greetings={'pippa':'Welcome! Plant a berry in Homegrove Garden, tend it three times, and harvest four. Your first care badge opens the garden.','mallow':'I love berry bowls! Bring meadow ingredients to the kitchen and make something lovely for Dot.','nori':'Those arches lead to different kinds of adventures. Care for Dot, collect badges, and level up to open more paths.'}
	_text(names.get(neighbor_id,'Neighbor')+' · Neighborhood NPC')
	_text(greetings.get(neighbor_id,''))
	_quest_card(neighbor_id)
	if neighbor_id=='pippa':
		_text('Garden goal: '+str(state.counts.get('harvest',0))+'/3 harvests for the gardener badge.')
		panel_body.add_child(_button('Visit the garden',func(): _travel_from_neighborhood('garden'),Color('#d2e3bd')))
	elif neighbor_id=='mallow':
		_text('Kitchen goal: '+str(state.counts.cook)+'/3 dishes for the chef badge.')
		panel_body.add_child(_button('Cook with Dot',func(): _open('kitchen'),Color('#ead1ba')))
	else:
		_text('Neighbor goal: '+str(state.get('neighbors',[]).size())+'/3 neighbors met.')
		panel_body.add_child(_button('See the world map',func(): _open('worlds'),Color('#d1d4e8')))
	panel_body.add_child(_button('Back to the neighborhood',func(): _open('home'),Color('#d5e3bc')))

func _open(key):
	if widget_mode and key!='home': set_widget_mode(false)
	if key!='home':
		neighborhood.cancel_route()
		if is_instance_valid(prism):prism.cancel_route()
	tab=key
	panel.visible=key!='home'
	if mobile_mode and is_instance_valid(touch_controls):touch_controls.set_blocked(panel.visible or not chat_overlay.collapsed)
	_refresh()

func _fill_panel():
	for child in panel_body.get_children():
		panel_body.remove_child(child)
		child.queue_free()
	panel.position=Vector2(175,100) if tab=='wardrobe' else Vector2(270,160)
	panel.get_child(0).custom_minimum_size=Vector2(1045,660) if tab=='wardrobe' else Vector2(855,485)
	panel.size=Vector2(1090,710) if tab=='wardrobe' else Vector2(900,535)
	var titles={'menu':'Your Dot World','trails':'Homegrove trail atlas','worlds':'Where shall we go?','wardrobe':'A little more like you','kitchen':'Made with love','arcade':'Time for a little fun','garden':'Homegrove Garden','neighbor':'A friendly face','achievements':'Look how you’ve grown','journal':'Your story, together','connect':'Bring your Dot home','settings':'Your little world, your way','talk':'You & your actual Dot'}
	var row=HBoxContainer.new()
	panel_body.add_child(row)
	var label=_label(titles.get(tab,''),28)
	label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(_button('Close',func(): _open('home'),Color('#ebd6d3')))
	match tab:
		'menu': _mobile_menu()
		'trails': _trails()
		'worlds': _worlds()
		'wardrobe': _wardrobe()
		'kitchen': _kitchen()
		'arcade': _arcade()
		'garden': _garden()
		'neighbor': _neighbor_panel()
		'achievements': _achievements()
		'journal': _journal()
		'connect': _connect_panel()
		'settings': _settings_panel()
		'talk': _talk_panel()
	if mobile_mode:_layout_mobile_ui()

func _text(text):
	var l=_label(text,17)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel_body.add_child(l)

func _row_button(title,description,callback,locked=false):
	var row=HBoxContainer.new()
	panel_body.add_child(row)
	var words=VBoxContainer.new()
	words.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(_label(title,21))
	var desc=_label(description,15,Color('#8b768b'))
	desc.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	words.add_child(desc)
	row.add_child(_button('Locked' if locked else 'Choose',callback,Color('#dedbb7'),locked))

func _worlds():
	panel_body.add_child(_button('Homegrove trail atlas & neighbor requests',func(): _open('trails'),Color('#d7deb5')))
	_text('A whole world to grow into. Different places, different ways to play.')
	for w in catalog.worlds:
		var world_id=w.id
		var locked=Local.level(state)<w.level
		var requirement=w.genre+' · Level '+str(int(w.level))
		if w.has('achievement'):
			locked=locked or not state.achievements.has(w.achievement)
			for badge in catalog.achievements:
				if badge.id==w.achievement: requirement+=' · Badge: '+badge.name
		_row_button(w.name,requirement,func():
			await activity('travel',{'world':world_id})
			if state.world!=world_id:return
			if world_id=='puzzle':
				prism.refresh(state)
				prism.restore_position()
				_open('home')
				return
			at_neighborhood=true
			if state.world in ['meadow','moon']: _open('home')
			elif state.world in ['puzzle','rpg','memory']: _open('arcade')
			elif state.world=='garden': _open('garden')
			elif state.world=='kitchen': _open('kitchen'),locked)
	panel_body.add_child(_button('Explore my neighborhood',_toggle_neighborhood,Color('#cddfb7')))
	panel_body.add_child(_button('Return to my room',_go_home,Color('#e8ccd4')))

func _wardrobe():
	_text('Make Dot yours right away. Starter appearance choices are free; special outfits and home treasures use earned petals.')
	var creator=preload('res://scripts/customizer.gd').new()
	panel_body.add_child(creator)
	creator.populate(state)
	creator.chosen.connect(func(action,args): activity(action,args))
	var themes=HBoxContainer.new()
	panel_body.add_child(themes)
	for theme in ['lavender','rose','sage','sky']:
		var choice=theme
		themes.add_child(_button(theme.capitalize()+' room',func(): activity('profile',{'room_theme':choice}),Color('#e1d5e9')))
	for item in catalog.items:
		if item.cost<=0 and not item.get('quest_only',false): continue
		var owned=state.owned.has(item.id)
		var item_id=item.id
		var kind='buy' if not owned else ('decorate' if item.slot=='furniture' else 'equip')
		var text=('Place / put away' if item.slot=='furniture' else 'Wear') if owned else str(int(item.cost))+' petals · Level '+str(int(item.level))
		if item.get('quest_only',false) and not owned:text='Earn on the Homegrove trails'
		_row_button(item.name,text,func(): activity(kind,{'item':item_id}),not owned and (item.get('quest_only',false) or Local.level(state)<item.level or state.coins<item.cost))

func _kitchen():
	_text('In your basket: '+str(state.inventory.berries)+' berries · '+str(state.inventory.grain)+' grain · '+str(state.inventory.mushrooms)+' mushrooms')
	for recipe in catalog.recipes:
		var id=recipe.id
		var parts=[]
		var locked=Local.level(state)<recipe.level
		for key in recipe.ingredients:
			parts.append(str(recipe.ingredients[key])+' '+key)
			if state.inventory[key]<recipe.ingredients[key]: locked=true
		_row_button(recipe.name,', '.join(parts)+' · '+str(recipe.xp)+' XP',func(): activity('cook',{'recipe':id}),locked)

func _arcade():
	if state.world=='memory':
		_memory_game()
	elif state.world=='puzzle':
		_text('Prism Isles · Every bright idea adds to your collection.')
		if state.challenge==null:
			panel_body.add_child(_button('A new spark puzzle',func(): activity('challenge',{}),Color('#d7d0ee')))
		else:
			_text(str(state.challenge.a)+' + '+str(state.challenge.b)+' = ?')
			var answer=SpinBox.new()
			answer.min_value=0
			answer.max_value=100
			answer.custom_minimum_size.y=50
			panel_body.add_child(answer)
			panel_body.add_child(_button('Send a spark',func(): activity('solve',{'answer':int(answer.value)}),Color('#d7d0ee')))
	elif state.world=='rpg':
		if state.combat==null:
			_text('Bramblewild · Meet a woodland spirit in a turn-based adventure.')
			panel_body.add_child(_button('Begin an adventure · 10 energy',func(): activity('battle',{}),Color('#c8ddbb')))
		else:
			_text(state.combat.name+'   '+str(state.combat.hp)+' HP\nYour Dot   '+str(state.combat.yourHp)+' HP')
			for move in ['spark','guard','flee']:
				var m=move
				panel_body.add_child(_button(move.capitalize(),func(): activity('attack',{'move':m}),Color('#c8ddbb')))
	else:
		_text('Little games, little prizes. Each round uses 3 energy.')
		panel_body.add_child(_button('Pond surprises · Cast a line',func(): activity('arcade',{'game':'fish'}),Color('#c4dce0')))
		_text('Hide & pearl · Which shell holds the pearl?')
		var shells=HBoxContainer.new()
		panel_body.add_child(shells)
		for choice in [1,2,3]:
			var c=choice
			shells.add_child(_button('Shell '+str(choice),func(): activity('arcade',{'game':'guess','choice':c}),Color('#e3c7d7')))
		panel_body.add_child(_button('Visit the game worlds',func(): _open('worlds'),Color('#e1dab7')))

func _memory_game():
	_text('Petal Post Office · Match six pairs of keepsakes. Turn two cards, remember, and try again.')
	var board=state.get('memory')
	if board==null:
		panel_body.add_child(_button('New keepsake board · 4 energy',func(): activity('memory_start',{}),Color('#ddc9df')))
		return
	_text(str(board.matched.size()/2)+' of 6 pairs · '+str(board.turns)+' turns · Complete the board for 20 XP and 12 petals.')
	var grid=GridContainer.new()
	grid.columns=4
	grid.add_theme_constant_override('h_separation',12)
	grid.add_theme_constant_override('v_separation',12)
	panel_body.add_child(grid)
	var names=['Berry','Moon','Flower','Leaf','Star','Shell']
	for i in range(12):
		var index=i
		var matched=board.matched.has(i)
		var revealed=matched or board.flipped.has(i)
		var card=_button(names[int(board.deck[i])] if revealed else '?',func(): activity('memory_flip',{'index':index}),Color('#c7dfc8') if matched else Color('#e5d5ed'),matched or (board.flipped.size()<2 and board.flipped.has(i)))
		card.custom_minimum_size=Vector2(170,63)
		grid.add_child(card)

func _garden():
	_text('Plant a berry, tend it three times, then harvest four berries. Each tending uses 2 energy. Plants wait safely while you are away.')
	var pots=state.get('garden',[])
	for i in range(pots.size()):
		var index=i
		var growth=int(pots[i].growth)
		_row_button('Pot '+str(i+1)+' · '+['New seed','Little sprout','Leafy plant','Ripe berries'][growth],str(growth)+' of 3 tending steps · '+('Harvest four berries' if growth==3 else 'Water & tend · 2 energy'),func(): activity('harvest' if growth==3 else 'tend',{'index':index}))
	panel_body.add_child(_button('Plant a berry · '+str(pots.size())+'/4 pots',func(): activity('plant',{}),Color('#cddfb9'),pots.size()>=4 or state.inventory.berries<1))

func _achievements():
	_text(str(state.achievements.size())+' badges earned. Every little achievement earns 10 petals.')
	for achievement in catalog.achievements:
		_text(('★  ' if state.achievements.has(achievement.id) else '☆  ')+achievement.name+'\n     '+achievement.description)

func _journal():
	_text('Memories you and your Dot bring back from life outside the hub.')
	_text('Record a real thing you accomplished with Dot. This is an explicit report, not automatic ChatGPT usage tracking. The first report each UTC day earns 15 XP and 6 petals.')
	var summary=LineEdit.new()
	summary.placeholder_text='Something we really accomplished together…'
	summary.max_length=240
	panel_body.add_child(summary)
	panel_body.add_child(_button('Keep this shared milestone',func(): activity('moment',{'summary':summary.text}),Color('#d6c8e7')))
	if state.moments.is_empty(): _text('Your first shared milestone will appear here.')
	for moment in state.moments: _text('✦ '+moment.summary+'\n    Reported milestone')
	for task_id in state.get('work_reports',{}):
		var report=state.work_reports[task_id]
		_text('✦ '+report.summary+'\n    Dot-reported '+report.category+' work')
	_text('These memories stay on this device. Your actual Dot can read them through its connected computer when you send a message.')

func _connect_panel():
	panel_body.add_child(_button('Settings & quit',func(): _open('settings'),Color('#d5cbea')))
	_text('Dot World is a standalone game and widget. Your world and saves live on your device, with no Dot World hosting account required.')
	_tunnel_panel()
	if OS.get_environment('DOTWORLD_LEGACY_HANDOFF')!='1':return
	if OS.has_feature('android'):
		_android_panel()
		return
	if OS.get_environment('DOTWORLD_EXPERIMENTAL_MAIL')=='1':_mail_panel()
	if not chat_request.is_empty():panel_body.add_child(_button('Stop waiting for current reply',_stop_chat_wait))
	if not _desktop_bridge_available():
		_text('This platform’s actual-Dot round trip is still unverified. Android’s home-screen widget and multiplayer are unfinished.')
		return
	_text('Dot World runs on your device, with no Dot World server or shared account. Your own Dot uses your own signed-in ChatGPT app and connected-computer permission.')
	_text('Your actual Dot can talk with you here through its signed-in ChatGPT desktop conversation and connected computer.')
	_text('Your room, progress and conversation are saved on this PC. No player connects through the developer’s Dot or VPS.')
	panel_body.add_child(_button('Open my actual Dot',func(): _open_actual_dot(),Color('#d5cbea')))
	_text('The game renders natively. No ChatGPT password or API key is stored in the game. The desktop conversation bridge needs ChatGPT open at its verified window size.')
	panel_body.add_child(_button('Your actual Dot conversation',func(): _open('talk'),Color('#e4cbdc')))
	panel_body.add_child(_button('Our shared milestones',func(): _open('journal'),Color('#ddd1e7')))
	if chat_transport!='desktop':panel_body.add_child(_button('Use Linux desktop handoff',func():
		if not chat_request.is_empty():
			notify('Stop waiting for the current message before changing channels.')
			return
		dot_mail.disconnect_account()
		chat_transport='desktop'
		chat_delivery='Actual Dot conversation uses the signed-in ChatGPT desktop app.'
		_save()
		_update_chat()
		_fill_panel()))

func _tunnel_panel():
	_text('Your own Dot · private device connection')
	_text('Pair this device with your existing Dot once. Messages, replies and world actions then stay in Dot World. Your device connects directly to OpenAI, using your own account connection.')
	_text('One-time setup: create a private device tunnel linked to your ChatGPT workspace, with a restricted runtime key (Tunnels: Read + Use). Connect it below. In ChatGPT, add your private MCP plugin using Tunnel and this ID, then send the pairing request to your existing Dot. Use a separate tunnel for each device. Keep the game open during pairing.')
	var credentials=preload('res://scripts/dot_credentials.gd')
	tunnel_status_label=_label(dot_tunnel.status,17)
	tunnel_status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel_body.add_child(tunnel_status_label)
	var identity=LineEdit.new()
	identity.placeholder_text='Your private OpenAI tunnel ID'
	identity.text=dot_tunnel.tunnel_id
	identity.max_length=64
	panel_body.add_child(identity)
	var key=LineEdit.new()
	key.placeholder_text='Your restricted tunnel runtime key'
	key.secret=true
	key.max_length=512
	panel_body.add_child(key)
	var remember=CheckBox.new()
	remember.text='Remember on this device' if credentials.android_store() else 'Save encrypted with a passphrase'
	remember.button_pressed=credentials.android_store()
	panel_body.add_child(remember)
	var passphrase=LineEdit.new()
	passphrase.secret=true
	passphrase.max_length=256
	passphrase.placeholder_text='Save / unlock passphrase · at least 16 characters'
	passphrase.visible=not credentials.android_store()
	panel_body.add_child(passphrase)
	if not credentials.android_store() and credentials.exists(data_dir):
		panel_body.add_child(_button('Unlock saved connection',func():
			var saved=credentials.load_saved(data_dir,passphrase.text)
			if saved.is_empty():notify('Could not unlock this connection. Check your passphrase.')
			elif _connect_private_dot(saved.tunnel_id,saved.key):
				passphrase.text=''
				_fill_panel()))
	panel_body.add_child(_button('Connect private game',func():
		if not chat_request.is_empty():
			notify('Stop waiting for the pending reply before reconnecting.')
			return
		if not credentials.valid({'tunnel_id':identity.text.strip_edges(),'key':key.text.strip_edges()}):
			notify('Enter a valid private tunnel ID and its restricted runtime key.')
			return
		if not remember.button_pressed and not credentials.forget(data_dir):
			notify('Could not remove the previous saved connection. Check device storage.')
			return
		if remember.button_pressed and not credentials.save(data_dir,identity.text.strip_edges(),key.text.strip_edges(),passphrase.text):
			notify('Could not save this connection. Desktop passphrases need at least 16 characters; check device storage.')
			return
		if _connect_private_dot(identity.text.strip_edges(),key.text.strip_edges()):
			key.text=''
			passphrase.text=''
			_fill_panel()
		else:notify('Enter a valid private tunnel ID and its runtime key.')))
	panel_body.add_child(_button('Open private connection setup',func():OS.shell_open('https://platform.openai.com/settings/organization/tunnels')))
	panel_body.add_child(_button('Connection setup guide',func():OS.shell_open('https://github.com/HelloSpaghettiBot/DotWorld/blob/codex/dot-world-activity/docs/LOCAL_DOT_CONNECTION.md')))
	panel_body.add_child(_button('Copy one-time Dot pairing request',func():
		DisplayServer.clipboard_set('Connect to my Dot World private device plugin. Subscribe to its message.created event with empty arguments. When I send a game message, answer as yourself using reply_to_player with its request_id. Use the world tools when appropriate and check their receipts before claiming completed actions. Use report_activity for real task work with a stable task_id and increasing sequence, then report its true completed/waiting/failed/cancelled status. Keep replying inside Dot World. This authorizes this game connection, not sharing my account or unrelated private conversations.')
		notify('Pairing request copied. Send it once to your existing Dot after adding the private tunnel plugin.')))
	if dot_tunnel.running:panel_body.add_child(_button('Disconnect private game',func():dot_tunnel.disconnect_tunnel()))
	if credentials.exists(data_dir):panel_body.add_child(_button('Forget saved connection',func():
		if not chat_request.is_empty():
			notify('Stop waiting for the pending reply before forgetting this connection.')
			return
		if credentials.forget(data_dir):
			dot_tunnel.disconnect_tunnel()
			if FileAccess.file_exists(data_dir.path_join('dot-events.json')):DirAccess.remove_absolute(data_dir.path_join('dot-events.json'))
			_fill_panel()
		else:notify('The saved connection could not be removed.')))
	if is_instance_valid(dot_tunnel.events) and dot_tunnel.events.outbox.has(chat_request) and dot_tunnel.events.outbox[chat_request].get('state')=='failed':panel_body.add_child(_button('Retry pending message',func():
		if dot_tunnel.events.retry(chat_request):notify('Retrying the same saved message.')
		else:notify('Reconnect your Dot subscription before retrying.')))
	if not chat_request.is_empty():panel_body.add_child(_button('Stop waiting for current reply',_stop_chat_wait))

func _connect_private_dot(identity,key):
	if not chat_request.is_empty() and (chat_transport!='tunnel' or chat_binding!=identity):
		notify('Stop waiting for the previous connection before changing devices.')
		return false
	chat_transport='tunnel'
	if not dot_tunnel.connect_tunnel(identity,key):return false
	_save()
	_update_chat()
	return true

func _restore_private_connection():
	var credentials=preload('res://scripts/dot_credentials.gd')
	if not credentials.android_store():return
	var saved=credentials.load_saved(data_dir)
	if not saved.is_empty():_connect_private_dot(saved.tunnel_id,saved.key)

func _tunnel_status(detail):
	if is_instance_valid(tunnel_status_label):tunnel_status_label.text=detail
	if chat_transport=='tunnel':
		chat_delivery=detail
		_update_chat()

func _send_tunnel_message(text):
	text=text.strip_edges()
	if text.is_empty() or text.length()>6000:return false
	if not dot_tunnel.available() or not chat_request.is_empty():return false
	var id=Crypto.new().generate_random_bytes(16).hex_encode()
	chat_request=id
	chat_binding=dot_tunnel.tunnel_id
	chat_messages.append({'role':'user','channel':'tunnel','text':text,'id':id,'at':Time.get_unix_time_from_system()})
	if not _save():
		chat_request=''
		chat_binding=''
		chat_messages.pop_back()
		return false
	if not dot_tunnel.events.enqueue(id,text,preload('res://scripts/dotlink_runtime.gd').snapshot(self)):
		chat_request=''
		chat_binding=''
		chat_messages.pop_back()
		_save()
		notify('The message could not be saved for delivery. Check storage and your Dot subscription.')
		return false
	chat_delivery='Sending to your subscribed Dot in the background…'
	_update_chat()
	return true

func _accept_tunnel_reply(arguments):
	if chat_transport!='tunnel':return {'error':'This private connection is not selected.'}
	if arguments.request_id!=chat_request:
		for message in chat_messages:
			if message.get('role')=='assistant' and message.get('channel')=='tunnel' and message.get('connection')==dot_tunnel.tunnel_id and message.get('id')==arguments.request_id:
				return {'status':'already_received'} if message.text==arguments.text else {'error':'This request already has a different reply.'}
		return {'error':'The message was cancelled or does not belong to this connection.'}
	if chat_binding!=dot_tunnel.tunnel_id:return {'error':'This private connection has no matching pending message.'}
	var id=chat_request
	if not _accept_channel_reply({'source':'actual_chatgpt_dot','request_id':id,'text':arguments.text,'commands':[]},'tunnel'):return {'error':'The game could not persist your reply. Retry with the same request_id and text.'}
	dot_tunnel.events.cancel(id)
	return {'status':'received','request_id':id}

func _android_panel():
	_text('Your own Dot · ChatGPT Android app')
	_text('Messages open your Dot in the signed-in ChatGPT app. Review the prepared message and tap Send there. A matching reply returns to the game chat when you come back. No Dot World server, desktop computer or account key is used.')
	var available=is_instance_valid(dot_android) and dot_android.bridge!=null
	var status=dot_android.current if available else {}
	android_status_label=_label(chat_delivery,17)
	android_status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	panel_body.add_child(android_status_label)
	if not available:
		_text('This Android build is missing the native ChatGPT bridge. Install the development build with the bridge included.')
		return
	if not status.get('installed',false):
		_text('Install the official ChatGPT app on this device, sign in to your own account and set up your Dot there.')
		panel_body.add_child(_button('Get official ChatGPT app',func(): OS.shell_open('https://play.google.com/store/apps/details?id=com.openai.chatgpt')))
	else:
		panel_body.add_child(_button('Open my Dot in ChatGPT',func(): dot_android.open_dot()))
		panel_body.add_child(_button('Enable ChatGPT bridge',func(): dot_android.setup(),Color('#c9ddc4')))
		_text('Android will ask you to enable Accessibility access. The bridge uses it only for a pending game message in ChatGPT. It excludes password fields, leaves existing drafts untouched and never taps Send for you. This experimental layout still needs real-account verification.')
		if chat_transport!='android' and chat_request.is_empty():panel_body.add_child(_button('Use ChatGPT app connection',func():
			chat_transport='android'
			_save()
			_update_chat()
			_fill_panel()))
	if not chat_request.is_empty():
		panel_body.add_child(_button('Copy pending game message',func():
			if dot_android.copy_pending(chat_request):notify('Game message copied. Open your Dot in ChatGPT, paste, review and send.')
			else:notify('No active message to copy. Stop waiting before starting again.')))
		panel_body.add_child(_button('Stop waiting here',_stop_chat_wait))
	if not str(status.get('id','')).is_empty() and chat_request.is_empty():panel_body.add_child(_button('Clear abandoned local handoff',func(): dot_android.clear(str(status.id))))
	if status.get('consent',false):panel_body.add_child(_button('Disconnect app bridge',func():
		_stop_chat_wait()
		dot_android.disconnect_bridge()
		_fill_panel()))

func _android_status(detail):
	if chat_transport!='android':return
	if not str(dot_android.current.get('id','')).is_empty() and dot_android.current.get('id')!=chat_request:return
	if not detail.is_empty():chat_delivery=detail
	if is_instance_valid(android_status_label):android_status_label.text=chat_delivery
	_update_chat()

func _accept_android_reply(reply):
	if chat_transport!='android' or not preload('res://scripts/dot_app_protocol.gd').accept_reply(reply,chat_request):return
	var id=chat_request
	if _accept_channel_reply(reply,'android'):
		dot_android.clear(id)

func _mail_panel():
	_text('Experimental mail connection · Windows, Android, macOS and Linux')
	_text('Use your actual Dot’s existing @dotmail.com address and the Gmail address you use for ChatGPT. Your Dot must have Email enabled in its ChatGPT profile. Replies arrive here by email; this is asynchronous, not live voice or activity streaming.')
	_text('The app connects directly to Gmail over verified TLS. It searches for replies to this game request; it never deletes mail or marks it read. Your mail app password stays in memory for this session and is not saved. Do not enter your ChatGPT or ordinary Google password.')
	mail_status_label=_label(dot_mail.status+'\n'+('A matching Dot reply was previously received on this device.' if mail_verified else 'Actual-Dot connection is not verified yet.'),17)
	mail_status_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	mail_status_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel_body.add_child(mail_status_label)
	var owner=LineEdit.new()
	owner.placeholder_text='Your Gmail address used for ChatGPT'
	owner.text=mail_profile.get('owner','')
	owner.max_length=254
	panel_body.add_child(owner)
	var address=LineEdit.new()
	address.placeholder_text='Your own Dot’s email address'
	address.text=mail_profile.get('dot','')
	address.max_length=254
	panel_body.add_child(address)
	var password=LineEdit.new()
	password.placeholder_text='Gmail app password · session only'
	password.secret=true
	password.max_length=256
	panel_body.add_child(password)
	panel_body.add_child(_button('Connect my mail account',func():
		var candidate={'owner':owner.text.strip_edges().to_lower(),'dot':address.text.strip_edges().to_lower()}
		if not chat_request.is_empty() and (chat_transport!='mail' or preload('res://scripts/dot_mail_protocol.gd').binding(candidate)!=chat_binding):
			notify('Stop waiting for the previous message before changing the connected account or Dot.')
			return
		if dot_mail.connect_account(owner.text,address.text,password.text):
			if candidate!=mail_profile:mail_verified=false
			chat_transport='mail'
			mail_profile=candidate
			password.clear()
			_save()
			_update_chat(),Color('#c9ddc4'),dot_mail.is_busy()))
	panel_body.add_child(_button('Gmail app password setup',func(): OS.shell_open('https://support.google.com/accounts/answer/185833')))
	if dot_mail.account_ready:panel_body.add_child(_button('Disconnect mail on this device',func(): dot_mail.disconnect_account()))
	if not chat_request.is_empty():panel_body.add_child(_button('Stop waiting for current reply',_stop_chat_wait))

func _stop_chat_wait():
	var stopped=chat_request
	var binding=chat_binding
	chat_request=''
	chat_binding=''
	if not _save():
		chat_request=stopped
		chat_binding=binding
		notify('Could not save cancellation. Check storage before stopping this message.')
		return
	if chat_transport=='tunnel' and is_instance_valid(dot_tunnel.events):dot_tunnel.events.cancel(stopped)
	dot_mail.stop_waiting()
	if is_instance_valid(dot_android):dot_android.clear(stopped)
	chat_delivery='Stopped waiting here. Your Dot may still finish its task.'
	_save()
	_update_chat()
	if panel.visible:_fill_panel()

func _mail_status(text):
	if is_instance_valid(mail_status_label):mail_status_label.text=text
	if chat_transport!='mail':return
	chat_delivery=text
	if dot_mail.account_ready and not chat_request.is_empty() and dot_mail.pending.is_empty():
		if preload('res://scripts/dot_mail_protocol.gd').binding(mail_profile)==chat_binding:dot_mail.resume_request(chat_request)
	_update_chat()
	# Keep typed setup fields in place while the network check completes.

func _accept_mail_reply(reply):
	var protocol=preload('res://scripts/dot_mail_protocol.gd')
	if chat_transport!='mail' or not DotProtocol.accept_reply(reply,chat_request) or protocol.binding(dot_mail.profile)!=chat_binding:return
	_accept_channel_reply(reply,'mail')

func _accept_channel_reply(reply,channel):
	var protocol=preload('res://scripts/dot_app_protocol.gd')
	if not protocol.accept_reply(reply,chat_request):return false
	var queued=0
	for index in range(reply.get('commands',[]).size()):
		var command=reply.commands[index]
		if not protocol.valid_command(command):return
		var id=(chat_request+':'+channel+'-command:'+str(index)).sha256_text().substr(0,32)
		var args=command.arguments.duplicate(true)
		args.event_id=id
		var path=data_dir.path_join('dotlink/inbox/'+id+'.json')
		if not FileAccess.file_exists(path) and not dotlink_receipts.has(id):
			if not preload('res://scripts/dotlink_runtime.gd').atomic_json(path,{'id':id,'tool':command.tool,'arguments':args}):
				notify('Dot replied, but its game command could not be saved. Check device storage.')
				return false
		queued+=1
	var previous_messages=chat_messages.duplicate(true)
	var previous_request=chat_request
	var previous_binding=chat_binding
	chat_messages.append({'role':'assistant','source':'actual_chatgpt_dot','channel':channel,'connection':chat_binding,'text':reply.text,'id':chat_request,'at':Time.get_unix_time_from_system()})
	chat_messages=chat_messages.slice(maxi(0,chat_messages.size()-60))
	chat_request=''
	chat_binding=''
	if channel=='mail':mail_verified=true
	chat_delivery=('Matching reply received from your ChatGPT Android app.' if channel=='android' else 'Matching authenticated email reply received from your configured Dot.')+(' '+str(queued)+' game commands queued; completion is recorded separately.' if queued else '')
	if channel=='tunnel':chat_delivery='Your Dot replied through the private connection.'
	if not _save():
		chat_messages=previous_messages
		chat_request=previous_request
		chat_binding=previous_binding
		chat_delivery='Reply received, but could not be saved. Free device storage; the local handoff remains available.'
		return false
	_update_chat()
	chat_overlay.show_reply(reply.text)
	room.pet()
	_desktop_notification('Your Dot replied','A reply from your own Dot is waiting in its living space.')
	return true

func _talk_panel():
	if chat_transport=='tunnel':
		_text(chat_delivery)
		panel_body.add_child(_button('Chat here',func():
			_open('home')
			chat_overlay.focus_chat()))
		panel_body.add_child(_button('Private Dot connection',func():_open('connect')))
		return
	if chat_transport=='android':
		_text(chat_delivery)
		panel_body.add_child(_button('Chat here',func():
			_open('home')
			chat_overlay.focus_chat()))
		panel_body.add_child(_button('ChatGPT app connection',func(): _open('connect')))
		if not chat_request.is_empty():panel_body.add_child(_button('Stop waiting here',_stop_chat_wait))
		return
	if chat_transport=='mail':
		_text(chat_delivery)
		panel_body.add_child(_button('Chat here',func():
			_open('home')
			chat_overlay.focus_chat()))
		panel_body.add_child(_button('Mail connection settings',func(): _open('connect')))
		if not chat_request.is_empty():panel_body.add_child(_button('Stop waiting here',_stop_chat_wait))
		return
	if not _desktop_bridge_available():
		_text(chat_delivery)
		return
	_text('Your actual ChatGPT dot, at home with you. Keep ChatGPT open on this computer to talk together.')
	_text(chat_delivery)
	for message in chat_messages.slice(maxi(0,chat_messages.size()-8)):
		_text(('You: ' if message.get('role')=='user' else 'Your actual Dot: ')+str(message.get('text','')))
	var input=TextEdit.new()
	input.placeholder_text='Talk to your Dot, ask for help, or plan your next little adventure…'
	input.custom_minimum_size=Vector2(0,100)
	input.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY
	input.add_theme_font_size_override('font_size',18)
	input.add_theme_color_override('font_color',Color('#534658'))
	input.add_theme_color_override('font_placeholder_color',Color('#a08e9f'))
	input.add_theme_stylebox_override('normal',_style(Color('#fff9eb'),Color('#cfbbcc'),12))
	input.add_theme_stylebox_override('focus',_style(Color('#fff9eb'),Color('#b298c3'),12))
	panel_body.add_child(input)
	panel_body.add_child(_button('Send to my actual Dot',func(): _send_dot_message(input.text),Color('#dfbfd5'),not chat_request.is_empty()))
	panel_body.add_child(_button('Open its ChatGPT conversation',func(): _open_actual_dot(),Color('#d3d7e9')))
	panel_body.add_child(_button('Call my Dot in ChatGPT',func(): _open_actual_dot(true),Color('#d3ddc5')))
	if not chat_request.is_empty():
		panel_body.add_child(_button('Stop waiting here',func():
			chat_request=''
			chat_delivery='Stopped waiting in the game. Your Dot may still finish its ChatGPT task.'
			_save()
			_update_chat()
			_fill_panel(),Color('#e8d6c4')))
	panel_body.add_child(_button('Our life together',func(): _open('journal'),Color('#dedcbd')))

func _desktop_bridge_available():
	return OS.get_name()=='Linux' and not OS.has_feature('android') and DisplayServer.get_name()=='X11'

func _bridge_script():
	var helper=ProjectSettings.globalize_path('res://scripts/dot_bridge.py')
	if OS.has_feature('standalone') or OS.has_feature('release'): helper=OS.get_executable_path().get_base_dir().path_join('dot_bridge.py')
	return helper

func _open_actual_dot(call_voice=false):
	if chat_transport=='tunnel':
		_open('connect')
		return
	if OS.has_feature('android'):
		if not dot_android.open_dot():notify('Install the official ChatGPT Android app and sign in to your own Dot.')
		return
	if not _desktop_bridge_available():
		notify(chat_delivery)
		return
	var helper=_bridge_script()
	if FileAccess.file_exists(helper): OS.create_process('/usr/bin/python3',PackedStringArray([helper,'--data',data_dir,'--call' if call_voice else '--open-only']))
	else: notify('The desktop Dot handoff helper is missing.')

func _send_dot_message(text):
	if chat_transport=='tunnel':return _send_tunnel_message(text)
	if chat_transport=='android':return _send_android_message(text)
	if chat_transport=='mail':return _send_mail_message(text)
	if not _desktop_bridge_available():
		notify(chat_delivery)
		return false
	text=text.strip_edges()
	if text.is_empty() or text.length()>6000:
		notify('Enter a message of up to 6,000 characters.')
		return false
	if not chat_request.is_empty(): return false
	if not FileAccess.file_exists(_bridge_script()):
		notify('The desktop Dot conversation helper is missing.')
		return false
	chat_request=Crypto.new().generate_random_bytes(16).hex_encode()
	chat_messages.append({'role':'user','text':text,'id':chat_request,'at':Time.get_unix_time_from_system()})
	var file=FileAccess.open(data_dir.path_join('dot-request.json'),FileAccess.WRITE)
	file.store_string(JSON.stringify({'id':chat_request,'text':text}))
	file.close()
	FileAccess.set_unix_permissions(data_dir.path_join('dot-request.json'),384)
	chat_delivery='Handing your message to your actual Dot…'
	_save()
	_update_chat()
	if tab=='talk' and panel.visible: _fill_panel()
	OS.create_process('/usr/bin/python3',PackedStringArray([_bridge_script(),'--data',data_dir]))
	return true

func _send_android_message(text):
	text=text.strip_edges()
	if not dot_android.available() or not chat_request.is_empty():return false
	var id=Crypto.new().generate_random_bytes(16).hex_encode()
	var context={'world':preload('res://scripts/dotlink_runtime.gd').snapshot(self),'character':{'name':state.name,'level':Local.level(state),'food':state.food,'joy':state.joy,'energy':state.energy}}
	var prompt=preload('res://scripts/dot_app_protocol.gd').request_body(id,text,context)
	if prompt.is_empty():
		notify('Enter a message of up to 6,000 characters.')
		return false
	chat_request=id
	chat_messages.append({'role':'user','channel':'android','text':text,'id':id,'at':Time.get_unix_time_from_system()})
	if not _save():
		chat_request=''
		chat_messages.pop_back()
		return false
	if not dot_android.begin(id,prompt):
		chat_request=''
		chat_messages.pop_back()
		_save()
		notify('The ChatGPT handoff could not start. Open Connect to check permissions or clear an abandoned handoff.')
		return false
	chat_delivery='Review the prepared message in your actual Dot conversation and tap Send in ChatGPT.'
	_update_chat()
	return true

func _send_mail_message(text):
	text=text.strip_edges()
	if not dot_mail.can_send() or not chat_request.is_empty():
		notify('Connect your own mail account before sending, or wait for the current reply.')
		return false
	if text.is_empty() or text.length()>6000:return false
	var id=Crypto.new().generate_random_bytes(16).hex_encode()
	var context={'world':preload('res://scripts/dotlink_runtime.gd').snapshot(self),'character':{'name':state.name,'level':Local.level(state),'food':state.food,'joy':state.joy,'energy':state.energy}}
	chat_request=id
	chat_binding=preload('res://scripts/dot_mail_protocol.gd').binding(mail_profile)
	chat_messages.append({'role':'user','channel':'mail','text':text,'id':id,'at':Time.get_unix_time_from_system()})
	if not _save():
		chat_request=''
		chat_binding=''
		chat_messages.pop_back()
		notify('The message was not sent because the local save could not be written.')
		return false
	if not dot_mail.send_message(id,text,context):
		chat_request=''
		chat_binding=''
		chat_messages.pop_back()
		_save()
		return false
	_update_chat()
	return true

func _poll_dot_reply():
	if chat_transport in ['mail','android','tunnel']:return
	var status_file=data_dir.path_join('dot-bridge-status.json')
	if FileAccess.file_exists(status_file):
		var status=JSON.parse_string(FileAccess.get_file_as_string(status_file))
		if status is Dictionary and status.get('request_id','')==chat_request and not chat_request.is_empty() and status.get('text','')!=chat_delivery:
			chat_delivery=status.get('text','')
			if status.get('status')=='error':
				chat_request=''
				notify(chat_delivery)
				_save()
			_update_chat()
			if tab=='talk' and panel.visible: _fill_panel()
	var reply_file=data_dir.path_join('dot-reply.json')
	if not FileAccess.file_exists(reply_file): return
	var raw=FileAccess.get_file_as_string(reply_file)
	if raw.length()>32000 or raw.sha256_text()==chat_reply_seen: return
	var reply=JSON.parse_string(raw)
	if not DotProtocol.accept_reply(reply,chat_request): return
	chat_reply_seen=raw.sha256_text()
	chat_messages.append({'role':'assistant','source':'actual_chatgpt_dot','text':reply.text,'id':reply.get('request_id','setup'),'at':Time.get_unix_time_from_system()})
	chat_messages=chat_messages.slice(maxi(0,chat_messages.size()-60))
	chat_request=''
	chat_delivery='Reply received from your actual ChatGPT dot through its connected computer.'
	var status=FileAccess.open(status_file,FileAccess.WRITE)
	status.store_string(JSON.stringify({'status':'received','text':chat_delivery}))
	status.close()
	_save()
	_update_chat()
	room.pet()
	chat_overlay.show_reply(reply.text)
	notify('Your actual Dot replied in chat.')
	_desktop_notification('Your Dot replied','A new reply from your actual ChatGPT dot is waiting in its living space.')
	if tab=='talk' and panel.visible: _fill_panel()

func _start_dotlink():
	if OS.get_name()!='Linux' or OS.has_feature('android'): return
	var helper=ProjectSettings.globalize_path('res://scripts/dotlink.py')
	if OS.has_feature('release') or OS.has_feature('standalone'): helper=OS.get_executable_path().get_base_dir().path_join('dotlink.py')
	if not FileAccess.file_exists(helper): return
	_write_world_snapshot()
	dotlink_pid=OS.create_process('/usr/bin/python3',PackedStringArray([helper,'--data',data_dir,'--parent',str(OS.get_process_id())]))

func _write_world_snapshot():
	preload('res://scripts/dotlink_runtime.gd').atomic_json(data_dir.path_join('world-snapshot.json'),preload('res://scripts/dotlink_runtime.gd').snapshot(self))

func _update_task_activity():
	activity_view=activity_model.presentation(Time.get_unix_time_from_system())
	neighborhood.set_task_activity(activity_view)
	room.set_task_activity(activity_view)
	if is_instance_valid(prism):prism.set_task_activity(activity_view)

func _poll_activity_reports():
	var folder=data_dir.path_join('dotlink/activity-inbox')
	if not DirAccess.dir_exists_absolute(folder):return
	var commands=[]
	for filename in DirAccess.get_files_at(folder):
		if not filename.ends_with('.json'):continue
		var id=filename.get_basename()
		if id.length()!=32 or not id.is_valid_hex_number(false) or dotlink_receipts.has(id):continue
		var command=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(filename)))
		if command is Dictionary and command.get('id')==id and command.get('tool')=='report_activity' and command.get('arguments') is Dictionary:commands.append(command)
	commands.sort_custom(func(a,b):return int(a.arguments.get('sequence',0))<int(b.arguments.get('sequence',0)))
	for command in commands.slice(0,32):
		var result=activity_model.report(command.arguments,Time.get_unix_time_from_system())
		dotlink_receipts[command.id]={'command_id':command.id,'status':'failed' if result.has('error') else 'completed','message':result.get('error',result.get('message','Activity updated.'))}
		_save()
		preload('res://scripts/dotlink_runtime.gd').atomic_json(data_dir.path_join('dotlink/receipts').path_join(command.id+'.json'),dotlink_receipts[command.id])
	_update_task_activity()

func _poll_dotlink():
	if dotlink_running or not dotlink_active.is_empty() or busy: return
	var folder=data_dir.path_join('dotlink/inbox')
	var files=DirAccess.get_files_at(folder)
	files.sort()
	for filename in files:
		if not filename.ends_with('.json'): continue
		var id=filename.get_basename()
		if id.length()!=32 or not id.is_valid_hex_number(false): continue
		if dotlink_receipts.has(id):
			var receipt=data_dir.path_join('dotlink/receipts').path_join(filename)
			if not FileAccess.file_exists(receipt): preload('res://scripts/dotlink_runtime.gd').atomic_json(receipt,dotlink_receipts[id])
			continue
		var command=JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(filename)))
		if command is Dictionary and command.get('id')==id and command.get('arguments') is Dictionary:
			dotlink_running=true
			_run_dotlink(command)
			return

func _finish_dotlink(command,result):
	var id=command.id
	if not dotlink_receipts.has(id):
		dotlink_receipts[id]={'command_id':id,'status':'failed' if result.has('error') else 'completed','message':result.get('error',result.get('message','Completed.'))}
	_save()
	preload('res://scripts/dotlink_runtime.gd').atomic_json(data_dir.path_join('dotlink/receipts').path_join(id+'.json'),dotlink_receipts[id])
	dotlink_running=false
	_write_world_snapshot()

func _run_dotlink(command):
	var args=command.arguments
	match command.get('tool',''):
		'move_to','interact','neighbor_request':
			if prism.active:
				_open('home')
				if command.tool=='interact' and args.target=='home':
					await _leave_prism()
					_finish_dotlink(command,{'message':'Returned to Homegrove.'})
					return
				var started=false
				if command.tool=='move_to':started=prism.walk_to(Vector2(float(args.x),float(args.z)))
				elif command.tool=='interact':started=prism.approach(args.target,false)
				if not started:
					_finish_dotlink(command,{'error':'That Prism destination is locked, blocked or unknown.'})
					return
				dotlink_active=command
				dotlink_running=false
				return
			if not state.world in ['home','meadow','moon']:
				if command.tool=='interact' and args.target=='home':
					var result=await activity('travel',{'world':'home'},command.id)
					if not result.has('error'):
						at_neighborhood=false
						_open('home')
					_finish_dotlink(command,result)
					return
				_finish_dotlink(command,{'error':'Return home before navigating Homegrove. Use interact with target home.'})
				return
			at_neighborhood=true
			_open('home')
			var started=false
			if command.tool=='move_to': started=neighborhood.walk_to(Vector2(float(args.x),float(args.z)),'Actual Dot command')
			elif command.tool=='neighbor_request': started=neighborhood.approach('npc:'+args.neighbor,false,'Actual Dot command')
			else: started=neighborhood.approach(args.target,false,'Actual Dot command')
			if not started:
				_finish_dotlink(command,{'error':'That destination is unknown, blocked, or unreachable.'})
				return
			dotlink_active=command
			dotlink_running=false
		'set_goal':
			world_goal=str(args.goal).substr(0,240)
			_finish_dotlink(command,{'message':'World goal saved.'})
		'write_journal':
			var result=await activity('moment',{'summary':args.summary,'source':'dot_report'},command.id)
			_finish_dotlink(command,result)
		'report_task_progress':
			var result=await activity('work_report',args,command.id)
			_finish_dotlink(command,result)
		_: _finish_dotlink(command,{'error':'Unknown local world command.'})

func _dotlink_arrived(success):
	if dotlink_active.is_empty(): return
	var command=dotlink_active
	dotlink_active={}
	dotlink_running=true
	if not success:
		_finish_dotlink(command,{'error':'Movement was interrupted by player control.'})
		return
	if command.tool=='move_to':
		_finish_dotlink(command,{'message':'Arrived at the requested Homegrove position.'})
		return
	if command.tool=='neighbor_request':
		var result=await _chapter_action('quest_'+command.arguments.operation,{'id':command.arguments.neighbor},command.id)
		_finish_dotlink(command,result)
		return
	var target=command.arguments.target
	if target.begins_with('prism:'):
		var result=await _prism_interact(target,command.id)
		_finish_dotlink(command,result)
	elif target=='wardrobe':
		_open('wardrobe')
		_finish_dotlink(command,{'message':'Arrived at the wardrobe; character creator opened.'})
	elif _is_chapter_target(target):
		var result=await _chapter_interact(target,command.id)
		_finish_dotlink(command,result)
	elif target.begins_with('gather:'):
		var result=await _gather_trail(target,command.id)
		_finish_dotlink(command,result)
	elif target in ['library','workshop']:
		_open('journal')
		_finish_dotlink(command,{'message':'Arrived at the work district and opened reported accomplishments.'})
	elif target=='bench':
		var result={'message':'Resting beside the fountain.'}
		if state.energy<100: result=await activity('care',{'kind':'rest'},command.id)
		_finish_dotlink(command,result)
	elif target.begins_with('npc:'):
		neighbor_id=target.trim_prefix('npc:')
		var result=await activity('meet_neighbor',{'neighbor':neighbor_id},command.id)
		_open('neighbor')
		_finish_dotlink(command,result)
	else:
		var result=await activity('travel',{'world':target},command.id)
		if not result.has('error'):
			at_neighborhood=target!='home'
			if target=='puzzle':
				prism.refresh(state)
				prism.restore_position()
				_open('home')
			elif target in ['rpg','memory']: _open('arcade')
			elif target=='garden': _open('garden')
			elif target=='kitchen': _open('kitchen')
			else: _open('home')
		_finish_dotlink(command,result)

func _settings_panel():
	_text('Use Quit Dot World below to save and close the app.' if mobile_mode else 'Dot World lives beside your clock while the window is hidden. Click its tray icon to restore it.')
	if not mobile_mode: panel_body.add_child(_button('Use desktop widget',func(): set_widget_mode(true),Color('#d1dfd7')))
	if mobile_mode:_mobile_settings()
	panel_body.add_child(_button('Notifications: '+('on' if notifications_enabled else 'off'),func():
		notifications_enabled=not notifications_enabled
		_save()
		_fill_panel(),Color('#d8d4ea')))
	if OS.get_name()=='Linux': panel_body.add_child(_button('Send a test notification',func(): _desktop_notification('Dot World','Your Dot’s living space is ready in the system tray.'),Color('#d4e0c3')))
	panel_body.add_child(_button('Quit Dot World',_quit_application,Color('#e8cbd2')))

func _mobile_settings():
	_text('Touch controls · left stick moves, right-side swipe looks, pinch zooms. Tap the world to walk or use objects. Controls hide while menus or chat are open.')
	for entry in [['Control opacity','opacity',0.2,0.9,0.05],['Control size','scale',0.75,1.3,0.05],['Edge spacing','inset',14.0,80.0,2.0],['Camera sensitivity','sensitivity',0.4,2.0,0.1]]:
		var key=entry[1]
		var label=_label(entry[0]+' · '+str(snappedf(mobile_preferences[key],0.01)),18)
		panel_body.add_child(label)
		var slider=HSlider.new()
		slider.min_value=entry[2]
		slider.max_value=entry[3]
		slider.step=entry[4]
		slider.value=mobile_preferences[key]
		slider.custom_minimum_size=Vector2(0,48)
		panel_body.add_child(slider)
		slider.value_changed.connect(func(value):
			mobile_preferences[key]=value
			label.text=entry[0]+' · '+str(snappedf(value,0.01))
			touch_controls.configure(mobile_preferences,mobile_safe))
		slider.drag_ended.connect(func(_changed):_save())
	panel_body.add_child(_button('Left-handed layout: '+('on' if mobile_preferences.left_handed else 'off'),func():
		mobile_preferences.left_handed=not mobile_preferences.left_handed
		_layout_mobile_ui()
		_save()
		_fill_panel()))
	panel_body.add_child(_button('Reset touch controls',func():
		mobile_preferences=preload('res://scripts/mobile_layout.gd').DEFAULTS.duplicate()
		_layout_mobile_ui()
		_save()
		_fill_panel()))

func _room_action(kind):
	match kind:
		'pet':
			room.pet()
			activity('care',{'kind':'play'})
		'rest': activity('care',{'kind':'rest'})
		'feed': activity('care',{'kind':'feed'})
		'lights':
			room.toggle_lights()
			notify('A cozy evening.' if room.night else 'Let the sunshine in.')
		'spin':
			room.chair_turn=TAU
			notify('Wheee!')
		_: _open(kind)

func activity(action,args,command_id=""):
	if busy: return {'error':'Another action is still running.'}
	if not command_id.is_empty() and dotlink_receipts.has(command_id): return dotlink_receipts[command_id]
	if not action in ['profile','equip','decorate'] and Time.get_ticks_msec()-last_action<800: return {'error':'Please wait a moment before the next action.'}
	last_action=Time.get_ticks_msec()
	busy=true
	var result
	var previous_badges=state.achievements.duplicate()
	var previous_level=Local.level(state)
	result=Local.activity(state,action,args,catalog)
	if result.has('error'):
		notify(result.error)
	else:
		state=result.state
		revision=int(result.get('revision',revision))
		if not command_id.is_empty(): dotlink_receipts[command_id]={'command_id':command_id,'status':'completed','message':result.get('message','Saved.')}
		notify(result.get('message','Saved.'))
		_save()
		room.pet()
		if action=='care': room.play_emote(args.kind)
		elif action=='cook': room.play_emote('feed')
		if state.achievements.size()>previous_badges.size(): _desktop_notification('A new achievement!',result.get('message','Your Dot earned a new badge.'))
		elif Local.level(state)>previous_level: _desktop_notification('Growing together','Your Dot reached level '+str(Local.level(state))+'. Check your world portals!')
	busy=false
	_refresh()
	return result

func _save():
	if is_instance_valid(prism) and prism.active:_save_prism_position()
	# Publish observations before a persisted completion can be read by DotLink.
	if is_instance_valid(prism) and is_instance_valid(neighborhood): _write_world_snapshot()
	var file=FileAccess.open(data_dir.path_join('home.tmp'),FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({'state':state,'catalog':catalog,'revision':revision,'pending':pending,'base':local_base,'notifications_enabled':notifications_enabled,'mobile_controls':mobile_preferences,'widget_mode':widget_mode,'widget_pinned':widget_pinned,'chat_messages':chat_messages,'chat_request':chat_request,'chat_reply_seen':chat_reply_seen,'chat_transport':chat_transport,'chat_binding':chat_binding,'mail_profile':mail_profile,'mail_verified':mail_verified,'local_conflicts':local_conflicts,'at_neighborhood':at_neighborhood,'world_view_version':2,'activity_tasks':activity_model.tasks,'exploration_stops':neighborhood.exploration_stops,'world_goal':world_goal,'world_position':{'x':neighborhood.dot.position.x,'z':neighborhood.dot.position.z},'autonomy_enabled':neighborhood.autonomy_enabled,'dotlink_receipts':dotlink_receipts}))
		var write_error=file.get_error()
		file.close()
		if write_error!=OK:return false
		FileAccess.set_unix_permissions(data_dir.path_join('home.tmp'),384)
		return DirAccess.rename_absolute(data_dir.path_join('home.tmp'),data_dir.path_join('home.json'))==OK
	return false

func notify(text):
	if is_instance_valid(toast_label): toast_label.text=text
	toast_time=5.0

func _process(delta):
	if mobile_mode and is_instance_valid(touch_controls):
		mobile_layout_poll+=delta
		if mobile_layout_poll>1:
			mobile_layout_poll=0
			_layout_mobile_ui()
		var typing=get_viewport().gui_get_focus_owner() is LineEdit or get_viewport().gui_get_focus_owner() is TextEdit
		touch_controls.set_blocked(panel.visible or typing or not chat_overlay.collapsed)
		touch_controls.use_label='USE'
		chat_overlay.visible=not panel.visible
	if neighborhood.active or room.visible or prism.active:
		if activity_view.get('source')=='actual_dot_report':status_label.text='Dot activity · '+str(activity_view.get('summary','')).substr(0,90)+(' · '+str(activity_view.active_count)+' tasks' if activity_view.active_count>1 else '')
		else:status_label.text=('Prism Isles · '+str(_prism_cleared())+'/3 courts lit' if prism.active else ('Activity update unavailable · ' if activity_view.get('connection')=='stale' else '')+('Local exploring' if neighborhood.active and neighborhood.autonomy_enabled else 'At home')+(' · '+world_goal.substr(0,55) if not world_goal.is_empty() else ''))
	if tray_hidden and DisplayServer.window_is_focused(): _show_window()
	if widget_mode: widget_shell.refresh(self)
	var active_camera=prism.camera if prism.active else (neighborhood.camera if neighborhood.active else (room.camera if room.visible else outdoor.camera))
	if is_instance_valid(active_camera) and get_viewport().get_camera_3d()!=active_camera: active_camera.make_current()
	dotlink_poll+=delta
	world_save_time+=delta
	if dotlink_poll>0.5:
		dotlink_poll=0
		_update_task_activity()
		_poll_activity_reports()
		_write_world_snapshot()
		_poll_dotlink()
	if world_save_time>5:
		world_save_time=0
		if is_instance_valid(neighborhood): _save()
	if is_instance_valid(chat_overlay):
		var camera=prism.camera if prism.active else (neighborhood.camera if neighborhood.active else (room.camera if room.visible else outdoor.camera))
		var point=prism.dot.position+Vector3(0,1,0) if prism.active else neighborhood.dot.position+Vector3(0,0.85,0) if neighborhood.active else (room.dot.position+Vector3(0,0.8,0) if room.visible else Vector3(0,0.31,0))
		chat_overlay.track_dot(camera,point,not panel.visible)
	bridge_poll+=delta
	if bridge_poll>1:
		bridge_poll=0
		_poll_dot_reply()
	tray_poll+=delta
	if tray_poll>0.3:
		tray_poll=0
		_poll_tray()
		if tray_ready and not tray_hidden and DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_MINIMIZED: _hide_to_tray()
	if toast_time>0:
		toast_time-=delta
		if toast_time<=0: toast_label.text=''

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ENTER and not panel.visible:
			chat_overlay.focus_chat()
			get_viewport().set_input_as_handled()
			return
		if event.keycode==KEY_ESCAPE: _open('home')

func _notification(what):
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:
		if not state.is_empty(): _save()
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if panel.visible: _open('home')
		else: _quit_application()
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if tray_ready: _hide_to_tray()
		else: _quit_application()

func _start_tray():
	if OS.get_name() in ['Windows','macOS']:
		var indicator=StatusIndicator.new()
		indicator.icon=preload('res://assets/icon.svg')
		indicator.tooltip='Dot World — click to restore your Dot'
		indicator.pressed.connect(func(_button,_position): _show_window())
		add_child(indicator)
		tray_ready=not indicator.get_rect().size==Vector2.ZERO
		return
	if OS.get_name()!='Linux' or OS.has_feature('android'): return
	if FileAccess.file_exists(data_dir.path_join('tray-command.json')): DirAccess.remove_absolute(data_dir.path_join('tray-command.json'))
	var helper=ProjectSettings.globalize_path('res://scripts/linux_tray.py')
	if OS.has_feature('standalone') or OS.has_feature('release'):
		helper=OS.get_executable_path().get_base_dir().path_join('linux_tray.py')
	var icon=ProjectSettings.globalize_path('res://assets/icon.svg')
	if OS.has_feature('standalone') or OS.has_feature('release') or not FileAccess.file_exists(icon): icon=OS.get_executable_path().get_base_dir().path_join('icon.svg')
	if FileAccess.file_exists(helper):
		if FileAccess.file_exists(data_dir.path_join('tray-status.json')): DirAccess.remove_absolute(data_dir.path_join('tray-status.json'))
		tray_pid=OS.create_process('/usr/bin/python3',PackedStringArray([helper,'--data',data_dir,'--icon',icon,'--parent',str(OS.get_process_id())]))

func _poll_tray():
	if tray_pid<0: return
	var status_file=data_dir.path_join('tray-status.json')
	if FileAccess.file_exists(status_file):
		var value=JSON.parse_string(FileAccess.get_file_as_string(status_file))
		tray_ready=value is Dictionary and value.get('ready',false)
	var commands=data_dir.path_join('tray-command.json')
	if FileAccess.file_exists(commands):
		var cmd=JSON.parse_string(FileAccess.get_file_as_string(commands))
		if cmd is Dictionary and cmd.get('id','')!=tray_command:
			tray_command=cmd.get('id','')
			match cmd.get('action',''):
				'show': _show_window()
				'widget':
					_show_window()
					set_widget_mode(true)
				'hide': _hide_to_tray()
				'quit': _quit_application()
				'settings':
					_show_window()
					_open('settings')

func _hide_to_tray():
	_save()
	if tray_ready:
		tray_hidden=true
		_set_linux_window_visibility(false)
		get_viewport().disable_3d=true
		Engine.max_fps=5
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)

func _show_window():
	tray_hidden=false
	_set_linux_window_visibility(true)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_move_to_foreground()
	get_viewport().disable_3d=false
	Engine.max_fps=30

func _set_linux_window_visibility(show_window):
	if OS.get_name()=='Linux' and DisplayServer.get_name()=='X11':
		var handle=DisplayServer.window_get_native_handle(DisplayServer.WINDOW_HANDLE)
		OS.execute('/usr/bin/xdotool',PackedStringArray(['windowmap' if show_window else 'windowunmap',str(handle)]))
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if show_window else DisplayServer.WINDOW_MODE_MINIMIZED)

func _quit_application():
	_save()
	if is_instance_valid(dot_tunnel):dot_tunnel.disconnect_tunnel()
	if tray_pid>0 and OS.is_process_running(tray_pid): OS.kill(tray_pid)
	if dotlink_pid>0 and OS.is_process_running(dotlink_pid): OS.kill(dotlink_pid)
	DirAccess.remove_absolute(data_dir.path_join('dotlink-status.json'))
	get_tree().quit()

func _desktop_notification(title,text):
	if notifications_enabled and OS.get_name()=='Linux':
		OS.create_process('/usr/bin/notify-send',PackedStringArray(['--app-name=Dot World','--icon=applications-games','--expire-time=7000',title,text]))

func _capture():
	await get_tree().create_timer(8).timeout
	var image=get_viewport().get_texture().get_image()
	image.save_png(data_dir.path_join('native-home.png'))
	print('Native screenshot saved. FPS: '+str(Engine.get_frames_per_second())+'; streamed chunks: '+str(neighborhood.scenery.chunks.size()))
	get_tree().quit()

func _smoke_test():
	assert(state.has('name'))
	assert(room.get_child_count()>8)
	at_neighborhood=true
	_open('worlds')
	assert(panel.visible and neighborhood.visible and not room.visible)
	assert(not neighborhood.interactive)
	_open('wardrobe')
	assert(neighborhood.visible and not room.visible)
	_open('kitchen')
	_open('arcade')
	_open('achievements')
	_open('journal')
	_open('trails')
	assert(neighborhood.visible and not room.visible)
	_open('connect')
	_open('garden')
	var preserved=state.duplicate(true)
	state=Local.fresh()
	state.xp=100
	state.world='memory'
	state=Local.activity(state,'memory_start',{},catalog).state
	_open('arcade')
	state.world='garden'
	state=Local.activity(state,'plant',{},catalog).state
	_open('garden')
	state.world='puzzle'
	state=Local.activity(state,'challenge',{},catalog).state
	_open('arcade')
	state.world='rpg'
	state=Local.activity(state,'battle',{},catalog).state
	_open('arcade')
	neighbor_id='pippa'
	_open('neighbor')
	state.world='meadow'
	_open('home')
	assert(neighborhood.visible and not outdoor.visible)
	state=preserved
	_open('talk')
	_open('settings')
	at_neighborhood=true
	_open('home')
	assert(neighborhood.active and neighborhood.visible)
	at_neighborhood=false
	state.world='home'
	_open('home')
	assert(room.visible and not neighborhood.visible)
	_open('achievements')
	assert(room.visible and not neighborhood.visible)
	_open('home')
	assert(not panel.visible)
	assert(chat_overlay.chat_panel.visible)
	chat_overlay.show_reply('A saved reply [b]stays literal[/b].')
	assert(chat_overlay.bubble_text.text=='A saved reply [b]stays literal[/b].')
	_save()
	print('Native smoke checks passed: room, UI panels, save path.')
	get_tree().quit()


func _is_chapter_target(target):
	return target.begins_with('landmark:') or target.begins_with('seed_parcel:') or target.begins_with('lantern:') or target in ['picnic_pickup','picnic_deliver','camp_rest']

func _chapter_action(action,args,command_id=''):
	if not neighborhood.active:return {'error':'Go outside to use the trail landmarks.'}
	var payload=args.duplicate(true)
	payload.position={'x':neighborhood.dot.position.x,'z':neighborhood.dot.position.z}
	return await activity(action,payload,command_id)

func _chapter_interact(target,command_id=''):
	var bits=target.split(':')
	return await _chapter_action(bits[0],{'id':bits[1] if bits.size()>1 else ''},command_id)

func _quest_card(id):
	Chapter.ensure(state)
	var quest=Chapter.QUESTS[id]
	var status=state.chapter.quests[id]
	_text(quest.name+' · '+status.capitalize())
	_text(quest.description)
	_text('Reward: '+quest.reward)
	if status=='available':
		panel_body.add_child(_button('Accept request',func(): _chapter_action('quest_accept',{'id':id}),Color('#d1e1b6')))
	elif status=='active':
		_text(Chapter.progress(state,id))
		panel_body.add_child(_button('Complete request',func(): _chapter_action('quest_claim',{'id':id}),Color('#d1e1b6'),not Chapter.ready(state,id)))
	else:_text('Thank you! Your keepsake is available in Dress up → home decorations.')

func _trail_walk(id):
	if not state.world in ['home','meadow','moon']:
		notify('Return to Homegrove before following an atlas route.')
		return
	at_neighborhood=true
	_open('home')
	trail_target=id
	var spec=Chapter.site(id)
	if not neighborhood.approach('landmark:'+id):notify('This path is blocked. Move to the road and try again.')
	else:notify('Following the trail to '+spec.name+'. Movement keys interrupt the route.')

func _trails():
	Chapter.ensure(state)
	_text('Homegrove expedition · '+str(state.chapter.landmarks.size())+'/6 landmarks inspected. Select a map pin to walk there. The map marks places; inspect each sign in the world to record it.')
	var map=preload('res://scripts/trail_map.gd').new()
	map.discovered=state.chapter.landmarks
	map.player=Vector2(neighborhood.dot.position.x,neighborhood.dot.position.z)
	map.target=trail_target
	panel_body.add_child(map)
	map.selected.connect(_trail_walk)
	for spec in Chapter.SITES:
		var id=spec.id
		_row_button(spec.name,('Inspected · ' if state.chapter.landmarks.has(id) else 'Uncharted · ')+spec.hint,func(): _trail_walk(id))
	_text('Neighbor requests · Speak to Pippa, Mallow and Nori by their cottages to accept or complete requests.')
	for id in ['pippa','mallow','nori']:
		var neighbor=id
		var q=Chapter.QUESTS[id]
		_row_button(q.name,state.chapter.quests[id].capitalize()+' · '+Chapter.progress(state,id),func():
			if not state.world in ['home','meadow','moon']:
				notify('Return to Homegrove first.')
				return
			at_neighborhood=true
			_open('home')
			if not neighborhood.approach('npc:'+neighbor):notify('Walk to the village road first.'))
	_text('Lantern grove: '+('Awakened — keepsake earned' if state.chapter.lantern_solved else ('Open — read the clue at the grove and light the lanterns in order' if state.chapter.quests.nori=='completed' else 'Finish Nori’s request to awaken the puzzle')))


func _save_prism_position():
	state.prism.position={'x':prism.dot.position.x,'z':prism.dot.position.z}

func _prism_cleared():
	var count=0
	for board in state.prism.boards:
		if board.cleared:count+=1
	return count

func _leave_prism():
	_save_prism_position()
	prism.cancel_route()
	var result=await activity('travel',{'world':'home'})
	if result.has('error'):return result
	at_neighborhood=true
	_open('home')
	_save()
	return {'message':'Returned to Homegrove.'}

func _prism_interact(target,command_id=''):
	if not prism.active:return {'error':'Enter Prism Isles first.'}
	if target=='prism:exit':return await _leave_prism()
	var bits=target.split(':')
	if bits.size()<2:return {'error':'Unknown Prism object.'}
	var action='prism_'+bits[1]
	var args={'position':{'x':prism.dot.position.x,'z':prism.dot.position.z}}
	if bits.size()>2:args.board=int(bits[2])
	if bits.size()>3:args.index=int(bits[3])
	return await activity(action,args,command_id)
