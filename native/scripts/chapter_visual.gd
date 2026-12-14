extends Node3D
const Chapter=preload('res://scripts/world_chapter.gd')
var world
var parcels={}
var lantern_glows={}
var picnic
var camp_label
var atlas_label
var latest_key=''
func at(p):return Vector3(p.x,world.scenery.height_at(p.x,p.y),p.y)
func marker(id,p,text):
 world.markers.append({'id':id,'pos':at(p),'label':text})
func label(text,p,height=2.3):
 var node=world.words(text,at(p)+Vector3(0,height,0),30,28)
 node.reparent(self)
 return node
func prop(pack,name,p,size=1.0):return world.scenery.art.place(self,pack,name,at(p),0,size)
func build(owner_world):
 world=owner_world
 for spec in Chapter.SITES:
  var p=Chapter.point(spec)
  prop('props','BookStand',p+Vector2(0,-0.8),0.7)
  marker('landmark:'+spec.id,p,'Inspect '+spec.name)
  label(spec.name,p,3)
  if spec.id in ['orchard','westwind']:
   var parcel=prop('props','Crate_Wooden',p+Vector2(-3,0),0.65)
   parcels[spec.id]=parcel
   marker('seed_parcel:'+spec.id,p+Vector2(-3,0),'Collect Pippa’s seed parcel')
  if spec.id=='orchard':
   for offset in [Vector2(-6,-4),Vector2(6,-4),Vector2(-6,5)]:prop('nature','CommonTree_3',p+offset,1.1)
   prop('props','FarmCrate_Apple',p+Vector2(4,-2),0.8)
  if spec.id=='lookout':
   prop('props','Bench',p+Vector2(0,-2))
   for x in [-4,0,4]:prop('village','Prop_WoodenFence_Single',p+Vector2(x,-5))
  if spec.id=='northwatch':
   prop('props','Bench',p+Vector2(-5,0))
   prop('props','Book_Stack_1',p+Vector2(-4,-2),0.7)
 var river=Chapter.point(Chapter.site('riverbend'))
 prop('props','Table_Large',river+Vector2(4,-1),0.75)
 picnic=prop('props','FarmCrate_Apple',river+Vector2(4,-1),0.45)
 picnic.position.y+=0.65
 marker('picnic_deliver',river+Vector2(4,0),'Deliver Mallow’s picnic')
 prop('props','Bench',river+Vector2(-4,3))
 marker('camp_rest',river+Vector2(-4,4),'Rest at Riverbend camp')
 camp_label=label('Camp rest · Finish Nori’s atlas',river+Vector2(-4,4))
 prop('props','FarmCrate_Apple',Vector2(12,3),0.65)
 marker('picnic_pickup',Vector2(12,4),'Collect Mallow’s packed basket')
 label('Mallow’s picnic supplies',Vector2(12,4),2.1)
 for lamp in Chapter.LANTERNS:
  var p=Chapter.point(lamp)
  prop('nature','Rock_Medium_2',p,0.55)
  prop('props','CandleStick_Stand',p,1.1)
  var mesh=MeshInstance3D.new()
  var orb=SphereMesh.new()
  orb.radius=0.19
  orb.height=0.38
  mesh.mesh=orb
  mesh.position=at(p)+Vector3(0,1.7,0)
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color(lamp.color)
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mesh.set_meta('color',Color(lamp.color))
  mesh.material_override=mat
  add_child(mesh)
  lantern_glows[lamp.id]=mesh
  marker('lantern:'+lamp.id,p,'Light the '+lamp.name+' lantern')
  label(lamp.name,p,2.2)
 var grove=Chapter.point(Chapter.site('lantern_grove'))
 prop('village','Wall_Arch',grove+Vector2(0,-10))
 atlas_label=label('The Four Lanterns\nFinish Nori’s trail atlas',grove,4.5)
func refresh(state):
 var c=state.chapter
 var key=JSON.stringify(c)
 if key==latest_key:return
 latest_key=key
 for id in parcels:parcels[id].visible=not c.seeds.has(id)
 picnic.visible=c.picnic=='delivered'
 camp_label.text='Riverbend rest stop · Open' if c.quests.nori=='completed' else 'Camp rest · Finish Nori’s atlas'
 atlas_label.text='Sunrise → Leaves → River → Dusk\n'+('Grove awakened!' if c.lantern_solved else (str(c.lanterns.size())+'/4 lights' if c.quests.nori=='completed' else 'Finish Nori’s trail atlas'))
 for id in lantern_glows:
  var mesh=lantern_glows[id]
  var lit=c.lantern_solved or c.lanterns.has(id)
  mesh.material_override.albedo_color=mesh.get_meta('color')*(1.0 if lit else 0.35)
  mesh.scale=Vector3.ONE*(1.25 if lit else 0.8)
 for m in world.markers:
  if m.id.begins_with('landmark:'):
   var id=m.id.trim_prefix('landmark:')
   m.label=('Revisit ' if c.landmarks.has(id) else 'Discover ')+Chapter.site(id).name
