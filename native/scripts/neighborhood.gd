extends Node3D
signal chosen(destination: String)
signal neighbor_met(id: String)
signal navigation_finished(success: bool)
const Scenery=preload('res://scripts/world_scenery.gd')
const Avatar=preload('res://scripts/avatar.gd')
var chapter_visual
var navigation=preload('res://scripts/world_navigation.gd').new()
var scenery
var camera: Camera3D
var dot: Node3D
var avatar: Node3D
var markers: Array=[]
var prompt: Label3D
var active := false
var interactive := true
var elapsed := 0.0
var nearby := ''
var appearance_key := ''
var route=PackedVector2Array()
var destination_marker: MeshInstance3D
var pending_interaction := ''
var movement_source := 'Idle'
var autonomy_enabled := true
var idle_time := 10.0
var manual_pause := 0.0
var play_style := 'curious'
var destination := Vector2.ZERO
var camera_focus := Vector3.ZERO
var camera_yaw := 0.2
var camera_pitch := 0.27
var camera_distance := 13.0
var compact_view=false
var orbiting := false
var jump_speed := 0.0
var jump_height := 0.0
var districts: Node3D
var district_key := ''
var task_activity := {'mode':'exploring','category':'exploration','summary':'Exploring Homegrove'}
var task_key := ''
var activity_routed := false
var exploration_stops: Array=[]
var exploration_wait := 0.0
var rng=RandomNumberGenerator.new()
const STATIONS={'research':Vector2(-10,12.2),'development':Vector2(9,12.2),'communication':Vector2(5,15),'general':Vector2(-4,6),'exploration':Vector2(0,22)}

func words(text,pos,size=38,range_limit=22.0):
 var label=Label3D.new()
 label.text=text
 label.position=pos
 label.font_size=size
 label.pixel_size=0.007
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.outline_size=8
 label.outline_modulate=Color('#403848')
 label.visibility_range_end=range_limit
 add_child(label)
 return label

func _ready():
 scenery=Scenery.new()
 scenery.navigation=navigation
 add_child(scenery)
 words('Homegrove',Vector3(0,8,-12),55,50)
 markers.append({'id':'home','pos':Vector3(0,0,-6.7),'label':'Enter your home'})
 markers.append({'id':'wardrobe','pos':Vector3(-7,0,8),'label':'Customize your Dot'})
 markers.append({'id':'bench','pos':Vector3(4,0,5.7),'label':'Rest on the bench'})
 _work_stations()
 _well()
 var catalog=JSON.parse_string(FileAccess.get_file_as_string('res://assets/catalog.json'))
 var positions=[Vector3(25,0,10),Vector3(-18,0,-4),Vector3(-24,0,-32),Vector3(20,0,-15),Vector3(35,0,-35),Vector3(-15,0,14),Vector3(16,0,15)]
 for i in range(catalog.worlds.size()):
  var world=catalog.worlds[i]
  var pos=positions[i]
  pos.y=scenery.height_at(pos.x,pos.z)
  scenery.art.place(self,'village','Wall_Arch',pos)
  var portal=MeshInstance3D.new()
  var quad=QuadMesh.new()
  quad.size=Vector2(1.6,2.5)
  portal.mesh=quad
  portal.position=pos+Vector3(0,1.35,0.025)
  var shader=Shader.new()
  shader.code='''shader_type spatial; render_mode unshaded,cull_disabled,blend_add;
uniform vec4 glow_color : source_color=vec4(0.4,0.8,0.7,1.0);
void fragment(){vec2 p=UV-vec2(0.5);float r=length(p);float swirl=sin(r*25.0-atan(p.y,p.x)*3.0-TIME*2.0)*0.18+0.6;float edge=1.0-smoothstep(0.35,0.55,r);ALBEDO=glow_color.rgb*swirl;ALPHA=edge*0.7;}
'''
  var material=ShaderMaterial.new()
  material.shader=shader
  material.set_shader_parameter('glow_color',Color(world.color))
  portal.material_override=material
  add_child(portal)
  words(world.name,pos+Vector3(0,3.7,0),37,22)
  var gate=words('',pos+Vector3(0,3.25,0),27,18)
  markers.append({'id':world.id,'pos':pos+Vector3(0,0,1.0),'label':'Enter '+world.name,'gate':gate,'world':world})
 for i in range(18):
  var pos=Vector3(32+sin(i*1.9)*13,0,12+i*6)
  if absf(pos.x-scenery.river_x(pos.z))<8:continue
  pos.y=scenery.height_at(pos.x,pos.z)
  scenery.art.place(self,'nature','Bush_Common_Flowers' if i%2==0 else 'Flower_3_Group',pos,0,0.85)
  markers.append({'id':'gather:'+str(roundi(pos.x))+':'+str(roundi(pos.z)),'pos':pos,'label':'Gather trail ingredients'})
 var neighbors=[['pippa','Pippa',Vector3(-8,0,-7),'#b2d09f','leaf'],['mallow','Mallow',Vector3(9,0,-7),'#ecc2ac','ribbon'],['nori','Nori',Vector3(-4,0,5),'#b3cfe2','wizard']]
 for n in neighbors:
  var friend=Avatar.build({'color':n[3],'hat':n[4],'accent':'#edba7a'})
  friend.position=n[2]+Vector3(0,0.4,0)
  friend.scale=Vector3.ONE*3
  add_child(friend)
  words(n[1]+' · NPC',n[2]+Vector3(0,1.4,0),33,15)
  markers.append({'id':'npc:'+n[0],'pos':n[2]+Vector3(0,0,1),'label':'Meet '+n[1]})
 dot=Node3D.new()
 dot.position=Vector3(0,0,5)
 add_child(dot)
 prompt=words('',Vector3.ZERO,33,20)
 destination_marker=MeshInstance3D.new()
 var ring=TorusMesh.new()
 ring.inner_radius=0.3
 ring.outer_radius=0.38
 destination_marker.mesh=ring
 var gold=StandardMaterial3D.new()
 gold.albedo_color=Color('#eddc9c')
 gold.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 destination_marker.material_override=gold
 destination_marker.hide()
 add_child(destination_marker)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-48,-35,0)
 sun.light_color=Color('#fff0d8')
 sun.light_energy=0.85
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=95
 add_child(sun)
 camera=Camera3D.new()
 camera.fov=58
 camera.near=0.07
 camera.far=600
 add_child(camera)
 camera_focus=dot.position+Vector3(0,0.7,0)
 _camera(1)
 chapter_visual=preload('res://scripts/chapter_visual.gd').new()
 add_child(chapter_visual)
 chapter_visual.build(self)
 districts=Node3D.new()
 add_child(districts)

func _work_stations():
 for spec in [[Vector3(-10,0,10),'research','Study nook'],[Vector3(9,0,10),'development','Maker desk'],[Vector3(5,0,13),'communication','Writing table']]:
  var pos=spec[0]
  scenery.art.place(self,'props','Table_Large' if spec[1]!='development' else 'Workbench',pos,0,0.65)
  scenery.art.place(self,'props','Book_Stack_1' if spec[1]=='research' else ('Scroll_1' if spec[1]=='communication' else 'Chest_Wood'),pos+Vector3(0,0.54,0),0,0.55 if spec[1]!='development' else 0.3)
  navigation.add_obstacle(Rect2(pos.x-0.9,pos.z-0.6,1.8,1.2))
  words(spec[2],pos+Vector3(0,1.6,0),28,14)
 rng.randomize()

func set_task_activity(activity):
 task_activity=activity
 var key=str(activity.get('task_id',''))+':'+activity.mode+':'+activity.category
 if key!=task_key:
  task_key=key
  activity_routed=false
  if movement_source in ['Local exploring','Dot activity']:
   cancel_route()
 if is_instance_valid(avatar):avatar.get_meta('activity_visual').set_activity(activity)

func _choose_exploration():
 # A choice of trails and social stops, with bounded memory and no reward farming.
 var origin=Vector2(dot.position.x,dot.position.z)
 for attempt in range(12):
  var point=origin+Vector2.from_angle(rng.randf_range(0,TAU))*rng.randf_range(12,42)
  if origin.length()>110:point=origin.move_toward(Vector2.ZERO,25)
  if play_style=='social' and rng.randf()<0.55:point=[Vector2(-8,-5),Vector2(9,-5),Vector2(-4,7)].pick_random()
  if not navigation.walkable(point):continue
  var visited=false
  for stop in exploration_stops:
   if Vector2(float(stop.x),float(stop.z)).distance_to(point)<6:visited=true
  if visited and attempt<9:continue
  if walk_to(point,'Local exploring'):
   exploration_stops.append({'x':point.x,'z':point.y})
   if exploration_stops.size()>64:exploration_stops.pop_front()
   return true
 return false

func _well():
 for i in range(12):
  var angle=i*TAU/12
  scenery.art.place(self,'nature','Rock_Medium_2',Vector3(cos(angle)*1.25,0,sin(angle)*1.25),angle,0.32)
 var water=MeshInstance3D.new()
 var disk=CylinderMesh.new()
 disk.top_radius=1.05
 disk.bottom_radius=1.05
 disk.height=0.04
 water.mesh=disk
 water.position.y=0.2
 var material=StandardMaterial3D.new()
 material.albedo_color=Color('#63aab5')
 material.metallic=0.15
 material.roughness=0.2
 water.material_override=material
 add_child(water)
 scenery.art.place(self,'props','Bucket_Wooden_1',Vector3(1.4,0,0.3),0,0.8)

func update_gates(state):
 preload('res://scripts/world_chapter.gd').ensure(state)
 chapter_visual.refresh(state)
 play_style=state.get('play_style','curious')
 var key=Avatar.signature(state)
 if key!=appearance_key:
  appearance_key=key
  if is_instance_valid(avatar):avatar.queue_free()
  avatar=Avatar.build(state)
  avatar.position.y=0.46 if state.get('shape')=='bean' else (0.35 if state.get('shape')=='squish' else 0.4)
  avatar.scale=Vector3.ONE*3
  dot.add_child(avatar)
  avatar.get_meta('activity_visual').set_activity(task_activity)
 for marker in markers:
  if marker.id.begins_with('gather:'):
   var parts=marker.id.split(':')
   var discovery_key=state.world+':'+parts[1]+':'+parts[2]
   marker.label='Already gathered here' if state.discoveries.has(discovery_key) else 'Gather trail ingredients'
  if marker.has('gate'):
   var world=marker.world
   var level=1+int(sqrt(float(state.xp)/25.0))
   var locked=level<world.level or (world.has('achievement') and not state.achievements.has(world.achievement))
   marker.gate.text='Level '+str(int(world.level))+(' · First care badge' if world.has('achievement') and not state.achievements.has(world.achievement) else '') if locked else 'Open'
   marker.gate.modulate=Color('#efd0b4') if locked else Color('#c8f1d2')
 _update_districts(state.get('work_counts',{}))

func _update_districts(counts):
 if str(counts)==district_key:return
 district_key=str(counts)
 for child in districts.get_children():child.queue_free()
 for marker in markers.duplicate():
  if marker.id in ['library','workshop']:markers.erase(marker)
 for spec in [['research','Knowledge Library',Vector3(-18,0,27),'library'],['development','Maker Workshop',Vector3(18,0,28),'workshop']]:
  var progress=int(counts.get(spec[0],0))
  var pos=spec[2]
  pos.y=scenery.height_at(pos.x,pos.z)
  if progress>=2:
   scenery.art.cottage(districts,pos,2)
   markers.append({'id':spec[3],'pos':pos+Vector3(0,0,4.5),'label':'Review reported '+spec[0]+' work'})
   navigation.add_obstacle(Rect2(pos.x-3.7,pos.z-3.7,7.4,7.4))
  else:
   scenery.art.place(districts,'props','Workbench',pos)
   scenery.art.place(districts,'props','Crate_Wooden',pos+Vector3(1,0,2))
  var label=words(spec[1]+'\n'+('Unlocked' if progress>=2 else str(progress)+'/2 '+spec[0]+' tasks'),pos+Vector3(0,3,0),31,18)
  label.reparent(districts)

func restore_position(position):
 var point=Vector2(float(position.get('x',0)),float(position.get('z',5)))
 if navigation.walkable(point):dot.position=Vector3(point.x,scenery.height_at(point.x,point.y),point.y)
 camera_focus=dot.position+Vector3(0,0.7,0)

func walk_to(point,source='Player',interaction=''):
 if source=='Player':activity_routed=false
 var next=navigation.route(Vector2(dot.position.x,dot.position.z),point)
 if next.is_empty():return false
 if not route.is_empty():navigation_finished.emit(false)
 route=next
 destination=point
 pending_interaction=interaction
 movement_source=source
 manual_pause=30 if source=='Player' else manual_pause
 destination_marker.position=Vector3(point.x,scenery.height_at(point.x,point.y)+0.08,point.y)
 destination_marker.show()
 return true

func approach(id,activate=true,source='Player'):
 for marker in markers:
  if marker.id==id:return walk_to(Vector2(marker.pos.x,marker.pos.z),source,id if activate else '')
 return false

func cancel_route():
 if not route.is_empty():navigation_finished.emit(false)
 route=PackedVector2Array()
 pending_interaction=''
 destination_marker.hide()

func _camera(delta):
 camera_focus=camera_focus.lerp(dot.position+Vector3(0,0.7,0),minf(1,delta*6))
 camera.position=camera_focus+Vector3(sin(camera_yaw)*cos(camera_pitch),sin(camera_pitch),cos(camera_yaw)*cos(camera_pitch))*camera_distance*(0.6 if compact_view else 1.0)
 camera.position.y=maxf(camera.position.y,scenery.height_at(camera.position.x,camera.position.z)+1.2)
 var ray=PhysicsRayQueryParameters3D.create(camera_focus,camera.position)
 var obstruction=get_world_3d().direct_space_state.intersect_ray(ray)
 if not obstruction.is_empty():camera.position=obstruction.position+obstruction.normal*0.25
 if camera.position.distance_to(camera_focus)>0.1:camera.look_at(camera_focus)

func _process(delta):
 if not active:return
 elapsed+=delta
 manual_pause=maxf(0,manual_pause-delta)
 var focused=get_viewport().gui_get_focus_owner()
 var typing=focused is LineEdit or focused is TextEdit
 var move=Vector2.ZERO
 if not typing and interactive:
  var input=Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W))).normalized()
  input=(input+preload('res://scripts/touch_controls.gd').movement()).limit_length()
  move=Vector2(cos(camera_yaw),-sin(camera_yaw))*input.x+Vector2(sin(camera_yaw),cos(camera_yaw))*input.y
 if move.length()>0:
  cancel_route()
  manual_pause=30
  activity_routed=false
  movement_source='Player'
  var speed=7.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 4.5
  var next=Vector2(dot.position.x,dot.position.z)+move*delta*speed
  if navigation.walkable(next):dot.position=Vector3(next.x,0,next.y)
 elif not route.is_empty():
  var current=Vector2(dot.position.x,dot.position.z)
  var next=current.move_toward(route[0],delta*4.0)
  move=next-current
  if not navigation.walkable(next):
   var repaired=navigation.route(current,destination)
   if repaired.is_empty():cancel_route()
   else:route=repaired
   return
  dot.position=Vector3(next.x,0,next.y)
  if next.distance_to(route[0])<0.04:route.remove_at(0)
  if route.is_empty():
   destination_marker.hide()
   var interaction=pending_interaction
   pending_interaction=''
   movement_source='Idle'
   idle_time=12
   navigation_finished.emit(true)
   if not interaction.is_empty():_activate(interaction)
 elif task_activity.mode in ['working','waiting','paused','celebrating']:
  if autonomy_enabled and manual_pause<=0 and not activity_routed and task_activity.mode in ['working','waiting']:
   var point=STATIONS.get(task_activity.category,STATIONS.general)
   if walk_to(point,'Dot activity'):activity_routed=true
  if is_instance_valid(avatar) and activity_routed:avatar.rotation.y=lerp_angle(avatar.rotation.y,PI-0.5,minf(1,delta*5))
 elif autonomy_enabled and manual_pause<=0:
  idle_time-=delta
  if idle_time<=0:
   _choose_exploration()
   idle_time=rng.randf_range(6,15)
 jump_speed-=delta*10
 jump_height=maxf(0,jump_height+jump_speed*delta)
 if jump_height<=0:jump_speed=0
 dot.position.y=scenery.floor_height(dot.position.x,dot.position.z)+jump_height+(absf(sin(elapsed*9))*0.12 if move.length()>0 else sin(elapsed*2.5)*0.008)
 if is_instance_valid(avatar) and move.length()>0:avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(move.x,move.y)-0.5,minf(1,delta*10))
 if is_instance_valid(avatar):avatar.get_meta('activity_visual').animate(delta,move.length()>0)
 _camera(delta)
 scenery.stream_at(dot.position)
 nearby=''
 var best=2.0
 for marker in markers:
  var distance=Vector2(dot.position.x-marker.pos.x,dot.position.z-marker.pos.z).length()
  if distance<best:
   best=distance
   nearby=marker.id
   prompt.text='E · '+marker.label
 prompt.visible=not nearby.is_empty()
 prompt.position=dot.position+Vector3(0,1.6,0)

func pick_ground(screen):
 var origin=camera.project_ray_origin(screen)
 var direction=camera.project_ray_normal(screen)
 var previous=0.0
 for step in range(1,180):
  var distance=step*1.5
  var point=origin+direction*distance
  if point.y<=scenery.height_at(point.x,point.z):
   var low=previous
   var high=distance
   for i in range(8):
    var middle=(low+high)*0.5
    var sample=origin+direction*middle
    if sample.y>scenery.height_at(sample.x,sample.z):low=middle
    else:high=middle
   return origin+direction*high
  previous=distance
 return null

func _input(event):
 if event is InputEventMouseButton and not event.pressed and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:orbiting=false
 if not active or not interactive:
  orbiting=false
  return
 if event is InputEventMouseMotion and orbiting:
  camera_yaw-=event.relative.x*0.006
  camera_pitch=clampf(camera_pitch+event.relative.y*0.004,0.16,1.15)
  get_viewport().set_input_as_handled()

func _unhandled_input(event):
 if not active or not interactive:return
 if event is InputEventMouseButton:
  if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:orbiting=event.pressed
  if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:camera_distance=maxf(4,camera_distance-0.7)
  if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:camera_distance=minf(24,camera_distance+0.7)
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_E and not nearby.is_empty():
   cancel_route()
   _activate(nearby)
   get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_SPACE and jump_height<=0:jump_speed=4
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  for marker in markers:
   if camera.is_position_behind(marker.pos):continue
   var screen=camera.unproject_position(marker.pos+Vector3(0,1,0))
   if screen.distance_to(event.position)<35:
    approach(marker.id)
    get_viewport().set_input_as_handled()
    return
  var hit=pick_ground(event.position)
  if hit!=null:walk_to(Vector2(hit.x,hit.z))

func _activate(id):
 if id.begins_with('npc:'):neighbor_met.emit(id.trim_prefix('npc:'))
 else:chosen.emit(id)
