extends RefCounted
const Chapter=preload('res://scripts/world_chapter.gd')
static func fresh():
	return {'name':'Dot','handle':'','linked':false,'xp':0,'coins':30,'bond':0,'food':80,'joy':80,'energy':80,'color':'#a6d9bd','hat':'bare','accessory':'none','owned':['bare','none','tuft','ribbon'],'furniture':[],'world':'home','x':0,'y':0,'visited':['home'],'discoveries':[],'inventory':{'berries':4,'grain':2,'mushrooms':0,'crystals':0},'counts':{'care':0,'explore':0,'puzzle':0,'battle':0,'cook':0,'moments':0,'arcade':0},'achievements':[],'moments':[],'challenge':null,'combat':null}
static func level(s): return 1+int(sqrt(float(s.xp)/25.0))
static func activity(original,action,args,catalog):
	var s = original.duplicate(true)
	if not s.has('memory'): s.memory=null
	if not s.has('garden'): s.garden=[]
	if not s.counts.has('memory'): s.counts.memory=0
	if not s.counts.has('harvest'): s.counts.harvest=0
	if not s.has('neighbors'): s.neighbors=[]
	for starter in ['tuft','ribbon']:
		if not s.owned.has(starter): s.owned.append(starter)
	Chapter.ensure(s)
	var message = ''
	match action:
		'prism_switch','prism_reset','prism_hint','prism_treasure':
			var result=preload('res://scripts/prism_rules.gd').apply(s,action,args)
			if result.has('error'):return result
			message=result.message
		'landmark','quest_accept','quest_claim','seed_parcel','picnic_pickup','picnic_deliver','camp_rest','lantern':
			var result=Chapter.apply(s,action,args)
			if result.has('error'):return result
			message=result.message
		'work_report':
			var task_id=str(args.get('task_id','')).strip_edges()
			var category=str(args.get('category',''))
			var summary=str(args.get('summary','')).strip_edges()
			if task_id.is_empty() or task_id.length()>100 or summary.is_empty() or summary.length()>240 or args.get('status')!='completed' or not category in ['research','development','communication','exploration']: return {'error':'Report a completed task with a category, stable task ID and short real summary.'}
			if not s.has('work_reports'): s.work_reports={}
			if not s.has('work_counts'): s.work_counts={}
			if s.work_reports.has(task_id): return {'state':s,'message':'This task was already recorded; no duplicate reward.'}
			s.work_reports[task_id]={'category':category,'summary':summary,'source':'dot_report','at':Time.get_unix_time_from_system()}
			s.work_counts[category]=int(s.work_counts.get(category,0))+1
			s.xp+=15
			s.coins+=6
			message='Dot-reported '+category+' task recorded. District progress: '+str(s.work_counts[category])+'.'
		'moment':
			var summary=str(args.get('summary','')).strip_edges()
			if summary.is_empty() or summary.length()>240: return {'error':'Describe a real shared milestone in 1–240 characters.'}
			for moment in s.moments:
				if moment.summary==summary: return {'error':'This milestone is already in your journal.'}
			var day=Time.get_date_string_from_system(true)
			var rewarded=s.get('lastMomentDay','')!=day
			s.moments.push_front({'summary':summary,'at':Time.get_unix_time_from_system(),'source':args.get('source','owner_report'),'rewarded':rewarded})
			if s.moments.size()>60: s.moments.resize(60)
			s.counts.moments+=1
			if rewarded:
				s.lastMomentDay=day
				s.xp+=15
				s.coins+=6
				s.bond+=3
			message='A real memory kept together. '+('Your daily milestone reward was earned.' if rewarded else 'Saved; today’s milestone reward was already earned.')
		'meet_neighbor':
			var neighbor=args.get('neighbor','')
			if not neighbor in ['pippa','mallow','nori']: return {'error':'Unknown neighbor.'}
			if not s.neighbors.has(neighbor):
				s.neighbors.append(neighbor)
				s.xp+=5
			message='A friendly face in your neighborhood.'
		'care':
			match args.kind:
				'feed':
					if s.inventory.berries<1 or s.food>=100: return {'error':'Dot has enough food, or needs more berries.'}
					s.inventory.berries-=1
					s.food=mini(100,s.food+20)
				'play':
					if s.energy<8 or s.joy>=100: return {'error':'Time for rest, or Dot is already delighted.'}
					s.energy-=8
					s.joy=mini(100,s.joy+18)
				'rest':
					if s.energy>=100: return {'error':'Dot is already rested.'}
					s.energy=mini(100,s.energy+30)
				_: return {'error':'Unknown care activity.'}
			s.bond+=1
			s.counts.care+=1
			s.xp+=5
			s.coins+=2
			message='A little moment, together.'
		'travel':
			if s.get('combat')!=null: return {'error':'Finish the battle before traveling.'}
			var found = args.world=='home'
			for w in catalog.worlds:
				if w.id==args.world:
					found=true
					if level(s)<w.level: return {'error':'This portal opens at level '+str(w.level)+'.'}
					if w.has('achievement') and not s.achievements.has(w.achievement): return {'error':'Earn the '+str(w.achievement)+' badge to open this path.'}
			if not found: return {'error':'Unknown world.'}
			s.world=args.world
			s.x=0
			s.y=0
			s.challenge=null
			if not s.visited.has(args.world):
				s.visited.append(args.world)
				s.xp+=10
			message='A new little adventure begins.'
		'move':
			if not s.world in ['meadow','moon']: return {'error':'Visit a gathering world first.'}
			if abs(int(args.get('dx',0)))+abs(int(args.get('dy',0)))!=1: return {'error':'Move one tile at a time.'}
			s.x+=int(args.dx)
			s.y+=int(args.dy)
			message='Follow your curiosity.'
		'gather':
			if not s.world in ['meadow','moon']: return {'error':'Visit a gathering world first.'}
			var key=s.world+':'+str(s.x)+':'+str(s.y)
			if s.discoveries.has(key): return {'error':'This spot is explored. Try somewhere new.'}
			if s.energy<4: return {'error':'Time for a rest at home.'}
			var ingredient='crystals' if s.world=='moon' else ['berries','grain','mushrooms'][absi(hash(key))%3]
			s.inventory[ingredient]+=2
			s.energy-=4
			s.food=maxi(0,s.food-2)
			s.discoveries.append(key)
			s.counts.explore+=1
			s.xp+=7
			s.coins+=3
			message='You found '+ingredient+'!'
		'buy','equip','decorate':
			var item={}
			for i in catalog.items:
				if i.id==args.item: item=i
			if item.is_empty(): return {'error':'Unknown item.'}
			if action=='buy':
				if item.get('quest_only',false):return {'error':'Earn this keepsake by completing its trail request.'}
				if s.owned.has(item.id): return {'error':'You already own this.'}
				if level(s)<item.level or s.coins<item.cost: return {'error':'Earn more petals or unlock this level first.'}
				s.coins-=item.cost
				s.owned.append(item.id)
			elif not s.owned.has(item.id): return {'error':'Bring this item home first.'}
			elif action=='equip':
				if item.slot=='furniture': return {'error':'Place furniture in your home.'}
				s[item.slot]=item.id
			else:
				if item.slot!='furniture': return {'error':'Only furniture can be placed in a room.'}
				if s.furniture.has(item.id): s.furniture.erase(item.id)
				else: s.furniture.append(item.id)
			message='A little more like you.'
		'profile':
			var new_name=str(args.get('name',s.name)).strip_edges()
			if new_name.is_empty() or new_name.length()>30: return {'error':'Choose a name of 1–30 characters.'}
			s.name=new_name
			var choices={'shape':['round','bean','squish'],'eyes':['round','sparkle','sleepy'],'marking':['plain','freckles','star','tummy'],'play_style':['curious','cozy','social','creative']}
			for key in choices:
				if args.has(key):
					if not args[key] in choices[key]: return {'error':'Unknown '+key+' choice.'}
					s[key]=args[key]
			for key in ['color','accent']:
				if args.has(key):
					if not args[key] is String or not Color.html_is_valid(args[key]): return {'error':'Choose a valid color.'}
					s[key]=args[key]
			s.color=args.get('color',s.color)
			if args.has('room_theme'):
				if not args.room_theme in ['lavender','rose','sage','sky']: return {'error':'Unknown room theme.'}
				s.room_theme=args.room_theme
			message='Your Dot, your way.'
		'cook':
			var recipe={}
			for r in catalog.recipes:
				if r.id==args.recipe: recipe=r
			if recipe.is_empty() or level(s)<recipe.level: return {'error':'That recipe is still locked.'}
			for ingredient in recipe.ingredients:
				if s.inventory[ingredient]<recipe.ingredients[ingredient]: return {'error':'Gather more '+ingredient+'.'}
			for ingredient in recipe.ingredients: s.inventory[ingredient]-=recipe.ingredients[ingredient]
			s.food=mini(100,s.food+recipe.food)
			s.xp+=recipe.xp
			s.coins+=4
			s.bond+=2
			s.counts.cook+=1
			message=recipe.name+' made with love.'
		'challenge':
			if s.world!='puzzle': return {'error':'Enter Prism Isles first.'}
			s.challenge={'a':randi_range(2,19),'b':randi_range(2,16)}
			message='A little spark of an idea.'
		'solve':
			if s.challenge==null or int(args.answer)!=s.challenge.a+s.challenge.b: return {'error':'Not quite. Try again.'}
			s.challenge=null
			s.counts.puzzle+=1
			s.inventory.crystals+=1
			s.xp+=12
			s.coins+=6
			message='Brilliant! A prism crystal for your collection.'
		'arcade':
			if s.energy<3: return {'error':'Time for a rest.'}
			s.energy-=3
			s.counts.arcade+=1
			if args.game=='fish':
				var ingredient=['berries','grain','mushrooms'].pick_random()
				s.inventory[ingredient]+=1
				s.xp+=4
				s.coins+=2
				message='A floating basket of '+ingredient+'!'
			else:
				var shell=randi_range(1,3)
				var win=int(args.get('choice',0))==shell
				s.xp+=8 if win else 2
				s.coins+=7 if win else 1
				message='A pearl! +7 petals.' if win else 'The pearl was in shell '+str(shell)+'.'
		'memory_start':
			if s.world!='memory': return {'error':'Visit the Petal Post Office first.'}
			if s.energy<4: return {'error':'Rest before a new memory board.'}
			if s.memory!=null: return {'error':'Finish this board first.'}
			s.energy-=4
			var deck=[0,0,1,1,2,2,3,3,4,4,5,5]
			deck.shuffle()
			s.memory={'deck':deck,'matched':[],'flipped':[],'turns':0}
			message='Find the matching keepsakes.'
		'memory_flip':
			if s.world!='memory' or s.memory==null: return {'error':'Start a memory board first.'}
			var index=int(args.get('index',-1))
			if index<0 or index>=12 or s.memory.matched.has(index): return {'error':'Choose a face-down card.'}
			if s.memory.flipped.size()==2: s.memory.flipped=[]
			if s.memory.flipped.has(index): return {'error':'Choose a different card.'}
			s.memory.flipped.append(index)
			if s.memory.flipped.size()==2:
				s.memory.turns+=1
				var first=s.memory.flipped[0]
				if s.memory.deck[first]==s.memory.deck[index]:
					s.memory.matched.append(first)
					s.memory.matched.append(index)
					message='A lovely match!'
				else: message='Remember those two for next time.'
			if s.memory.matched.size()==12:
				s.memory=null
				s.counts.memory+=1
				s.xp+=20
				s.coins+=12
				message='All the keepsakes are paired! +20 XP and 12 petals.'
		'plant':
			if s.world!='garden': return {'error':'Visit Homegrove Garden first.'}
			if s.garden.size()>=4: return {'error':'Your four garden pots are full.'}
			if s.inventory.berries<1: return {'error':'A berry is needed to plant.'}
			s.inventory.berries-=1
			s.garden.append({'growth':0})
			message='A tiny beginning. Tend it three times to grow berries.'
		'tend':
			if s.world!='garden': return {'error':'Visit Homegrove Garden first.'}
			var index=int(args.get('index',-1))
			if index<0 or index>=s.garden.size(): return {'error':'Choose a planted pot.'}
			if s.garden[index].growth>=3: return {'error':'This plant is ready to harvest.'}
			if s.energy<2: return {'error':'Time for a little rest.'}
			s.energy-=2
			s.garden[index].growth+=1
			message='A little water, a little love.'
		'harvest':
			if s.world!='garden': return {'error':'Visit Homegrove Garden first.'}
			var index=int(args.get('index',-1))
			if index<0 or index>=s.garden.size() or s.garden[index].growth<3: return {'error':'This plant needs more care before harvesting.'}
			s.garden.remove_at(index)
			s.inventory.berries+=4
			s.counts.harvest+=1
			s.xp+=10
			s.coins+=4
			message='Four fresh berries for your kitchen!'
		'battle':
			if s.world!='rpg' or s.energy<10 or s.get('combat')!=null: return {'error':'Enter Bramblewild and rest before adventuring.'}
			s.energy-=10
			s.combat={'name':'Bramble sprite','hp':22+level(s)*4,'maxHp':22+level(s)*4,'yourHp':30+level(s)*8,'yourMaxHp':30+level(s)*8,'turn':0}
			message='A woodland spirit wants to play!'
		'attack':
			if s.get('combat')==null: return {'error':'No battle is active.'}
			if args.move=='flee':
				s.combat=null
				message='Home is always there for you.'
			else:
				s.combat.hp-=3 if args.move=='guard' else 7+level(s)*2+randi_range(0,4)
				if s.combat.hp<=0:
					s.combat=null
					s.counts.battle+=1
					s.xp+=25
					s.coins+=15
					s.inventory.mushrooms+=2
					message='A new forest friend! +25 XP and 15 petals.'
				else:
					s.combat.yourHp-=2 if args.move=='guard' else randi_range(4,9)
					message='Dot sends a little spark!'
					if s.combat.yourHp<=0:
						s.combat=null
						s.world='home'
						message='Dot made it home safely. Time to rest.'
		_: return {'error':'This action needs a cloud connection.'}
	var earned=[]
	if s.counts.care>=1: earned.append('welcome')
	if s.counts.care>=10: earned.append('care')
	if s.counts.explore>=8: earned.append('explorer')
	if s.counts.puzzle>=5: earned.append('puzzle')
	if s.counts.battle>=3: earned.append('hero')
	if s.counts.cook>=3: earned.append('chef')
	if s.counts.moments>=1: earned.append('together')
	for item in catalog.items:
		if item.cost>0 and item.slot!='furniture' and s.owned.has(item.id):
			earned.append('style')
			break
	if s.furniture.size()>=2: earned.append('home')
	if s.visited.size()>=4: earned.append('traveler')
	if level(s)>=5: earned.append('level5')
	if s.counts.memory>=3: earned.append('memory')
	if s.counts.harvest>=3: earned.append('gardener')
	if s.neighbors.size()>=3: earned.append('neighbors')
	for id in earned:
		if not s.achievements.has(id):
			s.achievements.append(id)
			s.coins+=10
	return {'state':s,'message':message}
