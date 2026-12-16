extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase49-regional.cfg"
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 p.cash=10000
 p.choose(0);p.build();p.stock=0
 var s:Node=p.staff
 var l:RefCounted=s.logistics
 var site_by_kind:Dictionary={}
 var before:int=p.cash
 var construction_before:int=p.ledger[2]
 for kind in l.SPEC:
  var site:Variant=l.find_site(null)
  check(site is Vector2i and l.build(kind,site),"build reachable paid "+kind)
  if site==null or not l.sites.has(site):quit(1);return
  site_by_kind[kind]=site
  check(not s.route(s.SPAWN,site).is_empty(),"staff actually route to "+kind)
  check(not p.guests.valid_site(site),"visitor construction cannot overlap "+kind)
 check(before-p.cash==260 and p.ledger[2]-construction_before==260,"all four station construction charges")
 check(l.upkeep()==9,"station daily upkeep includes all types")
 var warehouse:Vector2i=site_by_kind.prep
 check(l.assign(warehouse,"starter") and not l.assign(warehouse,"invalid"),"assignment accepts only valid regions")
 check(l.best("prep",s.SPAWN,Vector2i(0,-1))==warehouse,"matching region gets reachable depot")
 check(l.best("prep",s.SPAWN,s.SPAWN)==null,"different region does not use restricted depot")
 check(s.hire("keeper") and s.hire("vet"),"hire original roles by actual paid path")
 var keeper:Dictionary=s.workers[0]
 var feed_cost:int=p.feed_cost("plant")
 before=p.cash
 check(l.restock(warehouse,"plant",2)==2 and p.cash==before-2*feed_cost,"stock purchased in real packs")
 before=p.cash
 check(l.collect(warehouse,keeper,"plant",2)==0,"cannot collect from remote cell")
 keeper.node.position=s.cell_world(warehouse)
 check(l.collect(warehouse,keeper,"plant",2)==2 and p.cash==before and keeper.cargo.plant==2,"paid stock transfers without double debit")
 check(not l.remove(warehouse),"cannot strand paid cargo by removing last depot")
 check(not s.dismiss(0),"cannot discard paid cargo by firing keeper")
 var feed_job:Dictionary=s.job_candidates(keeper).filter(func(j):return j.kind=="feed")[0]
 keeper.node.position=s.cell_world(feed_job.target);keeper.job=feed_job
 s.complete_job(keeper)
 check(p.stock==3 and p.cash==before and keeper.cargo.plant==1,"real starter delivery consumes exactly one paid pack")
 keeper.node.position=s.cell_world(warehouse)
 check(l.unload(warehouse,keeper)==1 and keeper.cargo.is_empty() and l.sites[warehouse].stock.plant==1 and p.cash==before,"return conserves already paid inventory")
 p.cash=0
 check(l.restock(warehouse,"plant",3)==0,"no free purchase when funds exhausted")
 check(l.collect(warehouse,keeper,"plant",1)==1 and p.cash==0,"already paid stock can be carried while cash is zero")
 p.cash=10000
 check(l.restock(warehouse,"plant",2)==2,"restock before save")
 check(p.crisis.infect(0) and not p.crisis.clinic,"local clinic case without legacy clinic")
 var vet:Dictionary=s.workers[1]
 var cash_med:int=p.cash
 for tick in 1600:
  s.step(.1)
  if p.crisis.sick.values().any(func(d):return d.treatment>0):break
 check(p.crisis.sick.values().any(func(d):return d.treatment>0),"vet obtains regional kit and reaches actual animal")
 check(l.visits.get("clinic",0)>0 and p.cash<=cash_med-p.crisis.TREAT_COST,"actual regional treatment paid")
 check(p.economy.crisis_spent>=p.crisis.TREAT_COST,"treatment recorded by crisis ledger")
 # Put paid cargo and stock on disk; transient job paths are deliberately not saved.
 keeper.node.position=s.cell_world(warehouse)
 if keeper.cargo.is_empty():l.collect(warehouse,keeper,"plant",1)
 if int(l.sites[warehouse].stock.get("plant",0))==0:l.restock(warehouse,"plant",1)
 keeper.assist=true
 var expected_cargo:Dictionary=keeper.cargo.duplicate()
 var expected_stock:Dictionary=l.sites[warehouse].stock.duplicate()
 var expected_cash:int=p.cash
 p.management.open();p.management.choose_tab(4)
 check(p.management.listing.find_children("*","Button",true,false).any(func(b):return b.text.begins_with("飼料倉庫")),"management employee page exposes paid regional build")
 p.management.close();p.persist();p.queue_free();await process_frame
 p=load("res://Park.tscn").instantiate();p.save_path="user://phase49-regional.cfg"
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.set_speed(0)
 s=p.staff;l=s.logistics
 check(l.sites.size()==4 and l.upkeep()==9 and l.sites[warehouse].zone=="starter","regional sites and assignments survive actual save/reload")
 check(l.sites[warehouse].stock==expected_stock and s.workers[0].cargo==expected_cargo and s.workers[0].assist and p.cash==expected_cash,"saved paid inventory, cargo, assignment preference and cash conserved")
 check(not s.route(s.SPAWN,warehouse).is_empty(),"restored station has working route")
 var travel:Dictionary=p.guests.travel_options(p.guests.START)
 check(travel.has(p.guests.START) and not travel.has(warehouse),"visitor graph never treats staff-only building as public road")
 p.queue_free();await process_frame
 quit(1 if failures else 0)
