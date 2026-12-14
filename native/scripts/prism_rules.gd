extends RefCounted
const GOAL=511
const CENTERS=[Vector2(0,-16),Vector2(-18,-34),Vector2(16,-52)]
const NAMES=['The First Spark','Echoes Across Stone','The Ninefold Crown']
const SCRAMBLES=[[0,4],[1,3,8],[0,2,4,7]]
const VAULT=Vector2(0,-70)
static func toggle_mask(index):
 var result=0
 var x=index%3
 var z=int(index/3)
 for offset in [Vector2i(0,0),Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
  var p=Vector2i(x,z)+offset
  if p.x>=0 and p.x<3 and p.y>=0 and p.y<3:result|=1<<(p.y*3+p.x)
 return result
static func initial(board):
 var mask=GOAL
 for index in SCRAMBLES[board]:mask^=toggle_mask(index)
 return mask
static func ensure(s):
 if not s.get('prism') is Dictionary:s.prism={}
 var p=s.prism
 p.version=1
 if not p.get('boards') is Array or p.boards.size()!=3:
  p.boards=[]
  for i in range(3):p.boards.append({'mask':initial(i),'cleared':false,'moves':0})
 if not p.get('position') is Dictionary:p.position={'x':0,'z':3}
 p.treasure=bool(p.get('treasure',false))
static func switch_position(board,index):return CENTERS[board]+Vector2((index%3-1)*3,(int(index/3)-1)*3)
static func near(args,p):
 var v=args.get('position',{})
 if not v is Dictionary or not v.has('x') or not v.has('z'):return false
 var pos=Vector2(float(v.x),float(v.z))
 return is_finite(pos.x) and is_finite(pos.y) and pos.distance_to(p)<=1.8
static func open(s,board):
 if board<0 or board>=3:return false
 return board==0 or s.prism.boards[board-1].cleared
static func solution(mask):
 # Only 512 combinations; choose the shortest deterministic solution.
 var best=[]
 var length=10
 for combination in range(512):
  var value=mask
  var presses=[]
  for i in range(9):
   if combination&(1<<i):value^=toggle_mask(i);presses.append(i)
  if value==GOAL and presses.size()<length:best=presses;length=presses.size()
 return best
static func apply(s,action,args):
 ensure(s)
 if s.world!='puzzle':return {'error':'Enter Prism Isles to use its ruins.'}
 if action=='prism_treasure':
  for b in s.prism.boards:
   if not b.cleared:return {'error':'Light all three courts to open the star vault.'}
  if not near(args,VAULT):return {'error':'Walk to the star vault to claim its treasure.'}
  if s.prism.treasure:return {'error':'This chapter’s treasure is already yours.'}
  s.prism.treasure=true
  if not s.owned.has('prism_trophy'):s.owned.append('prism_trophy')
  if not s.achievements.has('prism_chapter'):s.achievements.append('prism_chapter');s.coins+=10
  s.xp+=35
  s.coins+=20
  s.inventory.crystals+=3
  return {'message':'The Star Vault opens! A Prism keepsake, 3 crystals, 35 XP and 20 petals.'}
 var board=int(args.get('board',-1))
 if not open(s,board):return {'error':'Light the previous court before crossing its bridge.'}
 var b=s.prism.boards[board]
 if b.cleared:return {'error':'This court is already lit. Follow the bridge to the next court.'}
 if action=='prism_reset' or action=='prism_hint':
  if not near(args,CENTERS[board]+Vector2(6 if action=='prism_reset' else -6,5)):return {'error':'Approach the court’s guide book.'}
  if action=='prism_reset':
   b.mask=initial(board)
   return {'message':'The court returns to its starting lights. No progress or rewards were lost.'}
  var answer=solution(int(b.mask))
  return {'message':'Guide book: try switch '+str(answer[0]+1)+'. Switches flip themselves and their north/south/east/west neighbors.' if not answer.is_empty() else 'Every prism is lit.'}
 if action!='prism_switch':return {'error':'Unknown Prism action.'}
 var index=int(args.get('index',-1))
 if index<0 or index>=9 or not near(args,switch_position(board,index)):return {'error':'Walk beside a numbered prism before using it.'}
 b.mask=int(b.mask)^toggle_mask(index)
 b.moves+=1
 if int(b.mask)!=GOAL:return {'message':'Prism '+str(index+1)+' turns. Light all nine to open the bridge.'}
 b.cleared=true
 s.xp+=15
 s.coins+=8
 s.inventory.crystals+=1
 return {'message':NAMES[board]+' is lit! +15 XP, 8 petals and a crystal. The next bridge opens.'}
