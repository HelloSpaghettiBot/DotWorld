extends Control
signal camera_changed(turn: float, tilt: float, zoom: float)
signal interact
const ACTIONS=['dot_left','dot_right','dot_up','dot_down']

static func movement():
 for action in ACTIONS:
  if not InputMap.has_action(action):return Vector2.ZERO
 return Input.get_vector('dot_left','dot_right','dot_up','dot_down')

func _ready():
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 for action in ACTIONS:
  if not InputMap.has_action(action):InputMap.add_action(action)
 var positions=[Vector2(40,674),Vector2(220,674),Vector2(130,584),Vector2(130,674)]
 var labels=['◀','▶','▲','▼']
 for i in range(4):
  var b=_button(labels[i],positions[i])
  var action=ACTIONS[i]
  b.button_down.connect(func():Input.action_press(action))
  b.button_up.connect(func():Input.action_release(action))
 for entry in [['↶',Vector2(1140,510),-0.25,0,0],['↷',Vector2(1235,510),0.25,0,0],['↑',Vector2(1140,600),0,0.12,0],['↓',Vector2(1235,600),0,-0.12,0],['+',Vector2(1140,690),0,0,-1],['−',Vector2(1235,690),0,0,1]]:
  var b=_button(entry[0],entry[1])
  b.pressed.connect(func():camera_changed.emit(entry[2],entry[3],entry[4]))
 var use=_button('Use',Vector2(1000,600))
 use.pressed.connect(func():interact.emit())

func _button(text, pos):
 var b=Button.new()
 b.text=text
 b.position=pos
 b.size=Vector2(86,80)
 b.focus_mode=Control.FOCUS_NONE
 b.add_theme_font_size_override('font_size',27)
 var style=StyleBoxFlat.new()
 style.bg_color=Color(0.15,0.13,0.24,0.65)
 style.border_color=Color(0.9,0.8,0.7,0.7)
 style.set_border_width_all(2)
 style.set_corner_radius_all(18)
 b.add_theme_stylebox_override('normal',style)
 add_child(b)
 return b

func _notification(what):
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_EXIT_TREE]:
  for action in ACTIONS:
   if InputMap.has_action(action):Input.action_release(action)
