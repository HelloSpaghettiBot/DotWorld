extends Control
# A compact view of the running world: no second pet, save, or simulation.
signal action_requested(action: String)
var name_label: Label
var status: Label
var needs: Label
var pin: Button

func _button(text, action, parent):
	var button=Button.new()
	button.text=text
	button.custom_minimum_size.y=32
	button.pressed.connect(func(): action_requested.emit(action))
	parent.add_child(button)
	return button

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	var panel=PanelContainer.new()
	panel.position=Vector2(12,12)
	panel.custom_minimum_size=Vector2(456,0)
	var style=StyleBoxFlat.new()
	style.bg_color=Color(0.12,0.11,0.20,0.82)
	style.border_color=Color('#bca3c5')
	style.set_border_width_all(1)
	style.set_corner_radius_all(16)
	style.content_margin_left=12
	style.content_margin_right=12
	style.content_margin_top=10
	style.content_margin_bottom=10
	panel.add_theme_stylebox_override('panel',style)
	add_child(panel)
	var column=VBoxContainer.new()
	panel.add_child(column)
	var header=HBoxContainer.new()
	column.add_child(header)
	name_label=Label.new()
	name_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_label.custom_minimum_size.x=140
	name_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	header.add_child(name_label)
	pin=_button('Pin', 'pin', header)
	pin.tooltip_text='Keep the widget above other windows'
	_button('World ↗', 'expand', header)
	_button('Hide', 'hide', header)
	status=Label.new()
	status.custom_minimum_size.x=430
	status.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	status.add_theme_font_size_override('font_size',14)
	column.add_child(status)
	needs=Label.new()
	needs.add_theme_font_size_override('font_size',13)
	column.add_child(needs)
	var actions=HBoxContainer.new()
	column.add_child(actions)
	for entry in [['Home / outside','outside'],['Feed','feed'],['Rest','rest'],['Dress up','wardrobe']]:
		var button=_button(entry[0],entry[1],actions)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var care=Button.new()
	care.text='♥'
	care.tooltip_text='Play with your Dot'
	care.position=Vector2(418,350)
	care.custom_minimum_size=Vector2(48,42)
	care.pressed.connect(func(): action_requested.emit('play'))
	add_child(care)

func refresh(main):
	name_label.text=main.state.name+' · Lv '+str(main.Local.level(main.state))
	status.text=main.toast_label.text if main.toast_time>0 and not main.toast_label.text.is_empty() else main.status_label.text
	needs.text='Food '+str(int(main.state.food))+'   Joy '+str(int(main.state.joy))+'   Energy '+str(int(main.state.energy))+'   ·   '+str(int(main.state.coins))+' petals'
	pin.text='Pinned' if main.widget_pinned else 'Pin'
