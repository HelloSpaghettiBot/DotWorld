extends Node3D
var root: Node3D
var camera: Camera3D
func material(color):
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=0.9
	return m
func box(pos,size,color):
	var n=MeshInstance3D.new()
	var mesh=BoxMesh.new()
	mesh.size=size
	n.mesh=mesh
	n.position=pos
	n.material_override=material(color)
	root.add_child(n)
	return n
func ball(pos,size,color):
	var n=MeshInstance3D.new()
	var mesh=SphereMesh.new()
	mesh.radius=0.5
	mesh.height=1
	n.mesh=mesh
	n.scale=size
	n.position=pos
	n.material_override=material(color)
	root.add_child(n)
	return n
func populate(state):
	if is_instance_valid(root): root.queue_free()
	root=Node3D.new()
	add_child(root)
	var moon=state.world=='moon'
	for x in range(-8,9):
		for y in range(-7,8):
			var wx=int(state.x)+x
			var wy=int(state.y)+y
			var random=absi(hash(str(wx)+':'+str(wy)))
			var path=wx%7==0 or wy%9==0
			var tint=Color('#abc2d8') if moon else Color('#b3ce89')
			if path: tint=Color('#dcd1ad')
			var h=(random%3)*0.015
			box(Vector3(x*0.32,-0.12+h,y*0.32),Vector3(0.318,0.18,0.318),tint)
			if not path and (x!=0 or y!=0) and random%10==0:
				box(Vector3(x*0.32,0.10,y*0.32),Vector3(0.035,0.3,0.035),Color('#aa8770'))
				ball(Vector3(x*0.32,0.3,y*0.32),Vector3(0.25,0.4,0.25),Color('#8d9ac4') if moon else Color('#779f78'))
			elif not path and random%13==0:
				ball(Vector3(x*0.32,0.07,y*0.32),Vector3(0.08,0.10,0.08),Color('#e4a5b9'))
	var avatar=preload('res://scripts/avatar.gd').build(state)
	avatar.position=Vector3(0,0.14,0)
	root.add_child(avatar)
	var light=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-45,-25,0)
	light.light_color=Color('#fff0d8')
	root.add_child(light)
	camera=Camera3D.new()
	camera.position=Vector3(2.7,2.7,4.4)
	camera.look_at_from_position(camera.position,Vector3.ZERO)
	camera.fov=42
	root.add_child(camera)
	camera.make_current()
