extends Control
signal selected(id: String)
const Chapter=preload('res://scripts/world_chapter.gd')
var discovered=[]
var player=Vector2.ZERO
var target=''
var pins=[]
const AREA=Rect2(-120,-165,255,275)
func _ready():
 custom_minimum_size=Vector2(780,330)
 mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
 tooltip_text='Select a landmark to mark a walking destination.'
func project(p):return Vector2(25,15)+(p-AREA.position)/AREA.size*(size-Vector2(50,40))
func _draw():
 draw_style_box(_style(),Rect2(Vector2.ZERO,size))
 var ink=Color('#a28e70')
 for x in range(-100,130,25):draw_line(project(Vector2(x,-165)),project(Vector2(x,110)),Color('#dfd9bc'),1)
 for z in range(-150,110,25):draw_line(project(Vector2(-120,z)),project(Vector2(135,z)),Color('#dfd9bc'),1)
 var river=PackedVector2Array()
 for z in range(-165,111,4):river.append(project(Vector2(62+sin(z*0.018)*12,z)))
 draw_polyline(river,Color('#85bbc1'),12,true)
 for line in Chapter.TRAILS:
  var path=PackedVector2Array()
  for p in line:path.append(project(p))
  draw_polyline(path,ink,3,true)
 draw_line(project(Vector2(0,-155)),project(Vector2(0,80)),ink,4,true)
 draw_line(project(Vector2(-110,0)),project(Vector2(120,0)),ink,4,true)
 pins=[]
 var font=ThemeDB.fallback_font
 for spec in Chapter.SITES:
  var pos=project(Chapter.point(spec))
  var known=discovered.has(spec.id)
  draw_circle(pos,8,Color('#6c9470') if known else Color('#a394b0'))
  if spec.id==target:draw_arc(pos,12,0,TAU,24,Color('#b67939'),3,true)
  var text=spec.name if known else 'Uncharted stop'
  var label_pos=Vector2(minf(pos.x+12,size.x-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x-12),pos.y+5)
  draw_string(font,label_pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color('#4c4254'))
  pins.append({'id':spec.id,'pos':pos})
 var home=project(Vector2(0,0))
 draw_rect(Rect2(home-Vector2(6,6),Vector2(12,12)),Color('#806555'))
 draw_string(font,home+Vector2(10,-9),'Homegrove',HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color('#534551'))
 draw_circle(project(player),6,Color('#fff6d0'))
 draw_arc(project(player),7,0,TAU,20,Color('#6f5a82'),2,true)
 draw_string(font,Vector2(16,size.y-10),'N ↑   • You   ■ Home   ● Inspected   ● Uncharted',HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color('#665564'))
func _style():
 var s=StyleBoxFlat.new()
 s.bg_color=Color('#eee8cc')
 s.set_corner_radius_all(14)
 return s
func _gui_input(event):
 if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
  for pin in pins:
   if pin.pos.distance_to(event.position)<24:
    selected.emit(pin.id)
    accept_event()
    return
