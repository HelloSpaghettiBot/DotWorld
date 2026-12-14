extends HBoxContainer
signal chosen(action: String, args: Dictionary)
const Avatar=preload('res://scripts/avatar.gd')
var avatar: Node3D
var elapsed := 0.0

func choice_button(text, callback, selected=false, tint=Color('#e7d8ec')):
	var button=Button.new()
	button.text=text
	button.custom_minimum_size=Vector2(70,35)
	button.add_theme_color_override('font_color',Color('#55445e'))
	var style=StyleBoxFlat.new()
	style.bg_color=tint
	style.border_color=Color('#9b76ab') if selected else Color('#cfbbcf')
	style.set_border_width_all(3 if selected else 1)
	style.set_corner_radius_all(9)
	style.content_margin_left=8
	style.content_margin_right=8
	button.add_theme_stylebox_override('normal',style)
	button.add_theme_stylebox_override('hover',style)
	button.pressed.connect(callback)
	return button

func caption(text):
	var label=Label.new()
	label.text=text
	label.add_theme_color_override('font_color',Color('#78617c'))
	label.add_theme_font_size_override('font_size',14)
	return label

func populate(state):
	add_theme_constant_override('separation',20)
	var preview=SubViewportContainer.new()
	preview.custom_minimum_size=Vector2(300,420)
	preview.stretch=true
	add_child(preview)
	var viewport=SubViewport.new()
	viewport.size=Vector2i(300,420)
	viewport.own_world_3d=true
	viewport.world_3d=World3D.new()
	preview.add_child(viewport)
	var stage=Node3D.new()
	viewport.add_child(stage)
	var environment=WorldEnvironment.new()
	environment.environment=Environment.new()
	environment.environment.background_mode=Environment.BG_COLOR
	environment.environment.background_color=Color('#e7d5df')
	environment.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color=Color('#fff2ed')
	environment.environment.ambient_light_energy=0.8
	stage.add_child(environment)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-35,-25,0)
	light.light_energy=0.65
	stage.add_child(light)
	avatar=Avatar.build(state)
	stage.add_child(avatar)
	var plinth=MeshInstance3D.new()
	var cylinder=CylinderMesh.new()
	cylinder.top_radius=0.21
	cylinder.bottom_radius=0.23
	cylinder.height=0.035
	plinth.mesh=cylinder
	plinth.position.y=-0.15
	plinth.material_override=Avatar._mat(Color('#c4a5c8'))
	stage.add_child(plinth)
	var camera=Camera3D.new()
	camera.position=Vector3(0.42,0.22,0.75)
	camera.fov=34
	stage.add_child(camera)
	camera.look_at(Vector3(0,0.045,0))
	var controls=VBoxContainer.new()
	controls.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	controls.add_theme_constant_override('separation',7)
	add_child(controls)
	controls.add_child(caption('YOUR DOT · STARTER CHOICES ARE FREE'))
	var name_row=HBoxContainer.new()
	controls.add_child(name_row)
	var name_input=LineEdit.new()
	name_input.text=state.name
	name_input.max_length=30
	name_input.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	name_input.add_theme_color_override('font_color',Color('#55445e'))
	var input_style=StyleBoxFlat.new()
	input_style.bg_color=Color('#fff8eb')
	input_style.border_color=Color('#c5adc9')
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(7)
	name_input.add_theme_stylebox_override('normal',input_style)
	name_input.add_theme_stylebox_override('focus',input_style)
	name_input.text_submitted.connect(func(text): chosen.emit('profile',{'name':text}))
	name_row.add_child(name_input)
	name_row.add_child(choice_button('Name',func(): chosen.emit('profile',{'name':name_input.text})))
	for field in ['color','accent']:
		controls.add_child(caption('Body color' if field=='color' else 'Blush & adornment color'))
		var swatches=HBoxContainer.new()
		controls.add_child(swatches)
		for value in ['#a6d9bd','#eab5ca','#aebce8','#efcc85','#c6ace3','#e5c8a3']:
			var key=field
			var color=value
			var button=choice_button('●',func(): chosen.emit('profile',{key:color}),state.get(key,'')==color,Color(color))
			button.custom_minimum_size=Vector2(48,30)
			swatches.add_child(button)
	var groups={'shape':['round','bean','squish'],'eyes':['round','sparkle','sleepy'],'marking':['plain','freckles','star','tummy']}
	for field in groups:
		controls.add_child(caption(field.capitalize()))
		var row=HBoxContainer.new()
		controls.add_child(row)
		for value in groups[field]:
			var key=field
			var option=value
			row.add_child(choice_button(option.capitalize(),func(): chosen.emit('profile',{key:option}),state.get(field,groups[field][0])==option))
	controls.add_child(caption('Free starter adornment'))
	var hats=HBoxContainer.new()
	controls.add_child(hats)
	for value in ['bare','tuft','ribbon']:
		var hat=value
		hats.add_child(choice_button('None' if hat=='bare' else hat.capitalize(),func(): chosen.emit('equip',{'item':hat}),state.hat==hat))
	controls.add_child(caption('Changes save immediately and follow Dot into the world.'))

func _process(delta):
	elapsed+=delta
	if is_instance_valid(avatar):
		avatar.rotation.y=sin(elapsed*0.6)*0.28
		avatar.position.y=sin(elapsed*2.6)*0.005
