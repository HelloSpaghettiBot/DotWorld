extends RefCounted
# Functions operate on the native home. The HTTP process only queues commands.
static func atomic_json(path,value):
	var file=FileAccess.open(path+'.tmp',FileAccess.WRITE)
	if not file: return false
	file.store_string(JSON.stringify(value))
	file.close()
	FileAccess.set_unix_permissions(path+'.tmp',384)
	return DirAccess.rename_absolute(path+'.tmp',path)==OK

static func snapshot(main):
	var markers=[]
	for marker in main.neighborhood.markers:
		markers.append({'id':marker.id,'label':marker.label,'x':marker.pos.x,'z':marker.pos.z})
	var landmarks=[]
	for landmark in main.neighborhood.scenery.landmarks:
		landmarks.append({'name':landmark.name,'x':landmark.position.x,'z':landmark.position.z})
	return {'region':'Homegrove Frontier','bounds':{'min_x':-512,'max_x':512,'min_z':-512,'max_z':512},'landmarks':landmarks,'active':main.neighborhood.active,'window_hidden':main.tray_hidden,'position':{'x':main.neighborhood.dot.position.x,'z':main.neighborhood.dot.position.z},'movement':main.neighborhood.movement_source,'activity':main.activity_view,'exploration_stops':main.neighborhood.exploration_stops.size(),'roaming':main.neighborhood.autonomy_enabled,'goal':main.world_goal,'markers':markers,'updated_at':Time.get_unix_time_from_system()}
