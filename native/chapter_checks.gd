extends SceneTree
const Chapter=preload('res://scripts/world_chapter.gd')
const Local=preload('res://scripts/local_state.gd')
var main
var checked=0
func require(value,message):
 if not value:
  push_error(message)
  quit(1)
  assert(value,message)
 checked+=1
func _initialize():call_deferred('run')
func pause():await create_timer(0.84).timeout
func walk(id):
 main.neighborhood.cancel_route()
 require(main.neighborhood.approach(id,false,'Chapter verification'),'Reachable marker: '+id)
 # Exercise actual route following with an accelerated simulation step.
 var frames=0
 while not main.neighborhood.route.is_empty() and frames<1200:
  main.neighborhood._process(0.25)
  frames+=1
 require(main.neighborhood.route.is_empty(),'Arrive: '+id)
 var marker={}
 for m in main.neighborhood.markers:
  if m.id==id:marker=m
 require(not marker.is_empty() and Vector2(main.neighborhood.dot.position.x,main.neighborhood.dot.position.z).distance_to(Vector2(marker.pos.x,marker.pos.z))<0.1,'Physical arrival at '+id)
func use_target(id):
 walk(id)
 await pause()
 var result=await main._chapter_interact(id)
 require(not result.has('error'),'Use '+id+': '+str(result))
func run():
 main=load('res://scripts/main.gd').new()
 root.add_child(main)
 await process_frame
 main.neighborhood.autonomy_enabled=false
 main.state=Local.fresh()
 Chapter.ensure(main.state)
 main.state.world='home'
 main.at_neighborhood=true
 main._open('home')
 # Build all relevant detailed chunks first: late foliage must not block an entrance.
 for spec in Chapter.SITES:
  main.neighborhood.scenery.stream_at(Vector3(spec.x,0,spec.z))
  while not main.neighborhood.scenery.wanted.is_empty():main.neighborhood.scenery._build_chunk(main.neighborhood.scenery.wanted.pop_front())
 main.neighborhood.restore_position({'x':0,'z':6})
 for who in ['pippa','mallow','nori']:
  walk('npc:'+who)
  await pause()
  var result=await main._chapter_action('quest_accept',{'id':who})
  require(not result.has('error'),'Accept '+who)
 await use_target('picnic_pickup')
 await use_target('landmark:riverbend')
 await use_target('picnic_deliver')
 await use_target('landmark:northwatch')
 await use_target('landmark:westwind')
 await use_target('seed_parcel:westwind')
 await use_target('landmark:orchard')
 await use_target('seed_parcel:orchard')
 await use_target('landmark:lookout')
 for who in ['pippa','mallow','nori']:
  walk('npc:'+who)
  await pause()
  var result=await main._chapter_action('quest_claim',{'id':who})
  require(not result.has('error'),'Hand in '+who+': '+str(result))
 await use_target('landmark:lantern_grove')
 for id in Chapter.ORDER:await use_target('lantern:'+id)
 require(main.state.chapter.lantern_solved,'Lanterns completed through live interactions')
 main._open('trails')
 await process_frame
 require(main.panel.visible and main.neighborhood.visible,'Atlas over outside scene')
 main._save()
 var saved=JSON.parse_string(FileAccess.get_file_as_string(main.data_dir.path_join('home.json')))
 require(saved.state.chapter.landmarks.size()==6 and saved.state.chapter.lantern_solved,'Six landmarks and puzzle saved')
 for id in ['orchard_planter','picnic_keepsake','trail_atlas','grove_lantern']:
  var result=Local.activity(main.state,'decorate',{'item':id},main.catalog)
  require(not result.has('error'),'Place earned keepsake '+id)
  main.state=result.state
 main._go_home()
 await process_frame
 require(main.room.visible and main.room.extras.get_child_count()>=5,'Earned decorations built in room')
 await prism_chapter()
 print('CHAPTER ENGINE CHECKS PASSED: '+str(checked)+' route, arrival, quest, puzzle, placement and persistence checks')
 main._quit_application()

func prism_walk(id):
 main.prism.cancel_route()
 require(main.prism.approach(id,false),'Prism route '+id)
 var frames=0
 while not main.prism.route.is_empty() and frames<1500:
  main.prism._process(0.25)
  frames+=1
 require(main.prism.route.is_empty(),'Prism arrival '+id)
func prism_chapter():
 var Rules=preload('res://scripts/prism_rules.gd')
 main.state=Local.activity(main.state,'travel',{'world':'puzzle'},main.catalog).state
 main.prism.refresh(main.state)
 main.prism.restore_position()
 main._open('home')
 require(main.prism.visible and not main.room.visible and not main.neighborhood.visible,'Portal opens distinct puzzle world')
 require(not main.prism.approach('prism:switch:1:0',false),'Locked bridge cannot be walked across')
 for board in range(3):
  var answer=Rules.solution(int(main.state.prism.boards[board].mask))
  for index in answer:
   var id='prism:switch:'+str(board)+':'+str(index)
   prism_walk(id)
   await pause()
   var result=await main._prism_interact(id)
   require(not result.has('error'),'Prism actual switch '+id)
  require(main.state.prism.boards[board].cleared,'Court complete through world interaction')
 prism_walk('prism:treasure')
 await pause()
 var result=await main._prism_interact('prism:treasure')
 require(not result.has('error') and main.state.owned.has('prism_trophy'),'World treasure acquired')
 var prism_signature=main.prism.avatar_key
 main._open('achievements')
 require(main.prism.avatar_key==prism_signature,'Dot appearance remains consistent in portal world')
 require(main.prism.visible and not main.neighborhood.visible and not main.room.visible,'Menus retain puzzle world')
 main._save()
 var saved=JSON.parse_string(FileAccess.get_file_as_string(main.data_dir.path_join('home.json')))
 require(saved.state.prism.treasure and saved.state.prism.boards[2].cleared,'Prism reward and board state saved')
 await pause()
 await main._leave_prism()
 require(main.neighborhood.visible and main.state.world=='home','Return portal restores Homegrove')
