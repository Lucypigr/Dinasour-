extends SceneTree
## Regression for physical care, local sanitation and bounded return service.
var failures:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 seed(2730)
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase50-care.cfg"
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 p.cash=10000
 p.market.open();p.market.select_species("zebra")
 if not p.market.quick_build() or not p.market.buy() or not p.market.buy():
  check(false,"two actual paid acquisitions in real habitat");quit(1);return
 p.market.close()
 var a:int=p.animals.size()-2
 var b:int=p.animals.size()-1
 var feeder:Vector2i=p.market.target
 var center:Vector3=p.construction.cell_world(feeder)
 p.animals[a].position=p.construction.grounded(center+Vector3(.82,0,0))
 p.animals[b].position=p.cell_slot(a,feeder)
 p.hunger[a]=10
 p.plan_goal(a,"food",feeder)
 var goal:Vector3=p.brains[a].goal
 check(goal.distance_to(p.animals[b].position)>.65,"care approach avoids occupied legacy parity slot")
 check(p.reached_care_waypoint(a,goal,true),"real animal within physical reach can finish collision-blocked food approach")
 var supply:int=p.habitat_food[feeder]
 p.behavior_tick(a,.1)
 check(p.habitat_food[feeder]==supply-1 and p.hunger[a]==48 and p.eating[a]>0,"normal behavioral tick consumes exactly one paid portion and starts animation")
 var outside:Vector2i=p.habitats.neighbors(feeder)[0]
 p.animals[a].position=p.construction.cell_world(outside)
 p.eating[a]=0;p.brains[a].reset();p.hunger[a]=10
 p.plan_goal(a,"food",feeder)
 check(not p.reached_care_waypoint(a,p.brains[a].goal,true),"cannot complete care from a different resource cell")
 supply=p.habitat_food[feeder]
 p.behavior_tick(a,.01)
 check(p.habitat_food[feeder]==supply and p.hunger[a]==10,"travel cannot consume food remotely")
 p.animals[a].position=p.construction.cell_world(feeder)
 p.plan_goal(a,"food",feeder);p.plan_goal(b,"food",feeder)
 check(p.brains[a].goal.distance_to(p.brains[b].goal)>.65,"simultaneous care routes reserve separate approaches")
 var s:Node=p.staff
 check(s.build("cleaning") and s.hire("cleaner"),"paid tools and paid worker")
 var station:Variant=s.logistics.find_site(null)
 check(station!=null and s.logistics.build("cleaning",station),"paid local cleaning station")
 var cleaner:Dictionary=s.workers[0]
 var at:=Vector2i(0,-1)
 var adjacent:=Vector2i(1,-1)
 var distant:=Vector2i(2,-1)
 cleaner.node.position=s.cell_world(at);cleaner.zone="starter"
 s.waste[adjacent]=3
 var job:Dictionary={"kind":"clean","target":adjacent,"priority":70}
 check(s.prep_site(cleaner,job,at)==adjacent,"existing purchased tools do not trigger a redundant depot visit")
 s.decide(cleaner)
 check(cleaner.job.get("anchor")==at and cleaner.job.target==adjacent and cleaner.state=="to_job","worker chooses an accessible adjacent work anchor")
 s.waste[at]=1;s.waste[distant]=2
 check(s.plan_sweep(cleaner)==1 and s.task_reserved({"kind":"clean","target":at},-1),"local sweep reserves reachable dirt and cannot double dispatch")
 var steps:=0
 while not cleaner.job.is_empty() and steps<60:
  s.step(.1);steps+=1
 check(steps>5 and not s.waste.has(adjacent) and not s.waste.has(at),"actual timed sanitation clears reachable cells")
 check(s.waste.has(distant) and p.construction.cell(cleaner.node.position)==at,"cleaning cannot erase remote dirt or teleport worker")
 var sim:Node=p.guests
 var road:=Vector2i(9,1)
 for x in range(6,10):p.construction.paths[Vector2i(x,1)]=true
 sim.rebuild_network()
 var drink:=Vector2i(7,0)
 check(sim.build(drink,"drink"),"paid reachable return-route drink facility")
 var g:Dictionary=sim.spawn(false)
 g.node.position=p.construction.cell_world(road)
 g.needs=[90.0,15.0,90.0,90.0];g.budget=40;g.leave=true
 p.arrival=10000
 var before:int=p.cash
 var goods:int=p.economy.goods_cost
 sim.choose_exit(g)
 check(g.state=="service" and g.target==drink and not g.path.is_empty(),"thirsty departing guest selects reachable real service")
 check(not sim.consume(g) and p.cash==before,"cannot collect money or satisfy need remotely")
 var left:=false
 for i in 1000:
  sim.step(.1)
  if not p.visitors.has(g):left=true;break
 check(left and g.return_services==["drink"],"bounded service detour followed by physical departure")
 check(p.cash==before+p.economy.price("drink")-p.economy.GOODS.drink and p.economy.goods_cost==goods+p.economy.GOODS.drink,"one drink purchase pays normal stock cost and debits budget")
 check(g.needs[1]>15,"actual return service improves thirst at departure")
 var poor:Dictionary=sim.spawn(false)
 poor.node.position=p.construction.cell_world(road)
 poor.needs=[90.0,15.0,90.0,90.0];poor.budget=0;poor.leave=true
 sim.choose_exit(poor)
 check(poor.state=="exit" and poor.path[-1]==sim.START,"unaffordable service cannot trap departing visitor")
 p.queue_free();await process_frame
 quit(1 if failures else 0)
