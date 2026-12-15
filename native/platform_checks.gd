extends SceneTree
var passed=0
var failed=0
func check(value,message):
 if not value:
  push_error(message)
  failed+=1
 else:passed+=1
func _initialize():call_deferred('run')
func run():
 var controls=preload('res://scripts/touch_controls.gd').new()
 root.add_child(controls)
 check(controls.geometry.has('stick') and controls.geometry.has('use'),'Analog movement and thumb actions are laid out')
 Input.action_press('dot_left')
 check(preload('res://scripts/touch_controls.gd').movement()==Vector2.LEFT,'Left pad drives shared movement')
 Input.action_press('dot_up')
 check(is_equal_approx(preload('res://scripts/touch_controls.gd').movement().length(),1),'Diagonal touch movement is normalized')
 controls._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
 check(preload('res://scripts/touch_controls.gd').movement()==Vector2.ZERO,'Focus loss releases held touch movement')
 controls.queue_free()
 var app=load('res://main.tscn').instantiate()
 root.add_child(app)
 await process_frame
 check(app.data_dir==OS.get_environment('DOTWORLD_DATA_DIR'),'QA data override remains private')
 app._open('connect')
 check(app.panel.visible,'Cross-platform connection/settings panel opens')
 app._open('settings')
 check(app.panel_body.get_child_count()>=3,'Settings retains an accessible Quit action')
 var yaw=app.neighborhood.camera_yaw
 app._open('home')
 app._touch_camera(0.25,0,0)
 check(is_equal_approx(app.neighborhood.camera_yaw,yaw+0.25),'Touch camera changes outdoor yaw')
 app._save()
 check(FileAccess.file_exists(app.data_dir.path_join('home.json')),'Device save reaches writable path')
 print('Platform input and persistence checks passed: ',passed)
 app.queue_free()
 quit(1 if failed else 0)
