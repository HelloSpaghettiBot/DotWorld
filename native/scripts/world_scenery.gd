extends Node3D
const Art=preload('res://scripts/world_art.gd')
const CHUNK=32
const Chapter=preload('res://scripts/world_chapter.gd')
var art=Art.new()
var noise=FastNoiseLite.new()
var ground_material: ShaderMaterial
var chunks := {}
var wanted: Array=[]
var current_chunk := Vector2i(99999,99999)
var navigation
var landmarks: Array=[]

func _init():
	noise.seed=52917
	noise.frequency=0.012
	noise.fractal_octaves=3

func river_x(z): return 62.0+sin(z*0.018)*12

func height_at(x,z):
	var radius=Vector2(x,z).length()
	var blend=smoothstep(24.0,48.0,radius)
	var hills=noise.get_noise_2d(x,z)*8.0
	hills+=48.0*exp(-Vector2(x-170,z+180).length_squared()/10000.0)
	hills+=37.0*exp(-Vector2(x+210,z+220).length_squared()/14000.0)
	var height=hills*blend
	var river=1.0-smoothstep(3.0,7.0,absf(x-river_x(z)))
	return lerpf(height,-2.4,river)

func floor_height(x,z):
	if absf(x-river_x(z))<7 and (absf(z)<1.1 or absf(z-80)<1.1 or absf(z+90)<1.1): return 0.14
	return height_at(x,z)

func road_distance(x,z):
	var curve=smoothstep(25.0,55.0,absf(x))*sin(x*0.025)*9
	var distance=minf(absf(x),absf(z-curve))
	var p=Vector2(x,z)
	for path in Chapter.TRAILS:
		for i in range(path.size()-1):distance=minf(distance,p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[i],path[i+1])))
	return distance

func _ready():
	var shader=Shader.new()
	shader.code='''shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grass_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_pos;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;}
void fragment(){
 vec2 p=world_pos.xz;
 float curve=smoothstep(25.0,55.0,abs(p.x))*sin(p.x*0.025)*9.0;
 float path=1.0-smoothstep(1.8,3.6,min(abs(p.x),abs(p.y-curve)));
 float plaza=1.0-smoothstep(5.0,7.5,length(p));
 vec3 grass=texture(grass_map,p/5.0).rgb;
 vec3 dirt=texture(dirt_map,p/4.0).rgb;
 vec3 stone=texture(stone_map,p/3.0).rgb;
 float variation=0.94+0.06*sin(p.x*0.06)*sin(p.y*0.075);
 ALBEDO=mix(mix(grass*variation,dirt,path),stone,plaza);
 ROUGHNESS=0.94;
}
'''
	ground_material=ShaderMaterial.new()
	ground_material.shader=shader
	ground_material.set_shader_parameter('grass_map',load('res://assets/terrain/Grass_01.png'))
	ground_material.set_shader_parameter('dirt_map',load('res://assets/terrain/Dirt_01.png'))
	ground_material.set_shader_parameter('stone_map',load('res://assets/terrain/Stone_02.png'))
	# A distant terrain mesh keeps hills and a skyline beyond the streamed detail.
	_terrain(self,-640,-640,1280,16,-0.7)
	_build_village()
	_build_river()
	_build_trails()
	stream_at(Vector3(0,0,4))

func _terrain(parent,ox,oz,size,step,offset=0.0):
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(0,size,step):
		for z in range(0,size,step):
			for d in [Vector2(0,0),Vector2(step,0),Vector2(0,step),Vector2(step,0),Vector2(step,step),Vector2(0,step)]:
				var wx=ox+x+d.x
				var wz=oz+z+d.y
				var normal=Vector3(height_at(wx-0.3,wz)-height_at(wx+0.3,wz),0.6,height_at(wx,wz-0.3)-height_at(wx,wz+0.3)).normalized()
				surface.set_normal(normal)
				surface.set_uv(Vector2(wx,wz)*0.2)
				surface.add_vertex(Vector3(wx,height_at(wx,wz)+offset,wz))
	var mesh=MeshInstance3D.new()
	mesh.mesh=surface.commit()
	mesh.material_override=ground_material
	parent.add_child(mesh)

func _build_village():
	art.cottage(self,Vector3(0,0,-12),0)
	art.cottage(self,Vector3(-12,0,-16),1)
	art.cottage(self,Vector3(12,0,-15),2)
	art.place(self,'props','Stall_Empty',Vector3(10,0,3),PI/2)
	art.place(self,'props','FarmCrate_Apple',Vector3(9,0,2.5))
	art.place(self,'props','FarmCrate_Carrot',Vector3(10.5,0,2.8))
	art.place(self,'props','Workbench_Drawers',Vector3(-10,0,1),PI/2)
	art.place(self,'props','Anvil_Log',Vector3(-8,0,1))
	art.place(self,'props','Bench',Vector3(-4,0,4))
	art.place(self,'props','Bench',Vector3(4,0,4))
	art.place(self,'props','Cabinet',Vector3(-7,0,6))
	art.place(self,'props','Chest_Wood',Vector3(8,0,7))
	for pos in [Vector3(-6,0,-8),Vector3(7,0,-8),Vector3(-6,0,7),Vector3(7,0,8)]:
		art.place(self,'props','Torch_Metal',pos,0,1.3)
		var glow=OmniLight3D.new()
		glow.position=pos+Vector3(0,1.5,0)
		glow.light_color=Color('#ffc77d')
		glow.light_energy=0.7
		glow.omni_range=5
		add_child(glow)
	for x in range(-17,19,3):
		if abs(x)<6: continue
		art.place(self,'village','Prop_WoodenFence_Single',Vector3(x,0,-23))
	for pos in [Vector3(-15,0,6),Vector3(15,0,-5),Vector3(-9,0,-21),Vector3(9,0,-20)]:
		art.place(self,'nature','Bush_Common_Flowers',pos,0,0.7)
	# Authored destinations on the same terrain, reached along long roads.
	for spec in [[Vector3(-90,0,-70),'Westwind Cottages'],[Vector3(94,0,46),'Riverbend Camp'],[Vector3(0,0,-145),'Northwatch Lodge']]:
		var pos=spec[0]
		pos.y=height_at(pos.x,pos.z)
		art.cottage(self,pos,1)
		art.place(self,'props','Chest_Wood',pos+Vector3(4,0,4))
		art.place(self,'props','Barrel',pos+Vector3(-4,0,3))
		landmarks.append({'name':spec[1],'position':pos})
		if navigation!=null: navigation.add_obstacle(Rect2(pos.x-3.7,pos.z-3.7,7.4,7.4))

func _build_river():
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in range(-600,600,4):
		for d in [Vector2(-4,z),Vector2(4,z),Vector2(-4,z+4),Vector2(4,z),Vector2(4,z+4),Vector2(-4,z+4)]:
			surface.set_normal(Vector3.UP)
			surface.set_uv(Vector2(d.x,d.y)*0.1)
			surface.add_vertex(Vector3(river_x(d.y)+d.x,-0.55,d.y))
	var water=MeshInstance3D.new()
	water.mesh=surface.commit()
	var shader=Shader.new()
	shader.code='''shader_type spatial; render_mode cull_disabled;
uniform sampler2D painted_water : source_color, filter_linear_mipmap, repeat_enable;
void fragment(){vec3 tint=texture(painted_water,UV+vec2(TIME*0.009,TIME*0.016)).rgb; ALBEDO=mix(tint,vec3(0.15,0.39,0.44),0.45); ROUGHNESS=0.23; METALLIC=0.18;}
'''
	var material=ShaderMaterial.new()
	material.shader=shader
	material.set_shader_parameter('painted_water',load('res://assets/terrain/Water_01.png'))
	water.material_override=material
	add_child(water)
	for z in [0,80,-90]:
		for x in range(-6,7,2):
			art.place(self,'village','Floor_WoodDark',Vector3(river_x(z)+x,0.1,z))

func stream_at(position):
	var center=Vector2i(floori(position.x/CHUNK),floori(position.z/CHUNK))
	if center==current_chunk: return
	current_chunk=center
	wanted.clear()
	for x in range(center.x-3,center.x+4):
		for z in range(center.y-3,center.y+4):
			var key=Vector2i(x,z)
			if not chunks.has(key): wanted.append(key)
	wanted.sort_custom(func(a,b): return (a-center).length_squared()<(b-center).length_squared())
	for key in chunks.keys():
		if absi(key.x-center.x)>4 or absi(key.y-center.y)>4:
			chunks[key].queue_free()
			chunks.erase(key)

func _process(_delta):
	if not wanted.is_empty(): _build_chunk(wanted.pop_front())

func _build_chunk(key):
	var chunk=Node3D.new()
	add_child(chunk)
	chunks[key]=chunk
	_terrain(chunk,key.x*CHUNK,key.y*CHUNK,CHUNK,2)
	var rng=RandomNumberGenerator.new()
	rng.seed=absi(hash(str(key.x)+':'+str(key.y)+':52917'))
	var batches={}
	for i in range(65):
		var x=key.x*CHUNK+rng.randf_range(0,CHUNK)
		var z=key.y*CHUNK+rng.randf_range(0,CHUNK)
		if Vector2(x,z).length()<27 or road_distance(x,z)<4 or absf(x-river_x(z))<8 or _near_site(Vector2(x,z)): continue
		var height=height_at(x,z)
		var tree=i<18
		var model=['CommonTree_1','CommonTree_3','Pine_2'][i%3] if tree else ['Fern_1','Grass_Common_Short','Bush_Common_Flowers','Flower_3_Group'][i%4]
		var scale=rng.randf_range(0.65,1.2) if tree else rng.randf_range(0.6,1.1)
		var transform=Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*scale),Vector3(x,height,z))
		if not batches.has(model): batches[model]=[]
		batches[model].append(transform)
		if tree:
			if navigation!=null: navigation.add_obstacle(Rect2(x-0.7,z-0.7,1.4,1.4))
			var trunk=StaticBody3D.new()
			var collider=CollisionShape3D.new()
			var cylinder=CylinderShape3D.new()
			cylinder.radius=0.42*scale
			cylinder.height=3.6*scale
			collider.shape=cylinder
			collider.position=Vector3(x,height+cylinder.height/2,z)
			trunk.add_child(collider)
			chunk.add_child(trunk)
	for model in batches: art.scatter(chunk,'nature',model,batches[model])


func _near_site(p):
	for spec in Chapter.SITES:
		if p.distance_to(Chapter.point(spec))<25:return true
	return false

func _build_trails():
	var surface=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for path in Chapter.TRAILS:
		for i in range(path.size()-1):
			var a=path[i]
			var b=path[i+1]
			var steps=ceili(a.distance_to(b)/2.0)
			var side=(b-a).normalized().orthogonal()*1.8
			for j in range(steps):
				var p=a.lerp(b,float(j)/steps)
				var q=a.lerp(b,float(j+1)/steps)
				for v in [p-side,p+side,q-side,p+side,q+side,q-side]:
					surface.set_normal(Vector3.UP)
					surface.set_uv(v/4.0)
					surface.add_vertex(Vector3(v.x,height_at(v.x,v.y)+0.045,v.y))
	var mesh=MeshInstance3D.new()
	mesh.mesh=surface.commit()
	var mat=StandardMaterial3D.new()
	mat.albedo_texture=load('res://assets/terrain/Dirt_01.png')
	mat.roughness=1
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mesh.material_override=mat
	add_child(mesh)
