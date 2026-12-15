extends SceneTree
const Layout=preload('res://scripts/mobile_layout.gd')
const Touch=preload('res://scripts/touch_controls.gd')
var passed=0
var failed=0
var camera_events=[]
var use_count=0
var taps=[]

func check(value,message):
	if value:passed+=1
	else:
		push_error(message)
		failed+=1

func touch(index,point,pressed,canceled=false):
	var event=InputEventScreenTouch.new()
	event.index=index
	event.position=root.get_final_transform()*point
	event.pressed=pressed
	event.canceled=canceled
	Input.parse_input_event(event)
	await process_frame

func drag(index,point,relative):
	var event=InputEventScreenDrag.new()
	event.index=index
	event.position=root.get_final_transform()*point
	event.relative=root.get_final_transform().basis_xform(relative)
	Input.parse_input_event(event)
	await process_frame

func _initialize():call_deferred('run')
func run():
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1440,900)]:
		var area=Layout.safe_rect(size)
		for scale in [0.75,1.0,1.3]:
			for left_handed in [false,true]:
				var geometry=Layout.controls(area,{'scale':scale,'left_handed':left_handed,'inset':80})
				check(area.encloses(Rect2(geometry.stick-Vector2.ONE*geometry.radius,Vector2.ONE*geometry.radius*2)),'Stick remains in safe area')
				for key in ['use','bounce']:
					check(area.encloses(Rect2(geometry[key]-Vector2.ONE*geometry.action_radius,Vector2.ONE*geometry.action_radius*2)),'Actions remain in safe area')
	var notched=Layout.safe_rect(Vector2(1600,720),Vector2(2400,1080),Rect2(90,0,2280,1050))
	check(notched.position.x>60 and notched.end.y<700,'Physical notch/gesture area converts into canvas coordinates')
	check(Layout.settings({'opacity':-1,'scale':100,'sensitivity':INF}).opacity==0.2,'Malformed preference is clamped')
	var app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	await process_frame
	check(app.mobile_mode,'Mobile preview enables actual mobile HUD')
	app.neighborhood.autonomy_enabled=false
	app._open('home')
	app._layout_mobile_ui()
	var controls=app.touch_controls
	controls.camera_changed.connect(func(turn,tilt,zoom):camera_events.append(Vector3(turn,tilt,zoom)))
	controls.interact.connect(func():use_count+=1)
	controls.world_tapped.connect(func(point):taps.append(point))
	var stick=controls.geometry.stick
	var radius=controls.geometry.radius
	await touch(0,stick,true)
	await drag(0,stick+Vector2(radius*0.5,0),Vector2(radius*0.5,0))
	check(Touch.movement().x>0.4 and Touch.movement().x<0.7,'Stick preserves analog movement strength')
	var look=app.mobile_safe.get_center()+Vector2(160,0)
	await touch(1,look,true)
	await drag(1,look+Vector2(50,10),Vector2(50,10))
	check(not camera_events.is_empty() and camera_events[-1].x<0,'Second finger rotates camera while moving')
	check(Touch.movement().x>0.4,'Camera touch leaves stick held')
	await touch(1,look+Vector2(50,10),false)
	check(taps.is_empty(),'Camera drag never creates tap-to-walk')
	await touch(0,stick,false)
	check(Touch.movement()==Vector2.ZERO,'Releasing stick stops movement')
	var use=controls.geometry.use
	await touch(0,use,true)
	await touch(0,use,false,true)
	check(use_count==0,'Android canceled action cannot activate')
	await touch(0,use,true)
	await touch(0,use,false)
	check(use_count==1,'Action button emits once')
	await touch(0,look,true)
	await touch(1,look+Vector2(100,0),true)
	await drag(1,look+Vector2(150,0),Vector2(50,0))
	check(camera_events[-1].z<0,'Spreading two fingers zooms in')
	await touch(0,look,false)
	await touch(1,look+Vector2(150,0),false)
	check(taps.is_empty(),'Pinch fingers never activate world taps')
	await touch(0,stick,true)
	await drag(0,stick+Vector2(radius,0),Vector2(radius,0))
	app._open('menu')
	check(Touch.movement()==Vector2.ZERO and controls.blocked,'Opening menu cancels held movement immediately')
	app._open('home')
	app.mobile_preferences.opacity=0.35
	app.mobile_preferences.left_handed=true
	app._save()
	var saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(saved.mobile_controls.opacity==0.35 and saved.mobile_controls.left_handed,'Touch preferences persist in existing local save')
	app.mobile_preferences=Layout.DEFAULTS.duplicate()
	app._layout_mobile_ui()
	if DisplayServer.get_name()!='headless':
		for dimensions in [Vector2i(1280,720),Vector2i(1600,720)]:
			root.size=dimensions
			await process_frame
			app._layout_mobile_ui()
			await create_timer(1).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(app.data_dir.path_join('mobile-'+str(dimensions.x)+'.png'))
		app._open('settings')
		await create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(app.data_dir.path_join('mobile-settings.png'))
	app.queue_free()
	await process_frame
	print('Mobile layout/input checks: ',passed,' passed, ',failed,' failed.')
	quit(1 if failed else 0)
