extends SceneTree
const Local=preload('res://scripts/local_state.gd')
const Protocol=preload('res://scripts/dot_protocol.gd')
var passed=0
var failed=0
func check(value,message):
	if not value:
		push_error(message)
		failed+=1
		return
	passed+=1
func _initialize():
	var catalog=JSON.parse_string(FileAccess.get_file_as_string('res://assets/catalog.json'))
	var s=Local.fresh()
	var out=Local.activity(s,'care',{'kind':'feed'},catalog)
	check(out.state.food==100,'Feeding restores nourishment')
	check(out.state.inventory.berries==3,'Feeding consumes one berry')
	check(s.inventory.berries==4,'Input remains immutable')
	check(out.state.achievements.has('welcome'),'Care earns first badge')
	check(Local.activity(out.state,'care',{'kind':'feed'},catalog).has('error'),'Cannot feed a full Dot')
	check(Local.activity(s,'travel',{'world':'rpg'},catalog).has('error'),'Locked worlds reject travel')
	s=Local.activity(s,'travel',{'world':'meadow'},catalog).state
	out=Local.activity(s,'gather',{},catalog)
	check(out.state.discoveries.size()==1,'Gather records a tile')
	check(Local.activity(out.state,'gather',{},catalog).has('error'),'Gather cannot repeat same tile')
	s=Local.fresh()
	out=Local.activity(s,'buy',{'item':'leaf'},catalog)
	check(out.state.owned.has('leaf'),'Purchases grant ownership')
	check(Local.activity(out.state,'buy',{'item':'leaf'},catalog).has('error'),'Cannot buy same item twice')
	check(Local.activity(s,'equip',{'item':'wizard'},catalog).has('error'),'Cannot equip unowned outfit')
	out=Local.activity(out.state,'equip',{'item':'leaf'},catalog)
	check(out.state.hat=='leaf','Owned hat equips')
	out=Local.activity(s,'cook',{'recipe':'berries'},catalog)
	check(out.state.inventory.berries==2,'Recipe consumes ingredients')
	check(out.state.counts.cook==1,'Cooking counts for achievements')
	s=Local.fresh()
	s.xp=100
	s.world='puzzle'
	out=Local.activity(s,'challenge',{},catalog)
	var answer=int(out.state.challenge.a+out.state.challenge.b)
	check(Local.activity(out.state,'solve',{'answer':-100},catalog).has('error'),'Wrong puzzle answer cannot earn rewards')
	out=Local.activity(out.state,'solve',{'answer':answer},catalog)
	check(out.state.inventory.crystals==1,'Correct puzzle awards crystal')
	s.world='rpg'
	out=Local.activity(s,'battle',{},catalog)
	check(out.state.combat!=null,'Battle starts')
	check(out.state.energy==70,'Battle consumes energy')
	var rounds=0
	while out.state.combat!=null and rounds<20:
		out=Local.activity(out.state,'attack',{'move':'spark'},catalog)
		rounds+=1
	check(out.state.counts.battle==1,'Battle can be won')
	check(out.state.inventory.mushrooms==2,'Battle rewards ingredients')
	s=Local.fresh()
	check(Local.activity(s,'travel',{'world':'garden'},catalog).has('error'),'Garden requires first care achievement')
	s=Local.activity(s,'care',{'kind':'feed'},catalog).state
	s=Local.activity(s,'travel',{'world':'garden'},catalog).state
	check(s.world=='garden','Care unlocks garden through actual progression')
	var berries=s.inventory.berries
	s=Local.activity(s,'plant',{},catalog).state
	check(s.inventory.berries==berries-1,'Planting consumes a berry')
	check(Local.activity(s,'harvest',{'index':0},catalog).has('error'),'Unripe plants cannot be harvested')
	var energy=s.energy
	for i in range(3): s=Local.activity(s,'tend',{'index':0},catalog).state
	check(s.energy==energy-6,'Tending costs energy')
	check(Local.activity(s,'tend',{'index':0},catalog).has('error'),'Ripe plants reject excess tending')
	s=Local.activity(s,'harvest',{'index':0},catalog).state
	check(s.inventory.berries==berries+3 and s.garden.is_empty(),'Harvest awards four berries and consumes plant')
	check(Local.activity(s,'harvest',{'index':0},catalog).has('error'),'Harvest reward cannot repeat')
	for n in range(2):
		s=Local.activity(s,'plant',{},catalog).state
		for i in range(3): s=Local.activity(s,'tend',{'index':0},catalog).state
		s=Local.activity(s,'harvest',{'index':0},catalog).state
	check(s.achievements.has('gardener'),'Third harvest grants garden badge')
	s.xp=25
	s=Local.activity(s,'travel',{'world':'memory'},catalog).state
	s=Local.activity(s,'memory_start',{},catalog).state
	check(s.memory.deck.size()==12,'Memory board has twelve cards')
	check(Local.activity(s,'memory_start',{},catalog).has('error'),'Active board cannot be rerolled')
	check(Local.activity(s,'memory_flip',{'index':-1},catalog).has('error'),'Invalid memory card rejected')
	var board=s.memory.deck.duplicate()
	s=Local.activity(s,'memory_flip',{'index':0},catalog).state
	check(Local.activity(s,'memory_flip',{'index':0},catalog).has('error'),'Same card cannot be both halves of pair')
	var other=-1
	for i in range(1,12):
		if board[i]!=board[0]:
			other=i
			break
	s=Local.activity(s,'memory_flip',{'index':other},catalog).state
	check(s.memory.matched.is_empty() and s.memory.turns==1,'Mismatched pair gives no match or reward')
	var start_xp=s.xp
	for value in range(6):
		for i in range(12):
			if board[i]==value: s=Local.activity(s,'memory_flip',{'index':i},catalog).state
	check(s.memory==null and s.counts.memory==1,'Complete board ends once')
	check(s.xp==start_xp+20,'Complete board awards advertised XP once')
	check(Local.activity(s,'memory_flip',{'index':0},catalog).has('error'),'Completed board cannot award again')
	check(Local.activity(s,'move',{'dx':99,'dy':0},catalog).has('error'),'Invalid movement rejected')
	var id='a'.repeat(32)
	var reply={'source':'actual_chatgpt_dot','request_id':id,'text':'A real reply'}
	check(Protocol.accept_reply(reply,id),'Matching actual-Dot response accepted')
	check(not Protocol.accept_reply(reply,'b'.repeat(32)),'Reply for another request rejected')
	check(not Protocol.accept_reply(reply,''),'Unsolicited or cancelled response rejected')
	reply.source='game_script'
	check(not Protocol.accept_reply(reply,id),'Scripted game text cannot be labeled actual Dot')
	reply.source='actual_chatgpt_dot'
	reply.text='   '
	check(not Protocol.accept_reply(reply,id),'Empty response rejected')
	s=Local.fresh()
	for neighbor in ['pippa','mallow','nori']: s=Local.activity(s,'meet_neighbor',{'neighbor':neighbor},catalog).state
	check(s.achievements.has('neighbors'),'Meeting all neighbors earns badge')
	var previous=s.xp
	var petals=s.coins
	s=Local.activity(s,'meet_neighbor',{'neighbor':'pippa'},catalog).state
	check(s.xp==previous and s.coins==petals,'Repeat neighbor greeting cannot farm rewards')
	check(Local.activity(s,'meet_neighbor',{'neighbor':'missing'},catalog).has('error'),'Unknown neighbor rejected')
	s=Local.fresh()
	s=Local.activity(s,'moment',{'summary':'Completed our real project together.'},catalog).state
	check(s.achievements.has('together') and s.moments[0].source=='owner_report','Reported milestone earns together badge with truthful source')
	check(Local.activity(s,'moment',{'summary':'Completed our real project together.'},catalog).has('error'),'Duplicate milestone cannot award again')
	previous=s.xp
	s=Local.activity(s,'moment',{'summary':'Another real shared accomplishment.'},catalog).state
	check(s.xp==previous and not s.moments[0].rewarded,'Second daily report saves without repeated XP')
	s=Local.fresh()
	var appearance={'shape':'bean','eyes':'sparkle','marking':'star','accent':'#efcc85','name':'Clover'}
	s=Local.activity(s,'profile',appearance,catalog).state
	check(s.shape=='bean' and s.marking=='star' and s.name=='Clover','Starter appearance persists in character state')
	check(s.coins==30 and not s.achievements.has('style'),'Free customization costs nothing and does not award purchased-outfit badge')
	s=Local.activity(s,'equip',{'item':'ribbon'},catalog).state
	check(s.hat=='ribbon','Starter adornment is immediately available')
	check(Local.activity(s,'profile',{'shape':'unknown'},catalog).has('error'),'Unknown silhouette rejected')
	check(Local.activity(s,'profile',{'name':'   '},catalog).has('error'),'Empty name rejected')
	check(Local.activity(s,'profile',{'accent':'no-color'},catalog).has('error'),'Invalid appearance color rejected')
	var navigation=preload('res://scripts/world_navigation.gd').new()
	check(not navigation.walkable(Vector2(0,-12.0)),'House footprint blocks movement')
	check(navigation.route(Vector2(0,2.5),Vector2(0,-12.0)).is_empty(),'Clicking inside a house cannot route through walls')
	var path=navigation.route(Vector2(0,2.5),Vector2(0,-3.5))
	check(not path.is_empty(),'A route exists around courtyard fountain')
	var valid=true
	for point in path:
		if not navigation.walkable(point): valid=false
	check(valid,'All path waypoints avoid solid obstacles')
	check(navigation.walkable(Vector2(450,450)),'Continuous world reaches far beyond the village')
	check(not navigation.walkable(Vector2(520,0)),'World boundary is enforced')
	check(not navigation.walkable(Vector2(62+sin(20*0.018)*12,20)),'River blocks walking outside bridges')
	check(navigation.walkable(Vector2(62,0)),'Physical bridge permits crossing')
	var report={'task_id':'test-task','category':'development','summary':'A genuinely reported completed task.','status':'completed'}
	s=Local.activity(s,'work_report',report,catalog).state
	previous=s.xp
	s=Local.activity(s,'work_report',report,catalog).state
	check(s.xp==previous and s.work_counts.development==1,'Repeated work task ID cannot grow districts or reward twice')
	report.status='working'
	check(Local.activity(s,'work_report',report,catalog).has('error'),'Unfinished work cannot claim completion rewards')
	var live=preload('res://scripts/dot_activity.gd').new()
	var task={'task_id':'real-task','category':'development','summary':'Building a feature','status':'working','sequence':1}
	check(not live.report(task,1000).has('error'),'A genuine working report is accepted')
	check(live.presentation(1001).mode=='working','Working avatar follows the reported task')
	check(live.presentation(1181).mode=='exploring' and live.presentation(1181).connection=='stale','Lost heartbeat expires without claiming task completion')
	task.sequence=2
	check(not live.report(task,1190).has('error') and live.presentation(1191).mode=='working','A new heartbeat resumes a stale activity')
	task.sequence=1
	check(live.report(task,1192).has('error'),'An older update cannot overwrite progress')
	task.sequence=3
	task.status='waiting'
	live.report(task,1193)
	check(live.presentation(1194).mode=='waiting','Waiting for owner is distinct from active work')
	task.sequence=4
	task.status='completed'
	live.report(task,1195)
	check(live.presentation(1196).mode=='celebrating','Completion produces a finite celebration')
	check(live.presentation(1210).mode=='exploring','Exploration returns after the celebration')
	task.sequence=5
	task.status='working'
	check(live.report(task,1211).has('error'),'A delayed heartbeat cannot revive an ended task')
	var second={'task_id':'second','category':'research','summary':'Reading sources','status':'working','sequence':1}
	live.report(second,1212)
	var third=second.duplicate()
	third.task_id='third'
	third.category='communication'
	live.report(third,1213)
	check(live.presentation(1214).active_count==2,'Concurrent reports retain both tasks')
	third.status='cancelled'
	third.sequence=2
	live.report(third,1215)
	check(live.presentation(1216).task_id=='second','Ending one task leaves other active work visible')
	var restored=preload('res://scripts/dot_activity.gd').new()
	restored.restore(live.tasks)
	check(restored.presentation(1216).task_id=='second','Activity survives a native save restore')
	check(restored.presentation(900).mode!='working','Clock rollback cannot make old work fresh indefinitely')
	check(live.report({'task_id':'missing-start','category':'research','summary':'Done','status':'completed','sequence':1},1300).has('error'),'Unknown work cannot jump directly to a finished activity')

	var Chapter=preload('res://scripts/world_chapter.gd')
	s=Local.fresh()
	var original=s.duplicate(true)
	check(Local.activity(s,'quest_accept',{'id':'pippa'},catalog).has('error'),'Trail requests require physical neighbor proximity')
	check(s==original,'Failed chapter action leaves original save unchanged')
	var chapter_action=func(source,action,key,point):return Local.activity(source,action,{'id':key,'position':{'x':point.x,'z':point.y}},catalog)
	out=chapter_action.call(s,'landmark','westwind',Vector2.ZERO)
	check(out.has('error'),'Cannot inspect a faraway landmark through a menu')
	out=chapter_action.call(s,'landmark','missing',Vector2.ZERO)
	check(out.has('error'),'Unknown landmark cannot grow discovery ledger')
	out=chapter_action.call(s,'seed_parcel','orchard',Vector2(-37,38))
	check(out.has('error'),'Seed parcels require Pippa request acceptance')
	for who in ['pippa','mallow','nori']:
		s=chapter_action.call(s,'quest_accept',who,Chapter.NEIGHBORS[who]).state
		check(chapter_action.call(s,'quest_accept',who,Chapter.NEIGHBORS[who]).has('error'),'Request cannot restart: '+who)
	check(chapter_action.call(s,'quest_claim','nori',Chapter.NEIGHBORS.nori).has('error'),'Nori request requires all three actual inspections')
	for key in ['orchard','westwind']:
		s=chapter_action.call(s,'seed_parcel',key,Chapter.point(Chapter.site(key))+Vector2(-3,0)).state
		check(chapter_action.call(s,'seed_parcel',key,Chapter.point(Chapter.site(key))+Vector2(-3,0)).has('error'),'Parcel cannot be collected twice')
	check(chapter_action.call(s,'quest_claim','pippa',Vector2.ZERO).has('error'),'Completed request still needs neighbor hand-in')
	s=chapter_action.call(s,'quest_claim','pippa',Chapter.NEIGHBORS.pippa).state
	check(s.owned.has('orchard_planter') and s.chapter.quests.pippa=='completed','Pippa hand-in grants earned furniture')
	check(chapter_action.call(s,'quest_claim','pippa',Chapter.NEIGHBORS.pippa).has('error'),'Completed hand-in cannot pay twice')
	check(Local.activity(Local.fresh(),'buy',{'item':'trail_atlas'},catalog).has('error'),'Quest keepsakes cannot be bought for zero petals')
	check(chapter_action.call(s,'picnic_deliver','',Vector2(98,52)).has('error'),'Picnic cannot be delivered before pickup')
	s=chapter_action.call(s,'picnic_pickup','',Vector2(12,4)).state
	check(chapter_action.call(s,'picnic_pickup','',Vector2(12,4)).has('error'),'Basket cannot be packed twice')
	s=chapter_action.call(s,'picnic_deliver','',Vector2(98,52)).state
	s=chapter_action.call(s,'quest_claim','mallow',Chapter.NEIGHBORS.mallow).state
	check(s.owned.has('picnic_keepsake'),'Mallow delivery and return grant keepsake')
	check(chapter_action.call(s,'camp_rest','',Vector2(90,56)).has('error'),'Camp service is gated behind Nori request')
	check(chapter_action.call(s,'lantern','sunrise',Vector2(-50,-94)).has('error'),'Lantern puzzle has its advertised quest gate')
	var xp_before=s.xp
	for key in ['westwind','riverbend','northwatch']:
		var position=Chapter.point(Chapter.site(key))
		s=chapter_action.call(s,'landmark',key,position).state
		s=chapter_action.call(s,'landmark',key,position).state
	check(s.chapter.landmarks.size()==3 and s.xp==xp_before,'Inspections persist once and never farm XP')
	var restored_chapter=JSON.parse_string(JSON.stringify(s))
	Chapter.ensure(restored_chapter)
	check(Chapter.ready(restored_chapter,'nori'),'Quest progress survives JSON save round trip')
	s=chapter_action.call(restored_chapter,'quest_claim','nori',Chapter.NEIGHBORS.nori).state
	check(s.owned.has('trail_atlas') and s.achievements.has('quest_nori'),'Nori completion grants atlas and badge')
	s.energy=40
	xp_before=s.xp
	s=chapter_action.call(s,'camp_rest','',Vector2(90,56)).state
	check(s.energy==100 and s.xp==xp_before,'Camp restores energy without care XP farming')
	check(chapter_action.call(s,'camp_rest','',Vector2(90,56)).has('error'),'Full-energy camp rest cannot loop')
	s=chapter_action.call(s,'lantern','sunrise',Vector2(-50,-94)).state
	s=chapter_action.call(s,'lantern','river',Vector2(-42,-94)).state
	check(s.chapter.lanterns.is_empty(),'Wrong lantern order visibly resets progress')
	for lamp_id in Chapter.ORDER:
		for lamp in Chapter.LANTERNS:
			if lamp.id==lamp_id:s=chapter_action.call(s,'lantern',lamp_id,Chapter.point(lamp)).state
	check(s.chapter.lantern_solved and s.owned.has('grove_lantern') and s.inventory.crystals==3,'Complete physical lantern sequence grants treasure')
	check(chapter_action.call(s,'lantern','sunrise',Vector2(-50,-94)).has('error'),'Solved lantern sequence cannot pay twice')
	s=Local.activity(s,'decorate',{'item':'grove_lantern'},catalog).state
	check(s.furniture.has('grove_lantern'),'Quest furniture uses normal placement and save state')

	var Prism=preload('res://scripts/prism_rules.gd')
	s=Local.fresh()
	s.xp=25
	s=Local.activity(s,'travel',{'world':'puzzle'},catalog).state
	Prism.ensure(s)
	check(Prism.toggle_mask(0)==11 and Prism.toggle_mask(4)==186,'Prism switch flips itself and orthogonal neighbors only')
	check(Local.activity(s,'prism_switch',{'board':0,'index':0,'position':{'x':100,'z':100}},catalog).has('error'),'Prism switches require actual proximity')
	check(Local.activity(s,'prism_switch',{'board':1,'index':0,'position':{'x':-21,'z':-37}},catalog).has('error'),'Locked court rejects early interaction')
	check(Local.activity(s,'prism_treasure',{'position':{'x':0,'z':-70}},catalog).has('error'),'Star vault requires all three completed courts')
	for court in range(3):
		var start_mask=int(s.prism.boards[court].mask)
		var prism_start_xp=s.xp
		var reset_position=Prism.CENTERS[court]+Vector2(6,5)
		out=Local.activity(s,'prism_reset',{'board':court,'position':{'x':reset_position.x,'z':reset_position.y}},catalog)
		check(not out.has('error') and out.state.prism.boards[court].mask==start_mask and out.state.xp==s.xp,'Reset is physical and grants no reward')
		var prism_answer=Prism.solution(start_mask)
		check(not prism_answer.is_empty(),'Authored court has a deterministic solution: '+str(court))
		var prism_point=Prism.CENTERS[court]+Vector2(-6,5)
		out=Local.activity(s,'prism_hint',{'board':court,'position':{'x':prism_point.x,'z':prism_point.y}},catalog)
		check(not out.has('error') and out.state.xp==prism_start_xp and out.state.prism.boards[court].mask==start_mask,'Hint changes no rewards or switches')
		for i in prism_answer:
			prism_point=Prism.switch_position(court,i)
			out=Local.activity(s,'prism_switch',{'board':court,'index':i,'position':{'x':prism_point.x,'z':prism_point.y}},catalog)
			check(not out.has('error'),'Legitimate prism switch succeeds')
			s=out.state
		check(s.prism.boards[court].cleared and s.xp==prism_start_xp+15,'Court completes and rewards once')
		prism_point=Prism.switch_position(court,0)
		check(Local.activity(s,'prism_switch',{'board':court,'index':0,'position':{'x':prism_point.x,'z':prism_point.y}},catalog).has('error'),'Cleared court cannot pay again')
		s=JSON.parse_string(JSON.stringify(s))
	s=Local.activity(s,'prism_treasure',{'position':{'x':0,'z':-70}},catalog).state
	check(s.prism.treasure and s.owned.has('prism_trophy') and s.inventory.crystals==6,'Three courts and vault grant persistent earned treasure')
	check(Local.activity(s,'prism_treasure',{'position':{'x':0,'z':-70}},catalog).has('error'),'Star vault cannot pay twice')
	s.world='home'
	check(Local.activity(s,'prism_hint',{'board':0},catalog).has('error'),'Home cannot interact with remote Prism objects')
	print('Native gameplay checks passed: '+str(passed))
	quit(1 if failed else 0)
