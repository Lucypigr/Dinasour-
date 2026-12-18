extends SceneTree
var p:Node
var fail:=0
func check(ok:bool,msg:String):
 print("PASS " if ok else "FAIL ",msg)
 if not ok:fail+=1
func _initialize():call_deferred("run")
func start()->Node:
 var q:Node=load("res://Park.tscn").instantiate()
 q.save_path="user://p33-test.cfg";root.add_child(q);q.set_process(false);q.set_speed(0);return q
func run():
 p=start();await process_frame
 p.cash=5000
 var t:Node=p.transport
 var nodes:Array=[]
 for x in range(-22,-15):nodes.append(Vector2i(x,2))
 var plan:Dictionary=t.plan("train",nodes,[0,3,6])
 print("TRAIN PLAN ",plan)
 check(plan.valid,"three station train route")
 if not plan.valid:quit(1);return
 var cash:int=p.cash
 var id:int=t.construct("train",nodes,[0,3,6])
 check(id>0 and p.cash==cash-plan.price,"paid train construction")
 if id<=0:quit(1);return
 var r:Dictionary=t.routes[id]
 check(t.set_enabled(id,true),"enable train")
 var g:Dictionary=p.guests.spawn(false)
 g.node.position=p.construction.walk_world(r.stations[0]);g.age=5.0;g.budget=20
 check(p.guests.goal(g,r.stations[0],"transport_walk"),"walk to train station")
 g.transit={"route":id,"from":0,"to":6,"arrived":0.0}
 var start_pos:Vector3=g.node.position;var ridden:=false;var moved:=false;var paid:=false
 var before:int=p.cash
 for i in 180:
  p.elapsed+=.1;t.step_guest(g,.1);t.step(.1)
  if g.state=="transport_ride":ridden=true;moved=moved or g.node.position.distance_to(start_pos)>2.0
  if r.boarded>0:paid=true
  if r.delivered>0:break
 check(ridden and moved,"real guest rode and changed position")
 check(paid and r.income==4 and p.cash==before+4 and g.budget==16,"fare charged exactly once")
 check(r.delivered==1 and p.construction.walk_cell(g.node.position)==r.stations[6],"real destination disembark")
 check(p.economy.total().transport_sales==4 and p.economy.upkeep_rate()>=t.upkeep(),"accounting and upkeep")
 p.persist();p.queue_free();await process_frame;await process_frame
 p=start();await process_frame
 check(p.transport.routes.has(id) and p.transport.routes[id].income==4,"train persisted")
 print("RESULT failures=",fail);quit(1 if fail else 0)
