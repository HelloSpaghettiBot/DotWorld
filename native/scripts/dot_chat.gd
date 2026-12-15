extends Control
signal message_submitted(text: String)
signal conversation_requested
var history: RichTextLabel
var input: LineEdit
var send: Button
var delivery: Label
var body: VBoxContainer
var chat_panel: PanelContainer
var bubble: PanelContainer
var bubble_text: Label
var tail: Polygon2D
var bubble_seconds := 0.0
var collapsed := false
var last_reply := ''
var replay: Button
var fold: Button
var compact := false
var full_collapsed := false
var mobile_area := Rect2()

func box(color, border, radius=14):
	var style=StyleBoxFlat.new()
	style.bg_color=color
	style.border_color=border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left=14
	style.content_margin_right=14
	style.content_margin_top=10
	style.content_margin_bottom=10
	return style

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	chat_panel=PanelContainer.new()
	chat_panel.position=Vector2(28,478)
	chat_panel.custom_minimum_size=Vector2(405,0)
	chat_panel.add_theme_stylebox_override('panel',box(Color(0.13,0.10,0.20,0.66),Color(0.83,0.73,0.90,0.55)))
	add_child(chat_panel)
	var column=VBoxContainer.new()
	column.add_theme_constant_override('separation',7)
	chat_panel.add_child(column)
	var header=HBoxContainer.new()
	column.add_child(header)
	var name=Label.new()
	name.text='You & Dot'
	name.add_theme_color_override('font_color',Color('#f4dcf0'))
	name.add_theme_font_size_override('font_size',19)
	name.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(name)
	replay=Button.new()
	replay.text='Bubble'
	replay.flat=true
	replay.tooltip_text='Show the latest saved Dot reply above Dot again'
	replay.pressed.connect(func():
		if not last_reply.is_empty(): show_reply(last_reply))
	header.add_child(replay)
	var open_dot=Button.new()
	open_dot.text='ChatGPT ↗'
	open_dot.visible=OS.get_name()=='Linux' and not OS.has_feature('android')
	open_dot.flat=true
	open_dot.tooltip_text='Open your actual Dot’s conversation in ChatGPT'
	open_dot.pressed.connect(func(): conversation_requested.emit())
	header.add_child(open_dot)
	fold=Button.new()
	fold.text='−'
	fold.flat=true
	fold.tooltip_text='Collapse or expand chat'
	header.add_child(fold)
	body=VBoxContainer.new()
	body.add_theme_constant_override('separation',7)
	column.add_child(body)
	fold.pressed.connect(func():
		collapsed=not collapsed
		body.visible=not collapsed
		if collapsed: input.release_focus()
		fold.text='+' if collapsed else '−'
		_layout_chat())
	history=RichTextLabel.new()
	history.custom_minimum_size=Vector2(375,174)
	history.selection_enabled=true
	history.scroll_following=true
	history.add_theme_font_size_override('normal_font_size',16)
	history.add_theme_color_override('default_color',Color('#f6edf7'))
	body.add_child(history)
	delivery=Label.new()
	delivery.custom_minimum_size=Vector2(375,0)
	delivery.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	delivery.add_theme_font_size_override('font_size',12)
	delivery.add_theme_color_override('font_color',Color('#c9b6d6'))
	body.add_child(delivery)
	var compose=HBoxContainer.new()
	body.add_child(compose)
	input=LineEdit.new()
	input.placeholder_text='Talk to your actual Dot…'
	input.max_length=6000
	input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	input.custom_minimum_size.y=39
	input.add_theme_color_override('font_color',Color('#fff3fb'))
	input.add_theme_color_override('font_placeholder_color',Color('#c8b9d0'))
	input.add_theme_stylebox_override('normal',box(Color(0.08,0.06,0.13,0.48),Color(0.6,0.5,0.7,0.6),8))
	input.add_theme_stylebox_override('focus',box(Color(0.08,0.06,0.13,0.64),Color('#e1b9d5'),8))
	compose.add_child(input)
	send=Button.new()
	send.text='Send'
	send.custom_minimum_size=Vector2(62,39)
	send.add_theme_color_override('font_color',Color('#fff0fa'))
	send.add_theme_stylebox_override('normal',box(Color(0.46,0.29,0.49,0.8),Color('#a77baf'),8))
	compose.add_child(send)
	send.pressed.connect(_submit)
	input.text_submitted.connect(func(_text): _submit())
	input.gui_input.connect(func(event):
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			input.release_focus()
			input.accept_event())
	bubble=PanelContainer.new()
	bubble.custom_minimum_size=Vector2(330,0)
	bubble.mouse_filter=Control.MOUSE_FILTER_IGNORE
	bubble.add_theme_stylebox_override('panel',box(Color('#fff6e6'),Color('#bf9fbd'),18))
	add_child(bubble)
	bubble_text=Label.new()
	bubble_text.custom_minimum_size=Vector2(302,0)
	bubble_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	bubble_text.add_theme_font_size_override('font_size',18)
	bubble_text.add_theme_color_override('font_color',Color('#58445e'))
	bubble.add_child(bubble_text)
	tail=Polygon2D.new()
	tail.polygon=PackedVector2Array([Vector2(0,0),Vector2(11,15),Vector2(22,0)])
	tail.color=Color('#fff6e6')
	add_child(tail)
	bubble.hide()
	tail.hide()

func _submit():
	if not send.disabled and not input.text.strip_edges().is_empty(): message_submitted.emit(input.text)

func update_conversation(messages, status, pending):
	history.clear()
	last_reply=''
	if messages.is_empty():
		history.add_text('Your actual Dot’s replies will appear here and above Dot. Press Enter to chat.\n')
	for message in messages.slice(maxi(0,messages.size()-40)):
		var owner=message.get('role')=='user'
		if not owner: last_reply=str(message.get('text',''))
		history.push_color(Color('#f2d8a5') if owner else Color('#c6ebd7'))
		history.add_text('You: ' if owner else 'Dot: ')
		history.pop()
		# add_text keeps messages literal; player/Dot text cannot inject rich markup.
		history.add_text(str(message.get('text',''))+'\n\n')
	delivery.text=status
	send.disabled=pending
	send.text='…' if pending else 'Send'
	replay.disabled=last_reply.is_empty()

func show_reply(text):
	bubble_text.text=text.substr(0,240)+('…\nRead the full reply in chat.' if text.length()>240 else '')
	bubble.reset_size()
	bubble_seconds=clampf(text.length()*0.065,10.0,24.0)

func track_dot(camera, point, active=true):
	var show_bubble=active and bubble_seconds>0 and is_instance_valid(camera) and not camera.is_position_behind(point)
	bubble.visible=show_bubble
	tail.visible=show_bubble
	if not show_bubble: return
	var anchor=camera.unproject_position(point)
	var pos=anchor-Vector2(bubble.size.x/2,bubble.size.y+20)
	pos.x=clampf(pos.x,16,get_viewport_rect().size.x-bubble.size.x-16)
	pos.y=maxf(16,pos.y)
	bubble.position=pos.round()
	tail.position=Vector2(clampf(anchor.x-11,pos.x+20,pos.x+bubble.size.x-42),pos.y+bubble.size.y-1).round()

func focus_chat():
	if collapsed:
		collapsed=false
		body.show()
		fold.text='−'
		_layout_chat()
	input.grab_focus()

func set_mobile(area):
	if mobile_area==area:return
	mobile_area=area
	_layout_chat()

func set_compact(enabled):
	if enabled==compact: return
	if enabled:
		full_collapsed=collapsed
		collapsed=false
	else: collapsed=full_collapsed
	compact=enabled
	body.visible=not collapsed
	fold.text='+' if collapsed else '−'
	_layout_chat()

func _layout_chat():
	if mobile_area.has_area():
		chat_panel.visible=not collapsed
		var width=minf(620,mobile_area.size.x*0.65)
		chat_panel.position=mobile_area.position+Vector2(14,100)
		chat_panel.custom_minimum_size=Vector2(width,0)
		history.custom_minimum_size=Vector2(width-28,minf(165,mobile_area.size.y*0.26))
		delivery.custom_minimum_size.x=width-28
		delivery.max_lines_visible=2
		input.custom_minimum_size.y=54
		send.custom_minimum_size.y=54
		bubble.custom_minimum_size.x=300
		bubble_text.custom_minimum_size.x=272
		chat_panel.reset_size()
		return
	chat_panel.position=Vector2(12,582 if collapsed else 410) if compact else Vector2(28,478)
	chat_panel.custom_minimum_size=Vector2(456 if compact else 405,0)
	history.custom_minimum_size=Vector2(426 if compact else 375,80 if compact else 174)
	delivery.custom_minimum_size.x=426 if compact else 375
	delivery.max_lines_visible=2 if compact else -1
	bubble.custom_minimum_size.x=300 if compact else 330
	bubble_text.custom_minimum_size.x=272 if compact else 302
	chat_panel.reset_size()

func _process(delta):
	bubble_seconds=maxf(0,bubble_seconds-delta)
