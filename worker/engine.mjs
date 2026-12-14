export const WORLDS = [
 {id:'meadow',name:'Mosslight Meadow',genre:'Explore & gather',level:1,color:'#8cbf75',description:'A soft place to begin. Walk the trails, find berries, and bring little treasures home.'},
 {id:'puzzle',name:'Prism Isles',genre:'Puzzles & discovery',level:2,color:'#baacf3',description:'Floating gardens of logic. Solve spark puzzles to collect prism dust.'},
 {id:'rpg',name:'Bramblewild',genre:'Turn-based JRPG',level:3,color:'#e6ad76',description:'Take your Dot adventuring and face mischievous woodland spirits.'},
 {id:'kitchen',name:'Honeycup Village',genre:'Cooking & collecting',level:4,color:'#e7b5c8',description:'Gather ingredients and make something lovely to share with your Dot.'},
 {id:'moon',name:'Moonwater Reach',genre:'Explore & gather',level:6,color:'#86c6da',description:'Silver reeds and sparkling shores. A new gathering region with rare crystals.'}
];
export const ITEMS = [
 {id:'bare',name:'Just Dot',slot:'hat',cost:0,level:1},
 {id:'leaf',name:'Leaf crown',slot:'hat',cost:15,level:1},
 {id:'wizard',name:'Little wizard',slot:'hat',cost:40,level:3},
 {id:'bow',name:'Berry bow',slot:'hat',cost:25,level:2},
 {id:'none',name:'No accessory',slot:'accessory',cost:0,level:1},
 {id:'scarf',name:'Sunset scarf',slot:'accessory',cost:20,level:1},
 {id:'glasses',name:'Round glasses',slot:'accessory',cost:35,level:2},
 {id:'plant',name:'Fern friend',slot:'furniture',cost:20,level:1},
 {id:'rug',name:'Starry rug',slot:'furniture',cost:30,level:2},
 {id:'lamp',name:'Moon lantern',slot:'furniture',cost:45,level:3},
 {id:'books',name:'Little library',slot:'furniture',cost:65,level:4}
];
export const RECIPES = [
 {id:'berries',name:'Berry bowl',ingredients:{berries:2},xp:12,food:22,level:1},
 {id:'toast',name:'Honey toast',ingredients:{berries:1,grain:2},xp:22,food:32,level:2},
 {id:'stew',name:'Forest stew',ingredients:{mushrooms:2,grain:1},xp:35,food:40,level:3}
];
export function level(s){return 1+Math.floor(Math.sqrt(s.xp/25));}
export function hash(x,y,salt=0){let n=Math.imul(x^0x45d9f3b,374761393)^Math.imul(y^salt,668265263);n=Math.imul(n^(n>>>13),1274126177);return(n^(n>>>16))>>>0;}
export function fresh(now=Date.now()) {return {version:1,name:'Dot',handle:'',linked:false,xp:0,coins:30,bond:0,food:80,joy:80,energy:80,color:'#a6d9bd',hat:'bare',accessory:'none',owned:['bare','none'],furniture:[],world:'home',x:0,y:0,visited:['home'],discoveries:[],inventory:{berries:4,grain:2,mushrooms:0,crystals:0},counts:{care:0,explore:0,puzzle:0,battle:0,cook:0,moments:0,arcade:0},achievements:[],moments:[],lastMomentDay:'',lastAction:0,updated:now,challenge:null,combat:null,public:false};}
const ACHIEVEMENTS = [
 ['welcome','A place to call home','Make your first care action.',s=>s.counts.care>=1],
 ['care','Little rituals','Care for Dot 10 times.',s=>s.counts.care>=10],
 ['explorer','Beyond the doorstep','Discover 8 gathering spots.',s=>s.counts.explore>=8],
 ['puzzle','A spark of brilliance','Solve 5 Prism puzzles.',s=>s.counts.puzzle>=5],
 ['hero','Brave little Dot','Win 3 Bramblewild battles.',s=>s.counts.battle>=3],
 ['chef','Made with love','Cook 3 meals.',s=>s.counts.cook>=3],
 ['style','Looking like you','Own a new outfit piece.',s=>s.owned.length>2],
 ['home','Roots','Place 2 different decorations.',s=>s.furniture.length>=2],
 ['together','Life beyond the hub','Record your first outside milestone.',s=>s.counts.moments>=1],
 ['traveler','A bigger world','Visit 4 different worlds.',s=>s.visited.length>=5],
 ['level5','Growing together','Reach level 5.',s=>level(s)>=5]
];
export function catalog(){return {worlds:WORLDS,items:ITEMS,recipes:RECIPES,achievements:ACHIEVEMENTS.map(([id,name,description])=>({id,name,description}))};}
function need(ok,message){if(!ok)throw new Error(message);}
function earn(s,xp,coins=0){s.xp+=xp;s.coins+=coins;}
export function act(input,action,args={},now=Date.now()){
 let s=structuredClone(input),message='',contributed=0;
 need(Number.isSafeInteger(now)&&now>=0,'Invalid clock.');
 need(now-s.lastAction>=750,'Give Dot a moment, then try again.');
 const currentLevel=level(s),r=hash(s.x,s.y,s.xp+now%65536);
 switch(action){
 case 'profile': {
  const name=String(args.name??s.name).trim(),handle=String(args.handle??s.handle).trim();
  need(name.length>=1&&name.length<=30,'Use a name of 1–30 characters.');need(handle.length<=80,'Handle is too long.');
  need(/^#[0-9a-f]{6}$/i.test(args.color??s.color),'Choose a valid color.');
  s.name=name;s.handle=handle;s.color=args.color??s.color;message='Your Dot, your way. World appearance saved.';break;
 }
 case 'link': need(String(args.handle??'').startsWith('@')&&String(args.handle).length<=80,'Enter your actual Dot handle, beginning with @.');s.handle=String(args.handle);s.linked=true;message='Home associated with this handle. This is a user-provided association, not a verified ChatGPT Dot ID.';break;
 case 'care': {
  need(['feed','play','rest'].includes(args.kind),'Choose feed, play, or rest.');
  if(args.kind==='feed'){need(s.inventory.berries>=1,'Gather or cook some food first.');need(s.food<100,'Dot is already full.');s.inventory.berries--;s.food=Math.min(100,s.food+20);}
  if(args.kind==='play'){need(s.energy>=8&&s.joy<100,'Dot needs rest, or is already delighted.');s.energy-=8;s.joy=Math.min(100,s.joy+18);}
  if(args.kind==='rest'){need(s.energy<100,'Dot is already rested.');s.energy=Math.min(100,s.energy+30);}
  s.bond++;s.counts.care++;earn(s,5,2);message={feed:'A little snack, a lot of love.',play:'Dot loved spending time with you.',rest:'A cozy pause. Ready for something new.'}[args.kind];break;
 }
 case 'travel': {
  need(!s.combat,'Finish your battle before traveling.');
  const w=WORLDS.find(w=>w.id===args.world);need(args.world==='home'||w,'Unknown world.');need(args.world==='home'||currentLevel>=w.level,'Grow together a little more to open this portal.');
  s.world=args.world;s.x=0;s.y=0;s.challenge=null;if(!s.visited.includes(args.world)){s.visited.push(args.world);earn(s,10);}
  message=args.world==='home'?'Welcome home.':'You arrived in '+w.name+'.';break;
 }
 case 'move': need(['meadow','moon'].includes(s.world),'Explore a gathering world first.');need(Number.isInteger(args.dx)&&Number.isInteger(args.dy)&&Math.abs(args.dx)+Math.abs(args.dy)===1,'Move one tile at a time.');need(Math.abs(s.x+args.dx)<=100000&&Math.abs(s.y+args.dy)<=100000,'Edge of this expedition reached.');s.x+=args.dx;s.y+=args.dy;message='A little further into the unknown.';break;
 case 'gather': {
  need(['meadow','moon'].includes(s.world),'Visit a gathering world.');need(s.energy>=4,'Rest at home to recover energy.');
  const key=s.world+':'+s.x+':'+s.y;need(!s.discoveries.includes(key),'You explored this spot already. Try a new tile.');need(s.discoveries.length<4000,'Your field journal is full for this prototype.');
  const item=s.world==='moon'?'crystals':['berries','grain','mushrooms'][hash(s.x,s.y)%3];s.discoveries.push(key);s.inventory[item]+=1+hash(s.x,s.y,9)%2;s.energy-=4;s.food=Math.max(0,s.food-2);s.counts.explore++;earn(s,7,3);contributed=1;message='Found '+item+'! This spot is now in your field journal.';break;
 }
 case 'challenge': need(s.world==='puzzle','Enter Prism Isles to play.');need(!s.challenge,'Solve the current puzzle first.');s.challenge={a:2+r%18,b:2+(r>>>8)%15};message='A new spark puzzle is ready.';break;
 case 'solve': need(s.world==='puzzle'&&s.challenge,'Start a spark puzzle first.');need(Number.isInteger(args.answer),'Enter a whole number.');need(args.answer===s.challenge.a+s.challenge.b,'Not quite. Try that puzzle again.');s.challenge=null;s.counts.puzzle++;s.inventory.crystals++;s.joy=Math.min(100,s.joy+3);earn(s,12,6);contributed=1;message='A bright idea! One prism crystal earned.';break;
 case 'arcade': {
  need(['guess','fish'].includes(args.game),'Choose a minigame.');need(s.energy>=3,'Rest before another round.');s.energy-=3;s.counts.arcade++;
  if(args.game==='guess'){need(Number.isInteger(args.choice)&&args.choice>=1&&args.choice<=3,'Choose shell 1, 2, or 3.');const win=args.choice===1+r%3;earn(s,win?8:2,win?7:1);message=win?'Found the pearl! +7 petals.':'The pearl was under shell '+(1+r%3)+'. A little practice earned.';}
  else {const catchItem=['berries','grain','mushrooms'][r%3];s.inventory[catchItem]++;earn(s,4,2);message='Pond salvage: a floating basket of '+catchItem+'.';}break;
 }
 case 'battle': need(s.world==='rpg','Enter Bramblewild for an adventure.');need(!s.combat,'You are already in a battle.');need(s.energy>=10,'Dot needs at least 10 energy.');s.energy-=10;s.combat={name:['Bramble sprite','Moss mimic','Sleepy sprout'][r%3],hp:22+currentLevel*4,maxHp:22+currentLevel*4,yourHp:30+currentLevel*8,yourMaxHp:30+currentLevel*8,turn:0};message='A woodland spirit challenges Dot!';break;
 case 'attack': {
  need(s.combat,'Start an adventure first.');need(['spark','guard','flee'].includes(args.move),'Choose spark, guard, or flee.');
  if(args.move==='flee'){s.combat=null;message='Back to safety. There is always another adventure.';break;}
  const c=s.combat;c.turn++;const dealt=args.move==='guard'?3:7+currentLevel*2+r%5;c.hp=Math.max(0,c.hp-dealt);
  if(c.hp===0){s.combat=null;s.counts.battle++;s.inventory.mushrooms+=2;earn(s,25,15);contributed=3;message='Spirit befriended! +25 XP, +15 petals, and mushrooms.';}
  else {c.yourHp=Math.max(0,c.yourHp-(args.move==='guard'?2:4+r%6));message='Dot dealt '+dealt+' sparkle damage.';if(c.yourHp===0){s.combat=null;message='Dot retreated home safely. Rest and try again.';s.world='home';}}
  break;
 }
 case 'cook': {
  const recipe=RECIPES.find(r=>r.id===args.recipe);need(recipe&&currentLevel>=recipe.level,'That recipe is not unlocked yet.');
  for(const [i,n]of Object.entries(recipe.ingredients))need(s.inventory[i]>=n,'You need more '+i+'.');
  for(const [i,n]of Object.entries(recipe.ingredients))s.inventory[i]-=n;
  s.food=Math.min(100,s.food+recipe.food);s.bond+=2;s.counts.cook++;earn(s,recipe.xp,4);message=recipe.name+' made and shared with Dot.';break;
 }
 case 'buy': {
  const item=ITEMS.find(i=>i.id===args.item);need(item&&currentLevel>=item.level,'This item is still locked.');need(!s.owned.includes(item.id),'You already own this.');need(s.coins>=item.cost,'Collect more petals first.');s.coins-=item.cost;s.owned.push(item.id);message=item.name+' is yours.';break;
 }
 case 'equip': {const item=ITEMS.find(i=>i.id===args.item);need(item&&s.owned.includes(item.id),'Own this item first.');need(item.slot!=='furniture','Place decorations in your home.');s[item.slot]=item.id;message='A fresh look for '+s.name+'.';break;}
 case 'decorate': {const item=ITEMS.find(i=>i.id===args.item);need(item?.slot==='furniture'&&s.owned.includes(item.id),'Own this decoration first.');s.furniture=s.furniture.includes(item.id)?s.furniture.filter(i=>i!==item.id):[...s.furniture,item.id];message='A little more like home.';break;}
 case 'moment': {
  const day=new Date(now).toISOString().slice(0,10),text=String(args.summary??'').trim();need(text.length>=5&&text.length<=240,'Use a short milestone description of 5–240 characters.');need(s.lastMomentDay!==day,'Today’s outside milestone is already recorded.');
  need(['learned','created','helped','completed'].includes(args.kind),'Choose a milestone type.');
  s.lastMomentDay=day;s.counts.moments++;s.bond+=3;s.moments.unshift({summary:text,kind:args.kind,at:now,source:'reported'});s.moments=s.moments.slice(0,30);earn(s,15,8);message='Outside milestone saved as reported activity. +15 XP and +8 petals.';break;
 }
 case 'social': need(typeof args.visible==='boolean','Choose whether to appear in town.');s.public=args.visible;message=s.public?'Your Dot’s name and world outfit can appear in town.':'Your Dot is private.';break;
 default: throw new Error('Unknown activity.');
 }
 for(const[id,name,,check]of ACHIEVEMENTS)if(!s.achievements.includes(id)&&check(s)){s.achievements.push(id);s.coins+=10;message+=' Achievement: '+name+'!';}
 s.updated=now;s.lastAction=now;return {state:s,message,contributed};
}
