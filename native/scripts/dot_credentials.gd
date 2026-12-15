extends RefCounted
# Credentials never enter home.json, exports, command arguments or log output.
# Android uses a non-exportable Keystore key. Desktop persistence is opt-in,
# encrypted with a player passphrase and unlocked once per game session.
const FILE='private-dot-connection.dat'

static func android_store():
	# Use the documented plugin singleton lookup. This plugin version is
	# bundled, built and tested together with the script.
	return OS.has_feature('android') and Engine.has_singleton('DotWorldBridge')

static func valid(value):
	return value is Dictionary and preload('res://scripts/dot_tunnel.gd').valid_id(value.get('tunnel_id')) and value.get('key') is String and value.key.length()>=20 and value.key.length()<=512 and not '\n' in value.key and not '\r' in value.key

static func load_saved(directory,passphrase=''):
	var value
	if android_store():
		value=JSON.parse_string(Engine.get_singleton('DotWorldBridge').loadConnection())
	else:
		if passphrase.is_empty() or not FileAccess.file_exists(directory.path_join(FILE)):return {}
		var file=FileAccess.open_encrypted_with_pass(directory.path_join(FILE),FileAccess.READ,passphrase)
		if not file:return {}
		if file.get_length()>4096:return {}
		value=JSON.parse_string(file.get_as_text())
	return value if valid(value) else {}

static func save(directory,identity,key,passphrase=''):
	var value={'tunnel_id':identity,'key':key}
	if not valid(value):return false
	if android_store():return Engine.get_singleton('DotWorldBridge').saveConnection(identity,key)
	if passphrase.length()<16 or passphrase.length()>256:return false
	var path=directory.path_join(FILE)
	var file=FileAccess.open_encrypted_with_pass(path+'.tmp',FileAccess.WRITE,passphrase)
	if not file:return false
	file.store_string(JSON.stringify(value))
	file.close()
	FileAccess.set_unix_permissions(path+'.tmp',384)
	return DirAccess.rename_absolute(path+'.tmp',path)==OK

static func exists(directory):
	if android_store():return not load_saved(directory).is_empty()
	return FileAccess.file_exists(directory.path_join(FILE))

static func forget(directory):
	if android_store():return Engine.get_singleton('DotWorldBridge').forgetConnection()
	var path=directory.path_join(FILE)
	return not FileAccess.file_exists(path) or DirAccess.remove_absolute(path)==OK
