extends RefCounted
# Artist-authored CC0 assets obtained from the creators' itch.io free downloads.
var scenes := {}
var parts := {}
var leaf_materials := {}
var wind_shader: Shader

func _init():
	wind_shader=Shader.new()
	wind_shader.code='''shader_type spatial;
render_mode cull_disabled;
uniform sampler2D foliage : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 world_pos;
void vertex(){
 world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 float weight=clamp(VERTEX.y*0.18,0.0,1.0);
 VERTEX.x+=sin(TIME*1.25+world_pos.x*0.35+world_pos.z*0.25)*0.10*weight;
}
void fragment(){
 vec4 paint=texture(foliage,UV);
 ALBEDO=paint.rgb;
 ALPHA=paint.a;
 ALPHA_SCISSOR_THRESHOLD=0.45;
 ROUGHNESS=0.95;
}
'''

func scene(pack,name):
	var key=pack+'/'+name
	if not scenes.has(key): scenes[key]=load('res://assets/quaternius/'+key+'.gltf')
	return scenes[key]

func place(parent,pack,name,position,rotation_y=0.0,size=1.0):
	var node=scene(pack,name).instantiate()
	parent.add_child(node)
	node.position=position
	node.rotation.y=rotation_y
	node.scale=Vector3.ONE*size
	return node

func _parts(node, transform, output):
	var current=transform*node.transform
	if node is MeshInstance3D:
		# Keep each original textured surface and its correct node transform.
		for i in range(node.mesh.get_surface_count()):
			var arrays=node.mesh.surface_get_arrays(i)
			var mesh=ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			var material=node.get_active_material(i)
			if material is BaseMaterial3D and ('leaves' in material.resource_name.to_lower() or 'grass' in material.resource_name.to_lower()):
				var id=material.get_instance_id()
				if not leaf_materials.has(id):
					var wind=ShaderMaterial.new()
					wind.shader=wind_shader
					wind.set_shader_parameter('foliage',material.albedo_texture)
					leaf_materials[id]=wind
				material=leaf_materials[id]
			mesh.surface_set_material(0,material)
			output.append({'mesh':mesh,'transform':current})
	for child in node.get_children():
		if child is Node3D: _parts(child,current,output)

func scatter(parent,pack,name,transforms):
	if transforms.is_empty(): return
	var key=pack+'/'+name
	if not parts.has(key):
		var source=scene(pack,name).instantiate()
		var output=[]
		_parts(source,Transform3D.IDENTITY,output)
		parts[key]=output
		source.free()
	for part in parts[key]:
		var multi=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=part.mesh
		multi.instance_count=transforms.size()
		for i in range(transforms.size()): multi.set_instance_transform(i,transforms[i]*part.transform)
		var instance=MultiMeshInstance3D.new()
		instance.multimesh=multi
		instance.visibility_range_end=120
		instance.visibility_range_end_margin=15
		parent.add_child(instance)

func cottage(parent,position,variant=0):
	var building=Node3D.new()
	parent.add_child(building)
	building.position=position
	for x in [-2,0,2]:
		place(building,'village','Wall_Plaster_Door_Round' if x==0 else 'Wall_Plaster_Window_Wide_Round',Vector3(x,0,3))
		place(building,'village','Wall_Plaster_Straight',Vector3(x,0,-3),PI)
		for z in [-2,0,2]:
			if x==0: continue
			place(building,'village','Wall_Plaster_Window_Wide_Round' if z==0 else 'Wall_Plaster_Straight',Vector3(-3 if x<0 else 3,0,z),-PI/2 if x<0 else PI/2)
	for x in [-2,0,2]:
		for z in [-2,0,2]: place(building,'village','Floor_WoodDark',Vector3(x,0.04,z))
	place(building,'village','Door_1_Round',Vector3(-0.55,0,3.03))
	place(building,'village','DoorFrame_Round_Brick',Vector3(0,0,3.04))
	place(building,'village','Roof_RoundTiles_6x6',Vector3(0,3,0))
	place(building,'village','Roof_Front_Brick6',Vector3(0,3,3))
	place(building,'village','Roof_Front_Brick6',Vector3(0,3,-3),PI)
	for x in [-2,2]:
		place(building,'village','Window_Wide_Round1',Vector3(x,0,3.04))
		place(building,'village','WindowShutters_Wide_Round_Open',Vector3(x,0,3.08))
	place(building,'props','Lantern_Wall',Vector3(1.0,2.4,3.25))
	place(building,'props','Barrel',Vector3(3.7,0,1.5),0,0.9)
	place(building,'props','Crate_Wooden',Vector3(-3.7,0,1.4),0.2,0.9)
	if variant==1: place(building,'props','FarmCrate_Carrot',Vector3(-3.5,0,3.5),0,0.9)
	if variant==2: place(building,'props','Stall_Cart_Empty',Vector3(4.5,0,0.5),PI/2,0.8)
	var body=StaticBody3D.new()
	var collision=CollisionShape3D.new()
	var box=BoxShape3D.new()
	box.size=Vector3(6.8,7.8,6.8)
	collision.shape=box
	collision.position.y=3.9
	body.add_child(collision)
	building.add_child(body)
	return building
