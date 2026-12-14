extends Node3D
signal interacted(kind: String)
const Avatar=preload('res://scripts/avatar.gd')
const Art=preload('res://scripts/world_art.gd')
var art=Art.new()
var camera: Camera3D
var environment: Environment
var dot: Node3D
var dot_target=Vector3(0,0.44,1)
var walk_target=Vector3(0,0.44,1)
var avatar_state={}
var signature=''
var night=false
var elapsed=0.0
var angle=0.45
var pitch=0.57
var distance=11.5
var compact_view=false
var target=Vector3(0,0.8,0)
var dragging=false
var interactive=true
var pet_time=0.0
var emote=''
var emote_time=0.0
var wander_time=7.0
var manual_pause=0.0
var chair: Node3D
var chair_turn=0.0
var bowl: Node3D
var dot_hotspot: StaticBody3D
var extras: Node3D
var rug: MeshInstance3D
var sun: DirectionalLight3D
var lamps: Array=[]
var wall_groups={}
var task_activity={'mode':'exploring','category':'exploration'}
var nav=AStarGrid2D.new()
var route=PackedVector2Array()
var navigation_obstacles=[Rect2(-3.8,-3.1,2.5,2.5),Rect2(-0.3,-3.6,2.8,1.6),Rect2(2.2,-3.7,1.5,1.3),Rect2(-4,-0.8,1.1,2.4)]

func _ready():
 var world=WorldEnvironment.new()
 environment=Environment.new()
 environment.background_mode=Environment.BG_COLOR
 environment.background_color=Color('#29243c')
 environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 environment.ambient_light_color=Color('#e5dfd4')
 environment.ambient_light_energy=0.55
 world.environment=environment
 add_child(world)
 nav.region=Rect2i(-7,-7,15,15)
 nav.cell_size=Vector2(0.5,0.5)
 nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 nav.update()
 for x in range(-7,8):
  for z in range(-7,8):
   for rect in navigation_obstacles:
    if rect.has_point(Vector2(x,z)*0.5):nav.set_point_solid(Vector2i(x,z))
 for x in [-3,-1,1,3]:
  for z in [-3,-1,1,3]:art.place(self,'village','Floor_WoodDark',Vector3(x,0,z))
 for side in ['back','left','right']:
  var group=Node3D.new()
  add_child(group)
  wall_groups[side]=group
  for value in [-3,-1,1,3]:
   var pos=Vector3(value,0,-4) if side=='back' else Vector3(-4 if side=='left' else 4,0,value)
   var rotation_y=0 if side=='back' else (PI/2 if side=='left' else -PI/2)
   var window=value==-1
   art.place(group,'village','Wall_Plaster_Window_Wide_Round' if window else 'Wall_Plaster_Straight',pos,rotation_y)
   if window:
    art.place(group,'village','Window_Wide_Round1',pos,rotation_y)
    art.place(group,'village','WindowShutters_Wide_Round_Open',pos,rotation_y)
 art.place(self,'props','Bed_Twin2',Vector3(-2.5,0,-1.8),0,0.9)
 art.place(self,'props','Nightstand_Shelf',Vector3(-3.2,0,-3.1),0,0.7)
 art.place(self,'props','Table_Large',Vector3(1.0,0,-2.7),0,0.82)
 chair=art.place(self,'props','Chair_1',Vector3(1,0,-1.25),PI,0.8)
 art.place(self,'props','BookStand',Vector3(0.7,0.68,-2.65),PI,0.8)
 art.place(self,'props','Book_Stack_2',Vector3(1.6,0.68,-2.7),0,0.8)
 art.place(self,'props','Scroll_1',Vector3(0.2,0.68,-2.5),0,1.1)
 art.place(self,'props','Cabinet',Vector3(3,0,-3.0),0,0.9)
 art.place(self,'props','Bookcase_2',Vector3(-3.8,0,0.6),PI/2,0.85)
 art.place(self,'props','Chest_Wood',Vector3(3,0,0.2),-PI/2,0.8)
 art.place(self,'props','Vase_4',Vector3(-3.1,0,2.7),0,0.9)
 art.place(self,'nature','Bush_Common_Flowers',Vector3(-3.1,0.45,2.7),0,0.28)
 bowl=art.place(self,'props','Table_Plate',Vector3(2.5,0.04,1.8),0,1.5)
 for i in range(3):
  var berry=MeshInstance3D.new()
  var ball=SphereMesh.new()
  ball.radius=0.07
  ball.height=0.14
  berry.mesh=ball
  berry.position=Vector3(2.4+i*0.1,0.12,1.8)
  var material=StandardMaterial3D.new()
  material.albedo_color=Color('#bc6878')
  berry.material_override=material
  add_child(berry)
 rug=MeshInstance3D.new()
 var fabric=PlaneMesh.new()
 fabric.size=Vector2(3.6,3)
 rug.mesh=fabric
 rug.position=Vector3(0,0.045,0.3)
 var textile=Shader.new()
 textile.code='''shader_type spatial;
uniform vec4 tint:source_color=vec4(0.5,0.4,0.65,1.0);
void fragment(){vec2 p=UV;float border=step(0.07,p.x)*step(p.x,0.93)*step(0.07,p.y)*step(p.y,0.93);float weave=0.96+0.04*sin(p.x*75.0)*sin(p.y*65.0);float diamond=step(0.8,abs(sin((p.x+p.y)*18.0)*sin((p.x-p.y)*18.0)));ALBEDO=mix(tint.rgb*0.5,tint.rgb,border)*weave+diamond*0.035;ROUGHNESS=1.0;}
'''
 var woven=ShaderMaterial.new()
 woven.shader=textile
 rug.material_override=woven
 add_child(rug)
 for pos in [Vector3(-3.4,2.2,-3.8),Vector3(3.4,2.2,-3.8)]:
  art.place(self,'props','Lantern_Wall',pos,0,0.9)
  var light=OmniLight3D.new()
  light.position=pos+Vector3(0,-0.15,0.4)
  light.light_color=Color('#ffcf90')
  light.light_energy=0.25
  light.omni_range=7
  add_child(light)
  lamps.append(light)
 sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-48,-28,0)
 sun.light_energy=0.45
 sun.light_color=Color('#ffe6bd')
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=20
 add_child(sun)
 extras=Node3D.new()
 add_child(extras)
 _hotspot('Bed',Vector3(-2.5,0.5,-1.8),Vector3(2.3,1,2.5),'rest')
 _hotspot('Food',Vector3(2.5,0.2,1.8),Vector3(0.8,0.5,0.8),'feed')
 _hotspot('Desk',Vector3(1,0.65,-2.7),Vector3(2.3,1,1),'journal')
 _hotspot('Wardrobe',Vector3(3,1,-3),Vector3(1.2,2,0.9),'wardrobe')
 _hotspot('Bookshelf',Vector3(-3.7,1,0.6),Vector3(0.7,2,1.8),'journal')
 _hotspot('Window',Vector3(-1,1.8,-3.9),Vector3(1.4,1.8,0.3),'lights')
 _hotspot('Lamp',Vector3(3.4,2.1,-3.8),Vector3(0.5,0.7,0.5),'lights')
 _hotspot('Chair',Vector3(1,0.4,-1.25),Vector3(0.7,0.8,0.7),'spin')
 dot_hotspot=_hotspot('Dot',dot_target,Vector3(0.85,0.9,0.85),'pet')
 _hotspot('Floor',Vector3(0,-0.05,0),Vector3(8,0.1,8),'floor')
 camera=Camera3D.new()
 camera.fov=49
 camera.near=0.08
 camera.far=40
 add_child(camera)
 set_appearance(avatar_state)
 _update_camera()

func _hotspot(title,pos,size,action):
 var body=StaticBody3D.new()
 body.name=title
 body.position=pos
 body.set_meta('action',action)
 var shape=CollisionShape3D.new()
 var box=BoxShape3D.new()
 box.size=size
 shape.shape=box
 body.add_child(shape)
 add_child(body)
 return body

func set_appearance(state):
 avatar_state=state.duplicate(true)
 if not is_inside_tree() or not is_instance_valid(extras):return
 var next=Avatar.signature(state)
 if next!=signature or not is_instance_valid(dot):
  signature=next
  if is_instance_valid(dot):
   remove_child(dot)
   dot.queue_free()
  dot=Avatar.build(state)
  dot.scale=Vector3.ONE*3
  dot.position=dot_target
  add_child(dot)
  dot.get_meta('activity_visual').set_activity(task_activity)
 var tones={'lavender':'#a99bc1','rose':'#d1a0ae','sage':'#a6bc9b','sky':'#9ebed0'}
 rug.material_override.set_shader_parameter('tint',Color(tones.get(state.get('room_theme','lavender'),tones.lavender)))
 var furniture=state.get('furniture',[])
 if str(furniture)!=str(extras.get_meta('items',[])):
  extras.set_meta('items',furniture.duplicate())
  for child in extras.get_children():
   extras.remove_child(child)
   child.queue_free()
  for item in furniture:
   match item:
    'prism_trophy':art.place(extras,'props','Vase_4',Vector3(2,0.8,-3.3),0,0.55)
    'orchard_planter':
     art.place(extras,'props','Vase_2',Vector3(3,0,-2),0,0.8)
     art.place(extras,'nature','Fern_1',Vector3(3,0.5,-2),0,0.7)
    'picnic_keepsake':art.place(extras,'props','FarmCrate_Apple',Vector3(-2.8,0,2.7),0,0.55)
    'trail_atlas':art.place(extras,'props','BookStand',Vector3(2.8,0,2.7),0,0.65)
    'grove_lantern':art.place(extras,'props','Lantern_Wall',Vector3(1.8,2.1,-3.95),0,1.3)
    'plant':art.place(extras,'nature','Fern_1',Vector3(3.1,0,2.6),0,0.65)
    'books':art.place(extras,'props','Book_Stack_1',Vector3(-1.7,0,2.5),0,1)
    'lamp':art.place(extras,'props','CandleStick_Stand',Vector3(-3,0,1.8),0,0.9)
    'rug':
     var mat=MeshInstance3D.new()
     var plane=PlaneMesh.new()
     plane.size=Vector2(1.6,1)
     mat.mesh=plane
     mat.position=Vector3(0,0.05,2.8)
     mat.material_override=rug.material_override
     extras.add_child(mat)

func pet():pet_time=1.8

func play_emote(kind):
 emote=kind
 emote_time=6 if kind=='rest' else 3
 route.clear()
 if kind=='rest':walk_target=Vector3(-2.5,1.1,-1.8)
 elif kind=='feed':walk_target=Vector3(2.5,0.44,2.4)
 else:pet()

func toggle_lights():
 night=not night
 sun.light_energy=0.04 if night else 0.45
 environment.ambient_light_energy=0.2 if night else 0.55
 for lamp in lamps:lamp.light_energy=0.65 if night else 0.25

func set_task_activity(activity):
 task_activity=activity
 if is_instance_valid(dot):dot.get_meta('activity_visual').set_activity(activity)

func _update_camera():
 var focus=dot.position+Vector3(0,0.4,0) if compact_view else target
 camera.position=focus+Vector3(sin(angle)*cos(pitch),sin(pitch),cos(angle)*cos(pitch))*distance*(0.6 if compact_view else 1.0)
 camera.look_at(focus)
 wall_groups.right.visible=camera.position.x<1.5
 wall_groups.left.visible=camera.position.x> -1.5
 wall_groups.back.visible=camera.position.z> -1.5

func _cell(point):return Vector2i(roundi(point.x*2),roundi(point.y*2))

func walk_to(point):
 var start=_cell(Vector2(dot_target.x,dot_target.z))
 var finish=_cell(point)
 if not nav.region.has_point(start) or not nav.region.has_point(finish) or nav.is_point_solid(start) or nav.is_point_solid(finish):return false
 route=nav.get_point_path(start,finish)
 if route.is_empty():return false
 route.append(point)
 manual_pause=20
 return true

func _process(delta):
 if not visible or not is_instance_valid(dot):return
 elapsed+=delta
 manual_pause=maxf(0,manual_pause-delta)
 var focused=get_viewport().gui_get_focus_owner()
 var typing=focused is LineEdit or focused is TextEdit
 var input=Vector2.ZERO
 if interactive and not typing:
  input=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))).normalized()
  input=(input+preload('res://scripts/touch_controls.gd').movement()).limit_length()
 var moving=false
 if input.length()>0:
  route.clear()
  manual_pause=20
  var relative=Vector2(cos(angle),-sin(angle))*input.x+Vector2(sin(angle),cos(angle))*input.y
  var next=Vector2(dot_target.x,dot_target.z)+relative*delta*2.1
  var cell=_cell(next)
  if nav.region.has_point(cell) and not nav.is_point_solid(cell):
   walk_target=Vector3(next.x,0.44,next.y)
   moving=true
 elif not route.is_empty():
  walk_target=Vector3(route[0].x,0.44,route[0].y)
  if dot_target.distance_to(walk_target)<0.08:route.remove_at(0)
 elif emote_time<=0:
  if task_activity.mode in ['working','waiting'] and manual_pause<=0:walk_target=Vector3(1,0.88,-1.25)
  elif task_activity.mode=='exploring' and manual_pause<=0:
   wander_time-=delta
   if wander_time<=0:
    walk_to([Vector2(-1,1.5),Vector2(1,1),Vector2(0,2.4)].pick_random())
    manual_pause=0
    wander_time=randf_range(8,16)
 var leaving_bed=emote_time>0 and emote=='rest'
 emote_time=maxf(0,emote_time-delta)
 if leaving_bed and emote_time<=0:
  walk_target=Vector3(-0.8,0.44,-0.2)
  manual_pause=3
 var before=dot_target
 dot_target=dot_target.move_toward(walk_target,delta*1.7)
 moving=moving or before.distance_to(dot_target)>0.001
 dot.position=dot_target+Vector3(0,absf(sin(elapsed*9))*0.12 if moving else sin(elapsed*2.5)*0.008,0)
 if moving:
  var direction=dot_target-before
  dot.rotation.y=lerp_angle(dot.rotation.y,atan2(direction.x,direction.z)-0.5,minf(1,delta*8))
 elif task_activity.mode in ['working','waiting']:dot.rotation.y=PI-0.5
 dot_hotspot.position=dot.position
 if compact_view:_update_camera()
 if pet_time>0:
  pet_time-=delta
  dot.position.y+=absf(sin(pet_time*9))*0.15
 dot.get_meta('activity_visual').animate(delta,moving)
 if emote_time>0 and emote=='rest':dot.rotation.z=sin(elapsed*2)*0.08
 else:dot.rotation.z=0
 if chair_turn>0:
  var turn=minf(chair_turn,delta*2)
  chair.rotate_y(turn)
  chair_turn-=turn

func _input(event):
 if event is InputEventMouseButton and not event.pressed and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:dragging=false
 if not visible or not interactive:
  dragging=false
  return
 if event is InputEventMouseMotion and dragging:
  angle-=event.relative.x*0.006
  pitch=clampf(pitch+event.relative.y*0.004,0.12,1.3)
  _update_camera()
  get_viewport().set_input_as_handled()

func _unhandled_input(event):
 if not visible or not interactive:return
 if event is InputEventMouseButton:
  if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:dragging=event.pressed
  if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   distance=clampf(distance+(-0.5 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 0.5),6,17)
   _update_camera()
  if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
   var ray=PhysicsRayQueryParameters3D.create(camera.project_ray_origin(event.position),camera.project_ray_origin(event.position)+camera.project_ray_normal(event.position)*40)
   var hit=get_world_3d().direct_space_state.intersect_ray(ray)
   if hit and hit.collider.has_meta('action'):
    var action=hit.collider.get_meta('action')
    if action=='floor':walk_to(Vector2(hit.position.x,hit.position.z))
    else:interacted.emit(action)
   elif camera.unproject_position(dot.position).distance_to(event.position)<40:interacted.emit('pet')
