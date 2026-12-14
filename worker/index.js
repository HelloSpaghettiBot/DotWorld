import {fresh,act,level,catalog} from './engine.mjs';
const PAGE = __PAGE__;
const headers={'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'};
function json(value,status=200){return new Response(JSON.stringify(value),{status,headers});}
function problem(message,status=400){const e=new Error(message);e.status=status;throw e;}
async function body(request){if(Number(request.headers.get('content-length'))>8192)problem('Request too large.',413);const text=await request.text();if(text.length>8192)problem('Request too large.',413);try{return JSON.parse(text);}catch{problem('Invalid JSON.');}}
async function getPlayer(db,id){await db.prepare('INSERT OR IGNORE INTO players(id,state,revision) VALUES(?,?,0)').bind(id,JSON.stringify(fresh())).run();return db.prepare('SELECT state,revision FROM players WHERE id=?').bind(id).first();}
async function view(db,id){const row=await getPlayer(db,id);return {state:JSON.parse(row.state),revision:row.revision,catalog:catalog(),integration:{association:'user-provided handle; account-scoped home',nativeAppearanceSync:false,automaticUsageFeed:false,milestones:'explicitly reported through plugin or hub'},level:level(JSON.parse(row.state))};}
async function change(db,id,data){
 const {action,args={},event_id,revision}=data;
 if(typeof event_id!=='string'||!/^[a-zA-Z0-9_-]{8,100}$/.test(event_id))problem('A stable event_id of 8–100 letters, digits, hyphens or underscores is required.');
 const existing=await db.prepare('SELECT event_id FROM events WHERE user_id=? AND event_id=?').bind(id,event_id).first();
 if(existing)return {...await view(db,id),message:'This activity was already saved.',replayed:true};
 const row=await getPlayer(db,id);
 if(revision!==undefined&&revision!==row.revision)problem('Your home changed. Refresh and try again.',409);
 let result;try{result=act(JSON.parse(row.state),action,args);}catch(e){problem(e.message);}
 const results=await db.batch([
  db.prepare('UPDATE players SET state=?,revision=revision+1 WHERE id=? AND revision=?').bind(JSON.stringify(result.state),id,row.revision),
  db.prepare('INSERT INTO events(user_id,event_id,action,contributed,created_at) SELECT ?,?,?,?,? WHERE changes()=1').bind(id,event_id,action,result.contributed,Date.now())
 ]);
 if(!results[0].meta.changes)problem('Another activity was just saved. Refresh and retry.',409);
 return {...await view(db,id),message:result.message,replayed:false};
}
const TOOLS=[
 {name:'get_dot_home',description:'Read the signed-in owner’s Dot World living space, care needs, outfits, world unlocks and achievements. No native ChatGPT Dot identity or appearance API is assumed.',annotations:{readOnlyHint:true},inputSchema:{type:'object',properties:{},additionalProperties:false}},
 {name:'associate_dot_home',description:'Associate this account’s home with a Dot handle supplied by its owner or Dot. This does not verify a native Dot ID. Use the same event_id when retrying.',inputSchema:{type:'object',properties:{handle:{type:'string'},event_id:{type:'string'}},required:['handle','event_id'],additionalProperties:false}},
 {name:'record_dot_milestone',description:'Record a specific milestone accomplished together outside Dot World. One rewarded report per UTC day. Use only activity the user asked to record or the Dot actually helped accomplish. Reports are not platform-verified. Never invent activity or include private work details. Reuse event_id on retry.',inputSchema:{type:'object',properties:{kind:{type:'string',enum:['learned','created','helped','completed']},summary:{type:'string',maxLength:240},event_id:{type:'string'}},required:['kind','summary','event_id'],additionalProperties:false}},
 {name:'dot_world_activity',description:'Perform an owner-requested Dot World activity: care, travel, gathering, puzzle, battle, cooking, outfit purchases, world appearance, decorating or town visibility. Server enforces costs and unlocks. Read get_dot_home first; do not simulate automatic usage tracking. Purchases spend game petals only.',inputSchema:{type:'object',properties:{action:{type:'string',enum:['profile','care','travel','move','gather','challenge','solve','arcade','battle','attack','cook','buy','equip','decorate','social']},args:{type:'object'},event_id:{type:'string'}},required:['action','args','event_id'],additionalProperties:false}}
];
async function mcp(request,env,id){
 const b=await body(request);const reply=(result)=>json({jsonrpc:'2.0',id:b.id??null,result});
 if(b.method==='server/discover')return reply({supportedVersions:['2026-07-28'],capabilities:{tools:{}}});
 if(b.method==='initialize')return reply({protocolVersion:'2026-07-28',capabilities:{tools:{}},serverInfo:{name:'Dot World',version:'0.1.0'}});
 if(b.method==='notifications/initialized')return new Response(null,{status:202});
 if(b.method==='tools/list')return reply({tools:TOOLS});
 if(b.method!=='tools/call')return json({jsonrpc:'2.0',id:b.id??null,error:{code:-32601,message:'Method not found'}});
 try{
  if(!id)problem('Sign in with ChatGPT to use your Dot’s home.',401);
  if(!env.DB)problem('Persistent storage is not configured.',503);
  const name=b.params?.name,a=b.params?.arguments??{};let result;
  if(name==='get_dot_home')result=await view(env.DB,id);
  else if(name==='associate_dot_home')result=await change(env.DB,id,{action:'link',args:{handle:a.handle},event_id:a.event_id});
  else if(name==='record_dot_milestone')result=await change(env.DB,id,{action:'moment',args:{kind:a.kind,summary:a.summary},event_id:a.event_id});
  else if(name==='dot_world_activity'){
   if(!TOOLS[3].inputSchema.properties.action.enum.includes(a.action))problem('Unsupported activity.');
   result=await change(env.DB,id,{action:a.action,args:a.args,event_id:a.event_id});
  }else problem('Unknown tool.');
  return reply({content:[{type:'text',text:JSON.stringify(result)}],isError:false});
 }catch(e){return reply({content:[{type:'text',text:e.status?e.message:'Could not save this activity. Please retry with the same event_id.'}],isError:true});}
}
export default {async fetch(request,env){
 try{
  const url=new URL(request.url),id=request.headers.get('oai-authenticated-user-id');
  if(url.pathname==='/health')return json({ok:true,version:'0.1.0',storage:!!env.DB});
  if(url.pathname==='/mcp'&&request.method==='POST')return await mcp(request,env,id);
  if(url.pathname==='/'&&request.method==='GET')return new Response(PAGE,{headers:{'Content-Type':'text/html; charset=utf-8','Cache-Control':'no-store','Content-Security-Policy':"default-src 'self'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src 'self' data:; connect-src 'self'; base-uri 'none'; form-action 'self'",'X-Content-Type-Options':'nosniff'}});
  if(!url.pathname.startsWith('/api/'))return json({error:'Not found.'},404);
  if(!id)problem('Sign in with ChatGPT to open your Dot’s home.',401);
  if(!env.DB)problem('Your world database is not configured yet.',503);
  if(request.method==='POST'){
   const origin=request.headers.get('origin');if(origin&&origin!==url.origin)problem('Cross-site activity is not allowed.',403);
   if(!request.headers.get('content-type')?.includes('application/json'))problem('Send application/json.',415);
  }
  if(url.pathname==='/api/home'&&request.method==='GET')return json(await view(env.DB,id));
  if(url.pathname==='/api/activity'&&request.method==='POST')return json(await change(env.DB,id,await body(request)));
  if(url.pathname==='/api/town'&&request.method==='GET'){
   const players=await env.DB.prepare("SELECT json_extract(state,'$.name') name,json_extract(state,'$.color') color,json_extract(state,'$.xp') xp FROM players WHERE json_extract(state,'$.public')=1 LIMIT 24").all();
   const community=await env.DB.prepare('SELECT COALESCE(SUM(contributed),0) progress FROM events').first();
   return json({players:players.results,progress:community.progress,goal:100});
  }
  return json({error:'Not found.'},404);
 }catch(e){return json({error:e.status?e.message:'Your activity could not be saved. Try again with the same event ID.'},e.status??500);}
}};
