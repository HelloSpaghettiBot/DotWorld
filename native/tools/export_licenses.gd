extends SceneTree
func _initialize():
 var file=FileAccess.open('res://licenses/godot-engine.txt',FileAccess.WRITE)
 file.store_string(Engine.get_license_text()+'\n\nTHIRD-PARTY COPYRIGHTS\n'+JSON.stringify(Engine.get_copyright_info(),'  ')+'\n\nTHIRD-PARTY LICENSES\n'+JSON.stringify(Engine.get_license_info(),'  ')+'\n')
 file.close()
 quit()
