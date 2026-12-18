extends SceneTree
const SLOTS=preload("res://ParkSaveSlots.gd")
var p:Node
func _initialize():call_deferred("run")
func line(a:int,b:int,y:int)->Array:
 var out:Array=[]
 for x in range(a,b+1):out.append(Vector2i(x,y))
 return out
func road(a:Vector2i,b:Vector2i)->bool:
 var q:Dictionary=p.advanced_build.road_plan(a,b,"corner","boardwalk",1.5)
 return q.valid and p.advanced_build.apply(q)
func run():
 seed(3333)
 var id:="phase33demo"
 p=load("res://Park.tscn").instantiate();p.save_path=SLOTS.path(id);root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
 p.slot_mode="sandbox";p.slot_name="四線觀光示範園區";p.sandbox=true;p.cash=5000;p.set_speed(0)
 var t:Node=p.transport
 if not road(Vector2i(-24,1),Vector2i(-24,4)) or not road(Vector2i(-9,1),Vector2i(-9,4)):print("DEMO road fail");quit(1);return
 p.market.select_species("deer")
 if not p.market.quick_build(5):print("DEMO habitat fail");quit(1);return
 p.market.sex="F";p.market.buy();p.market.sex="M";p.market.buy();p.market.close()
 if not road(Vector2i(6,1),Vector2i(13,1)):print("DEMO east road fail");quit(1);return
 var placements:Dictionary={"train":line(-15,-10,2),"safari":line(6,13,0),"cable":line(-22,-16,0),"boat":line(-22,-11,4)}
 if not t.dig(placements.boat):print("DEMO water fail");quit(1);return
 for k in placements:
  var ns:Array=placements[k]
  var r:int=t.construct(k,ns,[0,3,ns.size()-1] if k=="train" else [0,ns.size()-1])
  if r<=0 or not t.set_enabled(r,true):
   print("DEMO route fail ",k," ",t.plan(k,ns,[0,ns.size()-1]))
   for c in ns:print("CELL ",c," road ",p.staff.road(c)," protected ",p.construction.protected_path(c)," occupied ",t.occupied(c)," habitat ",p.habitats.region_at(c)," usable ",t.cell_ok(c,k)," access ",t.station_access(c,k))
   quit(1);return
 t.change_fare(1,-3);t.change_fare(2,-2);t.change_fare(4,-3);t.routes[4].speed=1.25;t.routes[4].interval=2.0
 p.choose(0);p.build();p.feed();p.feed();p.staff.build("prep");p.staff.hire("keeper");p.staff.hire("cleaner");p.staff.hire("mechanic")
 for k in ["restaurant","drink","toilet","education","pavilion"]:
  var done:=false
  for c in p.guests.reachable:
   for d in p.guests.DIRS:
    if p.guests.build(c+d,k):done=true;break
   if done:break
 var start_cash:int=p.cash
 p.persist()
 var out:String=OS.get_environment("P33_OUT")
 DirAccess.make_dir_recursive_absolute(out)
 var f:=FileAccess.open(out.path_join("phase33-demo.pond"),FileAccess.WRITE);f.store_string(SLOTS.export_slot(id));f.close()
 p.set_speed(1)
 for i in 16800:
  p.simulate(.1)
  if (i+1)%1200==0:
   print("DEMO DAY ",p.economy.day," cash=",p.cash," riders=",t.rides," views=",t.viewed)
   await process_frame
 p.set_speed(0);p.persist()
 var rows:Dictionary={}
 for r in t.routes.values():
  rows[r.kind]={"boarded":r.boarded,"delivered":r.delivered,"income":r.income,"views":r.views,"health":r.health,"repairs":r.repairs,"cost":r.cost}
 print("DEMO RESULT ",JSON.stringify({"routes":rows,"start_cash":start_cash,"cash":p.cash,"guests":p.visitors.size(),"staff":p.staff.workers.size(),"total":p.economy.total(),"closed":p.crisis.closed(),"sick":p.crisis.sick.size()}))
 f=FileAccess.open(out.path_join("phase33-operated.pond"),FileAccess.WRITE);f.store_string(SLOTS.export_slot(id));f.close()
 quit(0 if p.cash>0 and t.rides>0 and not p.crisis.closed() else 1)
