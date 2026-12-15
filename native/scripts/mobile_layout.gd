extends RefCounted
# All dimensions are logical canvas units. The world fills the display;
# only interactive HUD elements are inset around notches and system gestures.
const DEFAULTS={'opacity':0.48,'scale':1.0,'inset':26.0,'sensitivity':1.0,'left_handed':false}

static func settings(value):
	var result=DEFAULTS.duplicate()
	if not value is Dictionary:return result
	for key in ['opacity','scale','inset','sensitivity']:
		if (value.get(key) is float or value.get(key) is int) and is_finite(float(value[key])):result[key]=float(value[key])
	result.opacity=clampf(result.opacity,0.2,0.9)
	result.scale=clampf(result.scale,0.75,1.3)
	result.inset=clampf(result.inset,14,80)
	result.sensitivity=clampf(result.sensitivity,0.4,2.0)
	result.left_handed=value.get('left_handed',false)==true
	return result

static func safe_rect(view_size,physical_size=Vector2.ZERO,physical_safe=Rect2()):
	var result=Rect2(Vector2.ZERO,view_size)
	if physical_size.x>0 and physical_size.y>0 and physical_safe.has_area():
		var factor=view_size/physical_size
		result=Rect2(physical_safe.position*factor,physical_safe.size*factor).intersection(result)
	return result.grow(-14)

static func controls(area,prefs):
	var s=settings(prefs)
	var radius=82.0*s.scale
	var action_radius=44.0*s.scale
	var left=area.position.x+s.inset
	var right=area.end.x-s.inset
	var bottom=area.end.y-s.inset
	var stick=Vector2(left+radius,bottom-radius)
	var use=Vector2(right-action_radius,bottom-action_radius-8)
	var bounce=use+Vector2(-92,-92)*s.scale
	if s.left_handed:
		stick.x=area.end.x-(stick.x-area.position.x)
		use.x=area.end.x-(use.x-area.position.x)
		bounce.x=area.end.x-(bounce.x-area.position.x)
	return {'stick':stick,'radius':radius,'use':use,'bounce':bounce,'action_radius':action_radius}
