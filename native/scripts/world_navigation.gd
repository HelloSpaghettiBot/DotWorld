extends RefCounted
const HALF_WORLD=512.0
const CELL=2.0
var grid=AStarGrid2D.new()
var obstacles=[Rect2(-3.8,-15.8,7.6,7.6),Rect2(-15.8,-19.8,7.6,7.6),Rect2(8.2,-18.8,7.6,7.6),Rect2(-1.6,-1.6,3.2,3.2),Rect2(-5.7,3.3,3.4,1.4),Rect2(2.3,3.3,3.4,1.4)]

func _init():
 grid.region=Rect2i(-256,-256,513,513)
 grid.cell_size=Vector2(CELL,CELL)
 grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 # Prefer the authored roads on long atlas routes; off-road exploration remains possible.
 for x in range(-256,257):
  for z in range(-256,257):grid.set_point_weight_scale(Vector2i(x,z),3.0)
 for n in range(-256,257):
  _road_cell(Vector2(0,n*CELL))
  var wx=n*CELL
  var curve=smoothstep(25.0,55.0,absf(wx))*sin(wx*0.025)*9
  _road_cell(Vector2(wx,curve))
 for path in preload('res://scripts/world_chapter.gd').TRAILS:
  for i in range(path.size()-1):
   var steps=ceili(path[i].distance_to(path[i+1])/CELL)
   for j in range(steps+1):_road_cell(path[i].lerp(path[i+1],float(j)/maxi(1,steps)))
 for rect in obstacles: add_obstacle(rect)
 # River crossings are restricted to the three physical bridges.
 for z in range(-256,257):
  var wz=z*CELL
  if absf(wz)<1.1 or absf(wz-80)<1.1 or absf(wz+90)<1.1:continue
  var river=62.0+sin(wz*0.018)*12
  add_obstacle(Rect2(river-5,wz-0.5,10,1))

func cell(point): return Vector2i(roundi(point.x/CELL),roundi(point.y/CELL))

func add_obstacle(rect):
 for x in range(maxi(-256,floori(rect.position.x/CELL)),mini(257,ceili(rect.end.x/CELL)+1)):
  for y in range(maxi(-256,floori(rect.position.y/CELL)),mini(257,ceili(rect.end.y/CELL)+1)):
   if rect.grow(0.35).has_point(Vector2(x,y)*CELL): grid.set_point_solid(Vector2i(x,y))

func walkable(point):
 if absf(point.x)>HALF_WORLD or absf(point.y)>HALF_WORLD:return false
 var id=cell(point)
 return grid.region.has_point(id) and not grid.is_point_solid(id)

func route(start,target):
 if not walkable(target) or not walkable(start):return PackedVector2Array()
 var result=grid.get_point_path(cell(start),cell(target))
 if not result.is_empty() and result[-1].distance_to(target)>0.05:result.append(target)
 return result

func _road_cell(p):
 var center=cell(p)
 for dx in range(-1,2):
  for dz in range(-1,2):
   var id=center+Vector2i(dx,dz)
   if grid.region.has_point(id):grid.set_point_weight_scale(id,1.0)
