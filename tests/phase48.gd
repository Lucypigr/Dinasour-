extends SceneTree
var fails:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func run():
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase48.cfg"
 root.add_child(p);p.set_process(false);p.guide.dismiss();p.set_speed(0)
 var s:Node=p.staff
 p.cash=10000;p.choose(0);p.build();s.build("prep");s.build("rest");p.crisis.build_clinic()
 s.hire("keeper");s.hire("vet");s.hire("vet");s.hire("mechanic")
 p.stock=0;p.hunger[0]=20
 var jobs:Array=s.job_candidates(s.workers[0])
 check(jobs.any(func(j):return j.kind=="feed" and j.priority>=100),"urgent empty food candidate")
 s.decide(s.workers[0])
 check(s.workers[0].job.kind=="feed","keeper accepts paid delivery")
 check(s.task_reserved(s.workers[0].job,-1),"stable reservation")
 p.crisis.infect(0)
 s.decide(s.workers[1]);s.decide(s.workers[2])
 check(s.workers[1].job.kind=="vet","actual illness dispatched")
 check(s.workers[2].job.get("kind")!="vet","no duplicate patient")
 var w:Dictionary=s.workload()
 check(w.roles.keeper.pending>=1 and w.roles.keeper.busy==1,"real board workload")
 check(w.low_feed.size()>=1,"real low stock warning")
 check(s.feed_threshold(2)==1 and s.feed_threshold(4)>1 and s.feed_threshold(80)<=9,"bounded lead-time buffer")
 # Physically enter the site before any paid delivery or cure.
 var before:int=p.cash
 for n in 1200:
  s.step(.1)
  if p.stock>=3 and p.crisis.sick.values().any(func(d):return d.treatment>0):break
 check(p.stock==3,"original small enclosure delivery amount")
 check(p.cash<before and s.completed_jobs.get("feed",0)==1,"one paid delivery recorded")
 check(s.completed_jobs.get("vet",0)==1,"one treatment recorded")
 p.crisis.step(18)
 check(not p.crisis.ill(0),"actual treatment completion")
 p.market.species="fox"
 check(p.market.quick_build() and p.market.buy(),"paid predator enclosure")
 var i:int=p.animals.size()-1
 var gate:Vector3i=p.crisis.gate_for(i)
 p.crisis.gate_health[gate]=0.0
 check(p.crisis.trigger_escape(i,gate),"legitimate emergency closes")
 # All available staff may be reassigned; rescue must follow repair and actual travel.
 for person in s.workers:s.release(person)
 var repair:int=p.economy.crisis_spent
 for n in 2600:
  s.step(.1);p.crisis.step(.1)
  if not p.crisis.closed():break
 check(not p.crisis.closed(),"mechanic and vet automatically complete emergency")
 check(s.completed_jobs.get("gate",0)>=1 and s.completed_jobs.get("rescue",0)==1,"repair/capture each recorded")
 check(p.economy.crisis_spent-repair>=p.crisis.REPAIR_COST+p.crisis.CAPTURE_COST,"rescue not free")
 check(p.habitats.usable(p.habitats.region_at(p.construction.cell(p.animals[i].position))),"rescued animal within legal home")
 # Original capacity unaffected and no bonus from vacant large land.
 check(p.guests.demand_factor()==1.0,"default/challenge arrival formula unchanged")
 check(p.expand_park(1) and p.capacity.set_experimental(true),"experimental medium capacity only")
 var d:float=p.guests.demand_factor()
 check(d>=1 and d<=3,"admission multiplier bounded")
 # Far crowd mesh is visual only, never changes visitor counts, budgets, routes.
 var g:Dictionary=p.guests.spawn(false)
 var pos:Vector3=g.node.position
 var number:int=p.visitors.size()
 p.camera.size=86;p.watching=false;p.animation_budgeter.crowd.update(p)
 check(p.animation_budgeter.crowd.count>=1 and not g.node.visible,"real distant instance representation")
 check(p.visitors.size()==number and g.node.position==pos,"LOD does not change simulation")
 check(p.animation_budgeter.crowd.sphere.multimesh.visible_instance_count==p.animation_budgeter.crowd.count*2,"actual batched geometry")
 p.camera.size=18;p.animation_budgeter.crowd.update(p)
 check(g.node.visible and p.animation_budgeter.crowd.count==0,"near full guest geometry restored")
 # Persist pending simulation changes upon explicit pause, including cash and underlying old schema.
 p.sim_saving=true;p.cash-=7;p.persist();p.sim_saving=false
 check(p.sim_dirty,"simulation save coalesced")
 p.set_speed(0)
 var cfg:=ConfigFile.new()
 check(not p.sim_dirty and cfg.load(p.save_path)==OK and cfg.get_value("park","cash")==p.cash,"pause flushes pending state")
 p.queue_free();await process_frame;quit(1 if fails else 0)
