extends Node3D
# Visual state, never speech, rewards, or an inference about private reasoning.
var mode='exploring'
var category='exploration'
var clock=0.0
var prop: Node3D
var badge: Label3D
var sparkles: Array=[]
var key=''
const TITLES={'research':'Researching','development':'Building','communication':'Writing','exploration':'Investigating','general':'Working'}

func _ready():
 badge=Label3D.new()
 badge.font_size=25
 badge.pixel_size=0.0025
 badge.position=Vector3(0,0.26,0)
 badge.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 badge.outline_size=7
 badge.outline_modulate=Color('#283344')
 badge.no_depth_test=true
 add_child(badge)
 badge.hide()
 for i in range(3):
  var mote=MeshInstance3D.new()
  var ball=SphereMesh.new()
  ball.radius=0.006
  ball.height=0.012
  mote.mesh=ball
  var material=StandardMaterial3D.new()
  material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  material.albedo_color=Color('#f3d78a')
  mote.material_override=material
  add_child(mote)
  mote.hide()
  sparkles.append(mote)

func set_activity(activity):
 mode=activity.get('mode','exploring')
 category=activity.get('category','exploration')
 var next=mode+':'+category
 if next!=key:
  key=next
  if is_instance_valid(prop):
   remove_child(prop)
   prop.queue_free()
  prop=null
  if mode=='working':
   if category=='development': _laptop()
   else:
    var name='Book_7' if category in ['research','general'] else 'Scroll_1'
    prop=load('res://assets/quaternius/props/'+name+'.gltf').instantiate()
    add_child(prop)
    prop.scale=Vector3.ONE*(0.62 if name=='Book_7' else 0.8)
    prop.position=Vector3(0,-0.025,0.145)
    prop.rotation_degrees=Vector3(-24,25,0)
 badge.visible=mode!='exploring'
 var title=TITLES.get(category,'Working')
 if mode=='waiting':title='Waiting'
 elif mode=='celebrating':title='Task finished!'
 elif mode=='paused':title='Task '+str(activity.get('outcome','paused'))
 badge.text=title+' · Dot activity'
 badge.modulate=Color('#ffe7a8') if mode=='waiting' else Color('#e3f4f5')

func _laptop():
 prop=Node3D.new()
 add_child(prop)
 prop.position=Vector3(0,-0.035,0.145)
 prop.rotation.y=0.5
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color('#454d66')
 mat.roughness=0.5
 for spec in [[Vector3(0,0,0),Vector3(0.19,0.012,0.12)],[Vector3(0,0.065,0.04),Vector3(0.19,0.12,0.01)]]:
  var panel=MeshInstance3D.new()
  var box=BoxMesh.new()
  box.size=spec[1]
  panel.mesh=box
  panel.position=spec[0]
  panel.material_override=mat
  prop.add_child(panel)
 var screen=MeshInstance3D.new()
 var quad=QuadMesh.new()
 quad.size=Vector2(0.16,0.09)
 screen.mesh=quad
 screen.position=Vector3(0,0.065,0.034)
 screen.rotation.y=PI
 var display=StandardMaterial3D.new()
 display.albedo_color=Color('#91c9d0')
 display.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 screen.material_override=display
 prop.add_child(screen)

func animate(delta,moving=false):
 clock+=delta
 if is_instance_valid(prop):
  prop.rotation.z=sin(clock*2.5)*0.025
  prop.position.y=-0.035+sin(clock*3)*0.003
 var body=get_parent().get_child(0)
 if not body is Node3D:return
 body.rotation.x=0.0
 body.rotation.z=0.0
 if mode=='working' and not moving:
  body.rotation.x=0.06+sin(clock*(7 if category=='development' else 2))*0.025
 elif mode=='waiting':body.rotation.z=sin(clock*1.5)*0.045
 elif mode=='celebrating':body.position.y=absf(sin(clock*7))*0.035
 else:body.position.y=0
 if mode!='celebrating':body.position.y=0
 var hands=get_parent().get_meta('hands',[])
 for i in range(hands.size()):
  var hand=hands[i]
  hand.visible=mode in ['working','celebrating']
  hand.position.y=-0.035
  hand.position.z=0.035
  if mode=='working':
   hand.position.y=-0.005+sin(clock*9+i*PI)*0.012
   hand.position.z=0.12
  elif mode=='celebrating':hand.position.y=0.07+sin(clock*7+i)*0.015
  elif moving:hand.position.z=0.035+sin(clock*10+i*PI)*0.025
 for i in range(sparkles.size()):
  sparkles[i].visible=mode in ['working','celebrating']
  sparkles[i].position=Vector3(cos(clock*1.5+i*TAU/3)*0.16,0.14+sin(clock*2+i)*0.025,sin(clock*1.5+i*TAU/3)*0.12)
