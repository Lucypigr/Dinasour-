extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase48-test.cfg"
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 p.cash=10000
 var s:Node=p.staff
 check(s.build("prep") and s.build("rest"),"staff preparation and rest remain paid")
 check(s.hire("keeper") and s.hire("mechanic") and s.hire("mechanic"),"four-role roster retained")
 p.choose(0);p.build();p.stock=0
 var jobs:Array=s.job_candidates(s.workers[0])
 check(jobs.any(func(j):return j.kind=="feed" and j.priority>=110),"empty food warns ahead of routine work")
 p.cash=0
 check(s.workload().shortages>0,"resource warning remains when cash prevents dispatch")
 p.cash=10000
 var feed_job:Dictionary=jobs.filter(func(j):return j.kind=="feed")[0]
 var feeder:Dictionary=s.workers[0]
 feeder.node.position=s.cell_world(feed_job.target)
 feeder.job=feed_job
 feeder.prepared_diet="plant";feeder.prepared_portions=1
 var feed_cash:int=p.cash
 s.complete_job(feeder)
 check(p.stock==3 and p.cash==feed_cash-p.feed_cost("plant"),"prepared delivery transfers exactly one paid pack")
 check(feeder.prepared_portions==0 and not s.feed_prepared(feeder,feed_job),"paid delivery exhausts prepared pack")
 s.waste[Vector2i(0,-1)]=3
 s.refresh_board();s.patrol_clock+=31;s.refresh_board()
 check(s.workload().roles.cleaner.overdue>0,"persistent sanitation backlog reports age")
 check(s.build("cleaning"),"paid cleaning station enables close-reach sweep")
 var worker:Dictionary=s.workers[0]
 worker.node.position=s.cell_world(Vector2i(0,-1))
 s.waste[Vector2i(0,-1)]=3;s.waste[Vector2i(1,-1)]=2
 worker.job={"kind":"clean","target":Vector2i(0,-1),"priority":70}
 check(s.plan_sweep(worker)==1,"adjacent waste reserved for extra working time")
 check(s.task_reserved({"kind":"clean","target":Vector2i(1,-1)},-1),"adjacent task cannot be dispatched twice")
 s.complete_job(worker)
 check(not s.waste.has(Vector2i(0,-1)) and not s.waste.has(Vector2i(1,-1)),"completed local sweep clears only actual reachable work")
 p.market.open();p.market.select_species("trex")
 check(p.market.quick_build() and p.market.buy(),"actual fenced predator acquisition")
 p.market.close()
 var i:int=p.animals.size()-1
 var gate:Vector3i=p.crisis.gate_for(i)
 p.crisis.gate_health[gate]=0
 check(p.crisis.trigger_escape(i,gate),"actual emergency closes park")
 check(s.job_candidates(s.workers[1])[0].kind=="gate","broken emergency gate highest dispatch")
 var initial:int=p.cash
 var starts:=0
 for n in 2000:
  s.step(.1)
  if p.crisis.closed() and p.crisis.escape.capture>0:starts+=1
  p.crisis.step(.1)
  if not p.crisis.closed():break
 check(starts>0 and not p.crisis.closed() and p.crisis.rescues==1,"mechanic reaches repaired gate and dispatches real rescue")
 check(p.economy.crisis_spent>=p.crisis.REPAIR_COST+p.crisis.CAPTURE_COST and p.cash<initial,"rescue uses existing paid expense")
 check(s.completed_jobs.get("capture",0)==1,"two mechanics cannot duplicate capture")
 p.build_tick_index();p.tick_grouping=true
 for j in p.animals.size():
  var expected:Array=[]
  for k in p.animals.size():
   if p.same_habitat(j,k):expected.append(k)
  check(p.local_animal_indices(j)==expected,"indexed avoidance retains exact habitat members")
 p.tick_grouping=false
 var g:Dictionary=p.guests.spawn(false)
 var original:int=g.node.find_children("*","MeshInstance3D",true,false).size()
 var lod=preload("res://ParkCrowdLOD.gd").new()
 lod.set_far(g.node,"test_guest",true)
 var proxy:MeshInstance3D=g.node.get_node_or_null("CrowdLOD")
 check(original>1 and proxy!=null and proxy.mesh.get_surface_count()==1 and proxy.visible,"distant visitor merges original silhouette into one surface")
 check(not g.node.get_node("ArmL").visible,"distant proxy suppresses original drawables")
 lod.set_far(g.node,"test_guest",false)
 check(not proxy.visible and g.node.get_node("ArmL").visible,"near visitor restores original articulated art")
 var baseline:float=p.guests.admission_interval()
 check(p.expand_park(1) and p.capacity.set_experimental(true),"large capacity remains opt-in")
 p.guests.refresh_views()
 check(p.guests.admission_interval()<=baseline and p.guests.admission_interval()>=1.2,"developed visitor demand bounded")
 var accounting:int=p.ledger[0]
 var before_guests:int=p.visitors.size()
 check(not p.guests.spawn().is_empty() and p.visitors.size()==before_guests+1 and p.ledger[0]==accounting+p.economy.price("ticket"),"actual visitor pays ticket only on admission")
 p.persist()
 p.queue_free();await process_frame
 quit(1 if failures else 0)
