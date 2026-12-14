extends SceneTree
var checked=0
var failed=0
func check(value,message):
	if value: checked+=1
	else:
		push_error(message)
		failed+=1
func _initialize(): call_deferred('run')
func run():
	var app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	app.neighborhood.autonomy_enabled=false
	app.state.world='home'
	app.at_neighborhood=true
	app._open('home')
	var avatar=app.neighborhood.dot
	var original_size=root.size
	var pending_before=app.pending.size()
	app.chat_request='a'.repeat(32)
	app.set_widget_mode(true)
	check(app.widget_mode and root.content_scale_size==Vector2i(480,640),'Widget uses a compact canvas')
	check(app.widget_shell.visible and not app.title_label.is_visible_in_tree(),'Compact controls replace the full HUD')
	check(app.neighborhood.active and app.neighborhood.dot==avatar,'Widget retains the live world and same character')
	check(app.chat_overlay.is_visible_in_tree() and app.chat_overlay.compact,'Same chat remains available in widget')
	check(app.chat_request=='a'.repeat(32),'Switching preserves the pending real-Dot request')
	check(app.neighborhood.compact_view,'Widget camera follows the world character')
	app.tray_ready=true
	app._hide_to_tray()
	check(app.widget_mode and app.tray_hidden and root.disable_3d,'Tray hide suspends drawing without abandoning widget mode')
	app._show_window()
	check(app.widget_mode and not app.tray_hidden and not root.disable_3d,'Tray restore returns to the same live widget')
	var saved=JSON.parse_string(FileAccess.get_file_as_string(app.data_dir.path_join('home.json')))
	check(saved.widget_mode and saved.chat_request==app.chat_request,'Widget and chat state persist together')
	app._widget_action('pin')
	check(not app.widget_pinned and not root.always_on_top,'Always-on-top can be disabled')
	app.state.food=25
	app.last_action=-1000
	app._widget_action('feed')
	check(app.state.food>25 and app.pending.size()==pending_before,'Widget care updates local progress without queuing a hosted sync')
	check(not app.outside_button.visible and app.widget_mode,'Care refresh keeps the full HUD hidden')
	app._widget_action('wardrobe')
	check(not app.widget_mode and app.panel.visible and app.tab=='wardrobe','Dress up expands into the full creator')
	check(root.size==original_size and root.content_scale_size==Vector2i(1440,960),'Full window geometry and canvas restore')
	check(app.chat_request=='a'.repeat(32),'Full game keeps the same pending conversation')
	app._go_home()
	app.set_widget_mode(true)
	check(app.room.visible and not app.neighborhood.active,'Room stays indoors when compacted')
	app.room._update_camera()
	check(app.room.compact_view and app.room.camera.position.distance_to(app.room.dot.position)<9,'Indoor widget camera focuses on Dot')
	app._widget_action('outside')
	check(app.neighborhood.active and app.widget_mode,'Widget can return to the outside world')
	app.set_widget_mode(false)
	app._open('home')
	app.state.world='puzzle'
	app._refresh()
	app.set_widget_mode(true)
	check(app.prism.active and app.prism.compact_view,'Puzzle world is preserved inside the widget')
	app.set_widget_mode(false)
	check(not app.prism.compact_view and app.prism.active,'Expand restores the puzzle camera without travelling home')
	app.chat_request=''
	app._save()
	# Recreate from the saved preferences to exercise actual restart restoration.
	app.set_widget_mode(true)
	app.queue_free()
	await process_frame
	app=load('res://main.tscn').instantiate()
	root.add_child(app)
	await process_frame
	check(app.widget_mode and not app.widget_pinned,'Restart restores widget and pin preferences')
	app.set_widget_mode(false)
	app.queue_free()
	await process_frame
	print('Standalone widget checks passed: ',checked)
	quit(1 if failed else 0)
