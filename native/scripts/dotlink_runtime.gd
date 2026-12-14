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
	var in_prism=main.prism.active
	var space=main.prism if in_prism else main.neighborhood
	for marker in space.markers:
		markers.append({'id':marker.id,'label':marker.label,'x':marker.pos.x,'z':marker.pos.z})
	var landmarks=[]
	for landmark in main.neighborhood.scenery.landmarks:
		landmarks.append({'name':landmark.name,'x':landmark.position.x,'z':landmark.position.z})
	return {'region':'Prism Isles' if in_prism else 'Homegrove Frontier','bounds':{'min_x':-512,'max_x':512,'min_z':-512,'max_z':512},'landmarks':landmarks,'trail_chapter':{'landmarks':main.state.chapter.landmarks,'quests':main.state.chapter.quests,'progress':{'pippa':preload('res://scripts/world_chapter.gd').progress(main.state,'pippa'),'mallow':preload('res://scripts/world_chapter.gd').progress(main.state,'mallow'),'nori':preload('res://scripts/world_chapter.gd').progress(main.state,'nori')},'lantern_solved':main.state.chapter.lantern_solved},'prism':{'boards':main.state.prism.boards,'treasure':main.state.prism.treasure},'active':space.active,'window_hidden':main.tray_hidden,'position':{'x':space.dot.position.x,'z':space.dot.position.z},'movement':('Moving' if not main.prism.route.is_empty() else 'Idle') if in_prism else main.neighborhood.movement_source,'activity':main.activity_view,'exploration_stops':main.neighborhood.exploration_stops.size(),'roaming':main.neighborhood.autonomy_enabled,'goal':main.world_goal,'markers':markers,'updated_at':Time.get_unix_time_from_system()}
