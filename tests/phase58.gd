extends SceneTree
var p:Node
var fail:=0
func check(ok:bool,msg:String):
 print("PASS " if ok else "FAIL ",msg)
 if not ok:fail+=1
func _initialize():call_deferred("run")
func line(a:int,b:int,y:int)->Array:
 var out:Array=[]
 for x in range(a,b+1):out.append(Vector2i(x,y))
 return out
func road(a:Vector2i,b:Vector2i)->bool:
 var q:Dictionary=p.advanced_build.road_plan(a,b,"corner","boardwalk",1.5)
 if not q.valid:print("ROAD ",q.message)
 var ok:bool=q.valid and p.advanced_build.apply(q)
 if not ok:print("ROAD APPLY ",q," speed ",p.clock.speed)
 return ok
func start()->Node:
 var q:Node=load("res://Park.tscn").instantiate()
 q.save_path="user://p33-all.cfg";root.add_child(q);q.set_process(false);q.set_speed(0);return q
func run():
 p=start();await process_frame
 p.cash=5000;p.guide.dismiss();p.set_speed(0);p.sandbox=true
 var t:Node=p.transport
 var plans:Dictionary={"train":line(-22,-16,2),"safari":line(-15,-10,2),"cable":line(-22,-16,0),"boat":line(-22,-11,4)}
 check(not t.plan("boat",plans.boat,[0,11]).valid,"dry land cannot be navigated")
 check(road(Vector2i(-24,1),Vector2i(-24,4)),"west harbour access")
 check(road(Vector2i(-9,1),Vector2i(-9,4)),"east harbour access")
 check(t.dig(plans.boat),"paid real water excavation")
 var ids:Dictionary={}
 for kind in plans:
  var ns:Array=plans[kind]
  var q:Dictionary=t.plan(kind,ns,[0,ns.size()-1])
  print("PLAN ",kind," ",q.reason)
  check(q.valid,kind+" valid route")
  if not q.valid:continue
  var cost:int=p.cash
  var id:int=t.construct(kind,ns,[0,ns.size()-1])
  check(id>0 and p.cash==cost-q.price,kind+" paid actual construction")
  if id<=0:continue
  ids[kind]=id
  check(t.set_enabled(id,true),kind+" opens")
  var r:Dictionary=t.routes[id]
  var g:Dictionary=p.guests.spawn(false)
  g.node.position=p.construction.walk_world(r.stations[0]);g.age=5.0;g.budget=20
  check(p.guests.goal(g,r.stations[0],"transport_walk"),kind+" actual walk")
  g.transit={"route":id,"from":0,"to":ns.size()-1,"arrived":0.0}
  var origin:Vector3=g.node.position
  var ridden:=false
  for i in 240:
   p.elapsed+=.1;t.step_guest(g,.1);t.step(.1)
   if g.state=="transport_ride" and g.node.position.distance_to(origin)>2:ridden=true
   if r.delivered>0:break
  check(ridden and r.delivered==1 and p.construction.walk_cell(g.node.position)==r.stations[ns.size()-1],kind+" moving passenger and disembark")
  check(r.income==t.TYPES[kind].fare and g.budget==20-r.income,kind+" one fare")
  t.set_enabled(id,false)
  for i in 240:t.step(.1)
  check(t.empty_fleet(r),kind+" safe closure")
 check(ids.size()==4,"all 4 transport types")
 if ids.has("boat"):
  check(t.bridge_clear(Vector2i(-18,4),4.5) and not t.bridge_clear(Vector2i(-18,4),1.5),"boat bridge clearance enforced")
 if ids.size()!=4:quit(1);return
 var train:Dictionary=t.routes[ids.train]
 var cash:int=p.cash
 check(t.change_fleet(ids.train,1) and p.cash==cash-t.TYPES.train.vehicle,"paid additional vehicle")
 t.change_fare(ids.train,-12)
 check(train.fare==0,"free fare supported")
 train.health=25.0
 check(t.repair_jobs().any(func(j):return j.uid==ids.train),"real staff repair order")
 check(p.staff.hire("mechanic"),"paid mechanic hire")
 for i in 600:
  p.elapsed+=.1;p.staff.step(.1)
  if train.health==100.0:break
 check(train.health==100.0 and train.repairs==t.REPAIR,"employee walks and completes paid repair")
 check(t.set_enabled(ids.train,true),"restart repaired route")
 p.climate.enabled=true;p.climate.kind="storm"
 check(p.climate.active() and t.reason(train)=="天候","storm stops operation")
 p.climate.kind="clear"
 check(t.reason(train).is_empty(),"clear weather resumes operation")
 check(t.remove_route(ids.boat) and not t.routes.has(ids.boat),"stopped route dismantled")
 p.persist();p.queue_free();await process_frame;await process_frame
 p=start();await process_frame
 check(p.transport.routes.size()==3 and p.transport.public_water.size()==12,"saved routes and real water restored")
 print("RESULT failures=",fail);quit(1 if fail else 0)
