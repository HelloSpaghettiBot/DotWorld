extends Node3D
signal chosen(id: String)
signal navigation_finished(success: bool)
const Rules=preload('res://scripts/prism_rules.gd')
const Avatar=preload('res://scripts/avatar.gd')
var active=false
var interactive=true
var camera:Camera3D
var dot:Node3D
var avatar
var avatar_key=''
var yaw=0.15
var pitch=0.75
var distance=19.0
var compact_view=false
var orbiting=false
var elapsed=0.0
var route=PackedVector2Array()
var destination=Vector2.ZERO
var pending=''
var markers=[]
var lights=[]
var bridges=[]
var gates=[]
var status_labels=[]
var prompt:Label3D
var floor_cells={}
var grid=AStarGrid2D.new()
var state={}
var progress_key=''
var models={}
var camera_focus=Vector3.ZERO
var treasure
var task_activity={'mode':'exploring','category':'exploration','summary':'Exploring Prism Isles'}
var title_label
const SPAWN=Vector2(0,3)
const COURTS=[Vector2(0,0),Vector2(0,-16),Vector2(-18,-34),Vector2(16,-52),Vector2(0,-70)]
func place(name,pos,scale_value=1.0,angle=0.0):
 if not models.has(name):models[name]=load('res://assets/kaykit/gltf/'+name+'.gltf')
 var node=models[name].instantiate()
 node.position=pos
 node.scale=Vector3.ONE*scale_value
 node.rotation.y=angle
 add_child(node)
 return node
func words(text,pos,size_value=34):
 var label=Label3D.new()
 label.text=text
 label.position=pos
 label.font_size=size_value
 label.pixel_size=0.007
 label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 label.outline_size=7
 label.modulate=Color('#dedbff')
 label.visibility_range_end=40
 add_child(label)
 return label
func _ready():
 grid.region=Rect2i(-34,-82,70,96)
 grid.cell_size=Vector2.ONE
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for i in range(COURTS.size()):
  var center=COURTS[i]
  for x in range(-3,4):
   for z in range(-3,4):
    place('floor_tile_large',Vector3(center.x+x*2,-0.04,center.y+z*2),0.5)
  for x in [-6,6]:
   for z in [-6,6]:place('column',Vector3(center.x+x,0,center.y+z),1.2)
  for z in [-5,5]:place('rubble_large',Vector3(center.x-7,0,center.y+z),0.6)
  place('wall_arched',Vector3(center.x-7,0,center.y),0.9,PI/2)
  place('banner_patternA_blue' if i%2==0 else 'banner_patternA_yellow',Vector3(center.x+5,0,center.y-5),1.2)
  # Rock roots below each island make these suspended ruins, rather than flat boards.
  var mesh=MeshInstance3D.new()
  var rock=CylinderMesh.new()
  rock.top_radius=8.8
  rock.bottom_radius=2.2
  rock.height=9
  rock.radial_segments=7
  mesh.mesh=rock
  mesh.position=Vector3(center.x,-4.7,center.y)
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color('#343d65')
  mat.roughness=0.85
  mesh.material_override=mat
  add_child(mesh)
 for i in range(COURTS.size()-1):
  var a=COURTS[i]
  var b=COURTS[i+1]
  var group=Node3D.new()
  add_child(group)
  var steps=ceili(a.distance_to(b)/1.7)
  for j in range(steps+1):
   var p=a.lerp(b,float(j)/steps)
   var tile=place('floor_tile_large',Vector3(p.x,-0.06,p.y),0.5)
   tile.reparent(group)
  bridges.append(group)
  var gate_pos=a.lerp(b,0.5)
  var gate=words('Light the court to form a bridge',Vector3(gate_pos.x,1.9,gate_pos.y),26)
  gates.append(gate)
 for board in range(3):
  var center=Rules.CENTERS[board]
  status_labels.append(words(Rules.NAMES[board],Vector3(center.x,4,center.y-6)))
  for i in range(9):
   var p=Rules.switch_position(board,i)
   place('floor_tile_small_decorated',Vector3(p.x,0.07,p.y),0.8)
   var glow=MeshInstance3D.new()
   var gem=PrismMesh.new()
   gem.size=Vector3(0.65,1.05,0.65)
   glow.mesh=gem
   glow.position=Vector3(p.x,0.75,p.y)
   var m=StandardMaterial3D.new()
   m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
   glow.material_override=m
   add_child(glow)
   lights.append({'node':glow,'board':board,'index':i})
   words(str(i+1),Vector3(p.x,1.55,p.y),25)
   markers.append({'id':'prism:switch:'+str(board)+':'+str(i),'pos':Vector3(p.x,0,p.y),'label':'Turn prism '+str(i+1)})
  var guide=center+Vector2(-6,5)
  place('column',Vector3(guide.x,0,guide.y),0.7)
  markers.append({'id':'prism:hint:'+str(board),'pos':Vector3(guide.x,0,guide.y),'label':'Read the guide book · hint'})
  words('Guide · hint',Vector3(guide.x,1.8,guide.y),27)
  var reset=center+Vector2(6,5)
  place('column',Vector3(reset.x,0,reset.y),0.7)
  markers.append({'id':'prism:reset:'+str(board),'pos':Vector3(reset.x,0,reset.y),'label':'Reset this court’s lights'})
  words('Reset lights',Vector3(reset.x,1.8,reset.y),27)
 markers.append({'id':'prism:exit','pos':Vector3(-5,0,3),'label':'Return through the Homegrove portal'})
 place('wall_doorway',Vector3(-7,0,3),0.9,PI/2)
 words('Homegrove',Vector3(-7,3.5,3))
 title_label=words('PRISM ISLES\nLight the nine. Wake the bridges.',Vector3(0,4,-6),43)
 treasure=place('chest_gold',Vector3(Rules.VAULT.x,0,Rules.VAULT.y-1),1.3)
 markers.append({'id':'prism:treasure','pos':Vector3(0,0,-69),'label':'Open the Star Vault'})
 words('The Star Vault',Vector3(0,3,-73),40)
 dot=Node3D.new()
 dot.position=Vector3(0,0,3)
 add_child(dot)
 prompt=words('',Vector3.ZERO,30)
 camera=Camera3D.new()
 camera.fov=56
 camera.far=350
 add_child(camera)
 var sun=DirectionalLight3D.new()
 sun.rotation_degrees=Vector3(-40,-30,0)
 sun.light_color=Color('#bfc5ff')
 sun.light_energy=1.1
 sun.shadow_enabled=true
 add_child(sun)
 var fill=DirectionalLight3D.new()
 fill.rotation_degrees=Vector3(-25,145,0)
 fill.light_color=Color('#ddaaec')
 fill.light_energy=0.65
 add_child(fill)
 camera_focus=dot.position
 _camera(1)
func floor_open(point):
 for i in range(COURTS.size()):
  if i>1 and (state.is_empty() or not state.prism.boards[i-2].cleared):continue
  if absf(point.x-COURTS[i].x)<=6.7 and absf(point.y-COURTS[i].y)<=6.7:return true
 for i in range(COURTS.size()-1):
  if i>0 and (state.is_empty() or not state.prism.boards[i-1].cleared):continue
  if point.distance_to(Geometry2D.get_closest_point_to_segment(point,COURTS[i],COURTS[i+1]))<1.1:return true
 return false
func _grid_update():
 for x in range(-34,36):
  for z in range(-82,14):grid.set_point_solid(Vector2i(x,z),not floor_open(Vector2(x,z)))
func refresh(next_state):
 Rules.ensure(next_state)
 state=next_state
 var key=Avatar.signature(state)
 if key!=avatar_key:
  avatar_key=key
  if is_instance_valid(avatar):avatar.queue_free()
  avatar=Avatar.build(state)
  avatar.scale=Vector3.ONE*3
  avatar.position.y=0.4
  dot.add_child(avatar)
  avatar.get_meta('activity_visual').set_activity(task_activity)
 key=JSON.stringify(state.prism.boards)+str(state.prism.treasure)
 if key!=progress_key:
  progress_key=key
  _grid_update()
  for i in range(bridges.size()):
   var opened=i==0 or state.prism.boards[i-1].cleared
   bridges[i].visible=opened
   gates[i].visible=not opened
  for lamp in lights:
   var lit=int(state.prism.boards[lamp.board].mask)&(1<<lamp.index)
   lamp.node.material_override.albedo_color=Color('#9be9fa') if lit else Color('#37395c')
  for i in range(3):status_labels[i].text=Rules.NAMES[i]+('\nCourt awakened — bridge open' if state.prism.boards[i].cleared else '\nTurn a prism: it flips its four neighbors')
  treasure.visible=not state.prism.treasure
func restore_position():
 var p=Vector2(float(state.prism.position.get('x',0)),float(state.prism.position.get('z',3)))
 if not floor_open(p):p=SPAWN
 dot.position=Vector3(p.x,0,p.y)
 camera_focus=dot.position
func walk_to(point,interaction=''):
 var a=Vector2i(roundi(dot.position.x),roundi(dot.position.z))
 var b=Vector2i(roundi(point.x),roundi(point.y))
 if not grid.region.has_point(a) or not grid.region.has_point(b) or grid.is_point_solid(a) or grid.is_point_solid(b):return false
 var path=grid.get_point_path(a,b)
 if path.is_empty():return false
 cancel_route()
 path.append(point)
 route=path
 pending=interaction
 destination=point
 return true
func approach(id,activate=true):
 for m in markers:
  if m.id==id:return walk_to(Vector2(m.pos.x,m.pos.z),id if activate else '')
 return false
func cancel_route():
 if not route.is_empty():navigation_finished.emit(false)
 route=PackedVector2Array()
 pending=''
func _camera(delta):
 camera_focus=camera_focus.lerp(dot.position+Vector3(0,0.6,0),minf(1,delta*7))
 camera.position=camera_focus+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*distance*(0.6 if compact_view else 1.0)
 camera.look_at(camera_focus)
func _process(delta):
 if not active:return
 elapsed+=delta
 var move=Vector2.ZERO
 var focus=get_viewport().gui_get_focus_owner()
 if interactive and not (focus is LineEdit or focus is TextEdit):
  var input=Vector2(float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)),float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))).normalized()
  input=(input+preload('res://scripts/touch_controls.gd').movement()).limit_length()
  move=Vector2(cos(yaw),-sin(yaw))*input.x+Vector2(sin(yaw),cos(yaw))*input.y
 if move.length()>0:
  cancel_route()
  var p=Vector2(dot.position.x,dot.position.z)+move*delta*(6 if Input.is_physical_key_pressed(KEY_SHIFT) else 4)
  if floor_open(p):dot.position=Vector3(p.x,0,p.y)
 elif not route.is_empty():
  var p=Vector2(dot.position.x,dot.position.z).move_toward(route[0],delta*4)
  move=p-Vector2(dot.position.x,dot.position.z)
  dot.position=Vector3(p.x,0,p.y)
  if p.distance_to(route[0])<0.04:route.remove_at(0)
  if route.is_empty():
   var id=pending
   pending=''
   navigation_finished.emit(true)
   if not id.is_empty():chosen.emit(id)
 dot.position.y=absf(sin(elapsed*9))*0.12 if move.length()>0 else sin(elapsed*2)*0.025
 if is_instance_valid(avatar) and move.length()>0:avatar.rotation.y=lerp_angle(avatar.rotation.y,atan2(move.x,move.y)-0.5,minf(1,delta*10))
 var closest=''
 var best=1.8
 for m in markers:
  var d=Vector2(dot.position.x-m.pos.x,dot.position.z-m.pos.z).length()
  if d<best:best=d;closest=m.label
 prompt.text='E · '+closest
 prompt.visible=not closest.is_empty()
 prompt.position=dot.position+Vector3(0,1.9,0)
 for lamp in lights:lamp.node.rotation.y+=delta*0.35
 if is_instance_valid(avatar):avatar.get_meta('activity_visual').animate(delta,move.length()>0)
 _camera(delta)
func set_task_activity(activity):
 task_activity=activity
 if is_instance_valid(avatar):avatar.get_meta('activity_visual').set_activity(activity)
func _input(event):
 if event is InputEventMouseButton and not event.pressed and event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:orbiting=false
 if not active or not interactive:orbiting=false;return
 if event is InputEventMouseMotion and orbiting:
  yaw-=event.relative.x*0.006
  pitch=clampf(pitch+event.relative.y*0.004,0.25,1.2)
  get_viewport().set_input_as_handled()
func _unhandled_input(event):
 if not active or not interactive:return
 if event is InputEventMouseButton:
  if event.button_index in [MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE]:orbiting=event.pressed
  if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(7,distance-1)
  if event.pressed and event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(27,distance+1)
 if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
  var best=1.8
  var closest=''
  for m in markers:
   var d=Vector2(dot.position.x-m.pos.x,dot.position.z-m.pos.z).length()
   if d<best:closest=m.id;best=d
  if not closest.is_empty():cancel_route();chosen.emit(closest);get_viewport().set_input_as_handled()
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  for m in markers:
   if camera.is_position_behind(m.pos):continue
   if camera.unproject_position(m.pos+Vector3(0,0.8,0)).distance_to(event.position)<28:
    approach(m.id)
    get_viewport().set_input_as_handled()
    return
  var from=camera.project_ray_origin(event.position)
  var direction=camera.project_ray_normal(event.position)
  if direction.y< -0.01:
   var p=from+direction*(-from.y/direction.y)
   if floor_open(Vector2(p.x,p.z)):walk_to(Vector2(p.x,p.z))
