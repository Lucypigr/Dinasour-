extends SceneTree
var p:Node
var fail:=0
func _initialize():call_deferred("run")
func check(ok:bool,msg:String):
 print("PASS " if ok else "FAIL ",msg)
 if not ok:fail+=1
func start()->Node:
 var a:Node=load("res://Park.tscn").instantiate()
 a.save_path="user://p33-edge.cfg";root.add_child(a);a.set_process(false);a.guide.dismiss();a.set_speed(0);return a
func run():
 p=start();await process_frame;p.cash=5000
 var t:Node=p.transport
 var ns:Array=[]
 for x in range(-22,-15):ns.append(Vector2i(x,2))
 var cash:int=p.cash
 check(not t.plan("train",[ns[0],ns[2],ns[5]],[0,2]).valid,"discontinuous route rejected")
 p.cash=1
 check(t.construct("train",ns,[0,6])==0 and p.cash==1,"insufficient funds atomic")
 p.cash=cash
 var id:int=t.construct("train",ns,[0,6])
 if id<=0:quit(1);return
 var r:Dictionary=t.routes[id];t.set_enabled(id,true)
 var vehicle:Dictionary=r.vehicles[0]
 for i in 10:
  var g:Dictionary=p.guests.spawn(false)
  g.age=5;g.budget=20;g.node.position=p.construction.walk_world(r.stations[0]);g.transit={"route":id,"from":0,"to":6,"arrived":float(i)};g.state="transport_queue"
 t.step(.1)
 check(vehicle.riders.size()==8 and t.queue_count(id)==2,"capacity and queue enforced")
 check(r.income==32,"only boarded passengers charged")
 for i in 35:t.step(.1)
 check(vehicle.pos>0 and vehicle.pos<6,"in-flight state before save")
 var before:int=p.cash
 p.persist();p.queue_free();await process_frame;await process_frame
 p=start();await process_frame;t=p.transport
 if not t.routes.has(id):check(false,"active route restored");quit(1);return
 r=t.routes[id];vehicle=r.vehicles[0]
 check(vehicle.riders.size()==8 and p.cash==before and vehicle.pos>0,"in-flight riders and money restored")
 t.set_enabled(id,false)
 for i in 150:t.step(.1)
 check(t.empty_fleet(r) and t.queue_count(id)==0 and r.income==32,"shutdown drains moving riders without duplicate fares")
 var safe:=true
 for g in p.visitors:
  if g.has("transit") or not p.guests.reachable.has(p.construction.walk_cell(g.node.position)):safe=false
 check(safe,"all guests safely on reachable roads")
 check(t.remove_route(id) and not t.routes.has(id),"route teardown")
 # Ring on a two-row strip; choose stations on road edge.
 var loop:Array=[Vector2i(-22,2),Vector2i(-21,2),Vector2i(-20,2),Vector2i(-20,3),Vector2i(-21,3),Vector2i(-22,3)]
 var lid:int=t.construct("safari",loop,[0,2],true)
 check(lid>0,"closed ring construction")
 if lid>0:
  var lr:Dictionary=t.routes[lid];t.set_enabled(lid,true)
  for i in 180:t.step(.1)
  check(lr.vehicles[0].pos>=0 and lr.vehicles[0].pos<loop.size(),"ring positions wrap")
  t.set_enabled(lid,false)
  for i in 120:t.step(.1)
  check(t.modify(lid,loop,[0,1,2],true) and lr.stations.size()==3,"paid station modification")
 print("RESULT failures=",fail);quit(1 if fail else 0)
