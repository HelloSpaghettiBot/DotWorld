extends RefCounted
# Authored content IDs and positions stay stable across saves/content updates.
const VERSION=1
const SITES=[
 {'id':'orchard','name':'Pippa’s Wild Orchard','x':-34.0,'z':38.0,'hint':'Southwest of the fountain','detail':'Wild berries shelter among the old orchard stones.'},
 {'id':'westwind','name':'Westwind Cottages','x':-90.0,'z':-64.0,'hint':'West road, then north','detail':'A quiet cottage stop with a seed parcel left for Pippa.'},
 {'id':'riverbend','name':'Riverbend Camp','x':94.0,'z':52.0,'hint':'Cross the east bridge and follow the camp trail','detail':'A riverside picnic stop. Mallow’s supplies belong on the table.'},
 {'id':'northwatch','name':'Northwatch Lodge','x':0.0,'z':-139.0,'hint':'Follow the north road','detail':'The lodge keeps a log of travelers and a sheltered reading bench.'},
 {'id':'lantern_grove','name':'The Four Lanterns','x':-46.0,'z':-88.0,'hint':'Branch east from Westwind toward the ruins','detail':'The stones remember a day: sunrise, growing leaves, flowing water, then violet dusk.'},
 {'id':'lookout','name':'Sunset Lookout','x':-76.0,'z':76.0,'hint':'Beyond the wild orchard','detail':'Take a breath above the meadow. A place for Dot to watch the clouds.'}
]
const QUESTS={
 'pippa':{'name':'Seeds for the neighborhood','description':'Accept Pippa’s request, collect a seed parcel at the Wild Orchard and Westwind, then return to Pippa.','reward':'Orchard planter · 20 XP · 12 petals','item':'orchard_planter'},
 'mallow':{'name':'A picnic at Riverbend','description':'Accept Mallow’s request, pick up the packed basket at the Homegrove market, deliver it to Riverbend, then return to Mallow.','reward':'Picnic keepsake · 20 XP · 12 petals','item':'picnic_keepsake'},
 'nori':{'name':'The first trail atlas','description':'Accept Nori’s request, inspect Westwind, Riverbend and Northwatch, then return to Nori. Opens the lantern puzzle and camp rest.','reward':'Trail atlas · 20 XP · 12 petals','item':'trail_atlas'}
}
const NEIGHBORS={'pippa':Vector2(-8,-6),'mallow':Vector2(9,-6),'nori':Vector2(-4,6)}
const LANTERNS=[{'id':'sunrise','name':'Sunrise','color':'#f1b75c','x':-50.0,'z':-94.0},{'id':'river','name':'River','color':'#79cfef','x':-42.0,'z':-94.0},{'id':'dusk','name':'Dusk','color':'#c49ce8','x':-42.0,'z':-86.0},{'id':'leaf','name':'Leaf','color':'#9fcb83','x':-50.0,'z':-86.0}]
const ORDER=['sunrise','leaf','river','dusk']
# Polylines are also used to clear foliage and paint the traversable trails.
const TRAILS=[
 [Vector2(-18,0),Vector2(-90,0),Vector2(-90,-64)],
 [Vector2(30,0),Vector2(94,0),Vector2(94,52)],
 [Vector2(-90,-64),Vector2(-90,-88),Vector2(-46,-88)],
 [Vector2(0,18),Vector2(0,38),Vector2(-34,38),Vector2(-76,38),Vector2(-76,76)]
]
static func site(id):
 for s in SITES:
  if s.id==id:return s
 return {}
static func point(spec):return Vector2(float(spec.x),float(spec.z))
static func ensure(s):
 if not s.get('chapter') is Dictionary:s.chapter={}
 var c=s.chapter
 c.version=VERSION
 if not c.get('landmarks') is Array:c.landmarks=[]
 if not c.get('quests') is Dictionary:c.quests={}
 if not c.get('seeds') is Array:c.seeds=[]
 if not c.get('lanterns') is Array:c.lanterns=[]
 c.picnic=str(c.get('picnic','none'))
 c.lantern_solved=bool(c.get('lantern_solved',false))
 for id in QUESTS:
  if not c.quests.has(id):c.quests[id]='available'
static func near(args,target):
 var pos=args.get('position',{})
 if not pos is Dictionary or not pos.has('x') or not pos.has('z'):return false
 var p=Vector2(float(pos.x),float(pos.z))
 return is_finite(p.x) and is_finite(p.y) and p.distance_to(target)<=3.0
static func ready(s,id):
 var c=s.chapter
 match id:
  'pippa':return c.seeds.has('orchard') and c.seeds.has('westwind')
  'mallow':return c.picnic=='delivered'
  'nori':return c.landmarks.has('westwind') and c.landmarks.has('riverbend') and c.landmarks.has('northwatch')
 return false
static func progress(s,id):
 var c=s.chapter
 match id:
  'pippa':return str(c.seeds.size())+'/2 seed parcels'
  'mallow':return {'none':'Pick up the basket at Homegrove market','carrying':'Deliver the basket to Riverbend','delivered':'Picnic delivered; return to Mallow'}.get(c.picnic,'Visit Mallow')
  'nori':
   var n=0
   for key in ['westwind','riverbend','northwatch']:
    if c.landmarks.has(key):n+=1
   return str(n)+'/3 settlements inspected'
 return ''
static func apply(s,action,args):
 ensure(s)
 var c=s.chapter
 var id=str(args.get('id',''))
 match action:
  'landmark':
   var spec=site(id)
   if spec.is_empty() or not near(args,point(spec)):return {'error':'Walk to the landmark sign to inspect it.'}
   if c.landmarks.has(id):return {'message':spec.detail+' · Already in your atlas.'}
   c.landmarks.append(id)
   return {'message':'Discovered '+spec.name+'! '+spec.detail}
  'quest_accept','quest_claim':
   if not QUESTS.has(id) or not near(args,NEIGHBORS[id]):return {'error':'Speak to that neighbor in Homegrove.'}
   if action=='quest_accept':
    if c.quests[id]!='available':return {'error':'This request is already in your journal.'}
    c.quests[id]='active'
    return {'message':'New request: '+QUESTS[id].name+'. Open Trails for directions.'}
   if c.quests[id]!='active' or not ready(s,id):return {'error':'Complete the request and return to your neighbor.'}
   c.quests[id]='completed'
   var item=QUESTS[id].item
   if not s.owned.has(item):s.owned.append(item)
   s.xp+=20
   s.coins+=12
   s.bond+=3
   if not s.achievements.has('quest_'+id):s.achievements.append('quest_'+id);s.coins+=10
   return {'message':'Request complete! '+QUESTS[id].reward+('. Camp rest and the lantern puzzle are now open.' if id=='nori' else '')}
  'seed_parcel':
   if not id in ['orchard','westwind'] or not near(args,point(site(id))+Vector2(-3,0)):return {'error':'Approach a seed parcel on the trail.'}
   if c.quests.pippa!='active':return {'error':'Ask Pippa about the seed parcels first.'}
   if c.seeds.has(id):return {'error':'This parcel is already packed for Pippa.'}
   c.seeds.append(id)
   return {'message':'Seed parcel packed · '+str(c.seeds.size())+'/2. Return to Pippa when both are collected.'}
  'picnic_pickup':
   if c.quests.mallow!='active' or c.picnic!='none' or not near(args,Vector2(12,4)):return {'error':'Accept Mallow’s request and collect the basket at the market.'}
   c.picnic='carrying'
   return {'message':'Picnic packed! Follow the east road across the bridge to Riverbend.'}
  'picnic_deliver':
   if c.quests.mallow!='active' or c.picnic!='carrying' or not near(args,point(site('riverbend'))+Vector2(4,0)):return {'error':'Bring Mallow’s packed basket to the Riverbend picnic table.'}
   c.picnic='delivered'
   return {'message':'A picnic for Riverbend! Return to Mallow for your keepsake.'}
  'camp_rest':
   if c.quests.nori!='completed' or not near(args,point(site('riverbend'))+Vector2(-4,4)):return {'error':'Finish Nori’s atlas request to open the camp rest stop.'}
   if s.energy>=100:return {'error':'Dot is already rested.'}
   s.energy=100
   return {'message':'Rested at Riverbend. Ready for the next trail!'}
  'lantern':
   var lamp={}
   for l in LANTERNS:
    if l.id==id:lamp=l
   if lamp.is_empty() or not near(args,point(lamp)):return {'error':'Approach a lantern to light it.'}
   if c.quests.nori!='completed':return {'error':'Finish Nori’s trail atlas before waking the lanterns.'}
   if c.lantern_solved:return {'error':'The grove is glowing. Its one-time treasure is already yours.'}
   if c.lanterns.size()>=ORDER.size():c.lanterns=[]
   if id!=ORDER[c.lanterns.size()]:
    c.lanterns=[]
    return {'message':'The lights fade. Read the stone: sunrise, leaves, river, then dusk.'}
   c.lanterns.append(id)
   if c.lanterns.size()<4:return {'message':lamp.name+' glows · '+str(c.lanterns.size())+'/4 lanterns.'}
   c.lantern_solved=true
   if not s.owned.has('grove_lantern'):s.owned.append('grove_lantern')
   s.inventory.crystals+=3
   s.xp+=30
   s.coins+=18
   if not s.achievements.has('lantern_grove'):s.achievements.append('lantern_grove');s.coins+=10
   return {'message':'The Four Lanterns awaken! +3 crystals, +30 XP and a Grove lantern for your room.'}
 return {'error':'Unknown trail action.'}
