extends RefCounted

static func _mat(color):
	var material=StandardMaterial3D.new()
	material.albedo_color=color
	material.roughness=0.85
	return material

static func _sphere(parent,pos,scale_value,color):
	var mesh := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.height = 1
	sphere.radius = 0.5
	sphere.radial_segments = 24
	sphere.rings = 12
	mesh.mesh = sphere
	mesh.position = pos
	mesh.scale = scale_value
	mesh.material_override = _mat(color)
	parent.add_child(mesh)
	return mesh

static func signature(state):
	var parts=[]
	for key in ['color','accent','shape','eyes','marking','hat','accessory']: parts.append(str(state.get(key,'')))
	return '|'.join(parts)

static func build(state):
	var root=Node3D.new()
	var dot=Node3D.new()
	root.add_child(dot)
	var shapes={'round':Vector3.ONE,'bean':Vector3(0.88,1.18,0.9),'squish':Vector3(1.18,0.82,1.05)}
	dot.scale=shapes.get(state.get('shape','round'),Vector3.ONE)
	var eyes=[]
	var dot_color=Color(state.get("color","#a6d9bd"))
	var accent=Color(state.get("accent","#edb2b5"))
	var dot_hat=state.get("hat","bare")
	var dot_accessory=state.get("accessory","none")
	_sphere(dot,Vector3(0,0,0),Vector3(0.24,0.27,0.22),dot_color)
	var face := Node3D.new()
	face.rotation.y = 0.5
	dot.add_child(face)
	for x in [-0.044,0.044]:
		eyes.append(_sphere(face,Vector3(x,0.025,0.100),Vector3(0.019,0.032,0.014),Color('#28333e')))
		eyes.append(_sphere(face,Vector3(x-0.003,0.033,0.107),Vector3(0.006,0.008,0.004),Color.WHITE))
		_sphere(face,Vector3(x*1.5,-0.012,0.09),Vector3(0.032,0.016,0.014),accent)
	if state.get('eyes','round')=='sleepy':
		for eye in eyes: eye.scale.y*=0.45
	if state.get('eyes','round')=='sparkle':
		for x in [-0.044,0.044]: _sphere(face,Vector3(x+0.005,0.020,0.108),Vector3(0.006,0.007,0.003),Color.WHITE)
	_sphere(face,Vector3(0,-0.02,0.108),Vector3(0.017,0.010,0.010),Color('#695b68'))
	var marking=state.get('marking','plain')
	if marking=='tummy': _sphere(face,Vector3(0,-0.063,0.086),Vector3(0.095,0.065,0.025),accent)
	if marking=='freckles':
		for x in [-0.077,-0.061,0.061,0.077]: _sphere(face,Vector3(x,-0.001,0.105),Vector3(0.007,0.006,0.006),accent.darkened(0.25))
	if marking=='star':
		var star=MeshInstance3D.new()
		var surface=SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(10):
			var a=Vector2.from_angle(-PI/2+i*TAU/10)*(0.027 if i%2==0 else 0.012)
			var b=Vector2.from_angle(-PI/2+(i+1)*TAU/10)*(0.027 if (i+1)%2==0 else 0.012)
			surface.add_vertex(Vector3.ZERO)
			surface.add_vertex(Vector3(a.x,a.y,0))
			surface.add_vertex(Vector3(b.x,b.y,0))
		surface.generate_normals()
		star.mesh=surface.commit()
		star.position=Vector3(0,0.074,0.095)
		star.material_override=_mat(accent)
		star.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
		face.add_child(star)
	if dot_hat=='tuft':
		for i in range(3):
			var tuft=_sphere(dot,Vector3((i-1)*0.027,0.135,0),Vector3(0.04,0.095,0.035),accent)
			tuft.rotation.z=(i-1)*-0.45
	if dot_hat=='ribbon':
		for x in [-0.04,0.04]: _sphere(dot,Vector3(x,0.135,0.01),Vector3(0.09,0.055,0.04),accent)
	if dot_hat == 'leaf':
		for i in range(5):
			var leaf = _sphere(dot,Vector3((i-2)*0.035,0.13,0),Vector3(0.035,0.085,0.03),Color('#8db36c'))
			leaf.rotation.z = (i-2)*-0.4
	if dot_hat == 'wizard':
		var hat := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.004
		cone.bottom_radius = 0.11
		cone.height = 0.18
		hat.mesh = cone
		hat.position.y = 0.20
		hat.material_override = _mat(Color('#9f8ac7'))
		dot.add_child(hat)
		_sphere(dot,Vector3(0,0.12,0),Vector3(0.29,0.025,0.24),Color('#9f8ac7'))
	if dot_hat == 'bow':
		for x in [-0.04,0.04]: _sphere(dot,Vector3(x,0.135,0.01),Vector3(0.09,0.055,0.04),Color('#df9eaf'))
	if dot_accessory == 'scarf':
		_sphere(dot,Vector3(0,-0.052,0),Vector3(0.26,0.044,0.22),Color('#dcad7d'))
		_sphere(face,Vector3(0.065,-0.10,0.09),Vector3(0.045,0.12,0.02),Color('#dcad7d'))
	if dot_accessory == 'glasses':
		for x in [-0.044,0.044]:
			var glasses := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.028
			torus.outer_radius = 0.034
			glasses.mesh = torus
			glasses.rotation.x = PI/2
			glasses.position = Vector3(x,0.025,0.11)
			glasses.material_override = _mat(Color('#514758'))
			face.add_child(glasses)

	var hands=[]
	for x in [-0.125,0.125]:hands.append(_sphere(dot,Vector3(x,-0.035,0.035),Vector3(0.05,0.065,0.05),dot_color))
	for hand in hands:hand.hide()
	root.set_meta('hands',hands)
	var activity=preload('res://scripts/activity_visual.gd').new()
	root.add_child(activity)
	root.set_meta('activity_visual',activity)
	root.set_meta("eyes",eyes)
	root.set_meta("eye_heights",eyes.map(func(eye): return eye.scale.y))
	return root
