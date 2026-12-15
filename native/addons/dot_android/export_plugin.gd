@tool
extends EditorPlugin
var exporter

func _enter_tree():
	exporter=DotAndroidExport.new()
	add_export_plugin(exporter)

func _exit_tree():
	remove_export_plugin(exporter)
	exporter=null

class DotAndroidExport extends EditorExportPlugin:
	func _supports_platform(platform):return platform is EditorExportPlatformAndroid
	func _get_name():return 'DotWorldBridge'
	func _get_android_libraries(_platform,_debug):return PackedStringArray(['dot_android/bin/DotWorldBridge.aar'])
