extends RefCounted
# Reports from the actual Dot, separate from game rewards and local exploration.
const LEASE_SECONDS=180.0
const CELEBRATE_SECONDS=10.0
const TERMINAL=['completed','failed','cancelled']
const CATEGORIES=['research','development','communication','exploration','general']
var tasks: Dictionary={}

func restore(saved):
 if saved is Dictionary:
  for id in saved.keys().slice(0,32):
   var item=saved[id]
   if item is Dictionary and item.get('status','') in ['working','waiting','completed','failed','cancelled']:
    tasks[id]=item.duplicate(true)

func report(args,now):
 var id=str(args.get('task_id',''))
 var category=str(args.get('category',''))
 var status=str(args.get('status',''))
 var sequence=int(args.get('sequence',0))
 var summary=str(args.get('summary','')).strip_edges()
 if id.is_empty() or id.length()>100 or not category in CATEGORIES or not status in ['working','waiting','completed','failed','cancelled'] or sequence<1 or summary.is_empty() or summary.length()>240:
  return {'error':'Invalid activity report.'}
 if tasks.has(id):
  if sequence<=int(tasks[id].sequence):return {'error':'An older activity update cannot replace a newer one.'}
  if tasks[id].status in TERMINAL:return {'error':'This task has ended. Use a new task ID for new work.'}
 elif status in TERMINAL:
  return {'error':'Report the task as working or waiting before ending it.'}
 elif tasks.size()>=32:
  var oldest=''
  var oldest_time=INF
  for key in tasks:
   var task=tasks[key]
   if (task.status in TERMINAL or not fresh(task,now)) and float(task.reported_at)<oldest_time:
    oldest=key
    oldest_time=float(task.reported_at)
  if oldest.is_empty():return {'error':'Too many active tasks. End an existing task first.'}
  tasks.erase(oldest)
 tasks[id]={'task_id':id,'category':category,'status':status,'sequence':sequence,'summary':summary,'reported_at':now,'expires_at':now+LEASE_SECONDS}
 return {'message':'Activity '+status+' recorded. This does not award XP or mark another task complete.'}

func fresh(task,now):
 return now>=float(task.get('reported_at',0))-5 and now<float(task.get('expires_at',0))

func presentation(now):
 var active=[]
 var latest={}
 var stale=false
 for task in tasks.values():
  if latest.is_empty() or float(task.reported_at)>float(latest.reported_at):latest=task
  if task.status in ['working','waiting']:
   if fresh(task,now):active.append(task)
   else:stale=true
 active.sort_custom(func(a,b):return float(a.reported_at)>float(b.reported_at))
 if not active.is_empty():
  var task=active[0]
  return {'mode':task.status,'category':task.category,'summary':task.summary,'task_id':task.task_id,'active_count':active.size(),'source':'actual_dot_report','connection':'live'}
 if not latest.is_empty() and latest.status in TERMINAL and now>=float(latest.reported_at) and now<float(latest.reported_at)+CELEBRATE_SECONDS:
  return {'mode':'celebrating' if latest.status=='completed' else 'paused','category':latest.category,'summary':latest.summary,'task_id':latest.task_id,'active_count':0,'source':'actual_dot_report','connection':'live','outcome':latest.status}
 return {'mode':'exploring','category':'exploration','summary':'Task update unavailable · exploring locally' if stale else 'Exploring Homegrove','task_id':'','active_count':0,'source':'local_routine','connection':'stale' if stale else 'idle'}
