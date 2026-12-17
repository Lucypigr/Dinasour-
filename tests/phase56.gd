extends SceneTree
const S=preload("res://ParkSpecies.gd")
var p:Node
var fails:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func _initialize():call_deferred("run")
func start(path:String)->Node:
 var park:Node=load("res://Park.tscn").instantiate()
 park.save_path=path;root.add_child(park);park.set_process(false);park.set_speed(0);park.cash=100000
 return park
func run():
 p=start("user://p32-test.cfg")
 await process_frame
 var b:Node=p.advanced_build
 var m:RefCounted=p.construction
 var a:=Vector2i(-8,3)
 var approach:Dictionary=b.road_plan(Vector2i(-8,1),a,"corner","boardwalk",1.5)
 check(b.apply(approach),"ground approach from starter")
 var plan:Dictionary=b.road_plan(a,Vector2i(-14,9),"diagonal","boardwalk",1.5)
 check(plan.valid,"diagonal real route plan")
 var cash:int=p.cash
 check(b.apply(plan),"actual diagonal construction")
 check(p.cash==cash-plan.price,"exactly one paid construction")
 check(p.guests.route(a,Vector2i(-14,9)).size()==7,"guest graph diagonal route")
 check(p.staff.route(a,Vector2i(-14,9)).size()==7,"staff graph same diagonal route")
 var g:Dictionary=p.guests.spawn(false)
 g.node.position=m.walk_world(a)
 check(p.guests.goal(g,Vector2i(-14,9),"roam"),"guest has actual route")
 for i in 160:p.guests.walk_route(g,.1)
 check(g.path.is_empty() and m.walk_cell(g.node.position)==Vector2i(-14,9),"guest walked diagonal 3D position")
 var w:Dictionary=p.staff.new_worker(500,"keeper")
 w.node.position=m.walk_world(a)
 w.path=p.staff.route(a,Vector2i(-14,9));w.state="to_rest"
 for i in 240:p.staff.walk(w,.1)
 check(w.path.is_empty() and m.walk_cell(w.node.position)==Vector2i(-14,9),"worker walked diagonal 3D position")
 # Elevated bridge on an independent network from the diagonal road.
 var high:Dictionary=b.road_plan(Vector2i(-14,9),Vector2i(-14,18),"bridge","boardwalk",1.5)
 check(high.valid,"high plan "+str(high.get("message")))
 check(b.apply(high),"high connected construction")
 var top:Vector2i=m.upper_node(Vector2i(-14,13))
 check(m.decks.has(top) and is_equal_approx(float(m.decks.get(top,[0])[0]),4.5),"separate deck saved")
 var finish:=Vector2i(-14,18)
 g.node.position=m.walk_world(Vector2i(-14,9))
 check(p.guests.goal(g,finish,"roam"),"guest route over high road")
 var max_y:=0.0
 for i in 300:
  p.guests.walk_route(g,.1);max_y=maxf(max_y,g.node.position.y)
 check(g.path.is_empty() and m.walk_cell(g.node.position)==finish and max_y>4.4,"guest actually ascends descends bridge")
 w.node.position=m.walk_world(Vector2i(-14,9));w.erase("phase32_origin");w.path=p.staff.route(Vector2i(-14,9),finish)
 max_y=0.0
 for i in 400:
  p.staff.walk(w,.1);max_y=maxf(max_y,w.node.position.y)
 check(w.path.is_empty() and m.walk_cell(w.node.position)==finish and max_y>4.4,"worker actually ascends descends bridge")
 check(not p.staff.allowed(top,Vector2i(-14,13)),"upper never connects to lower without ramp")
 var records:Array=b.records("entrance")
 check(records.size()>=6,"original entrance assembly")
 var group:Array=[]
 for r in records:group.append([b.rotated(r[0],1),b.row(r[1].kind,2)])
 var blueprint:Dictionary=b.part_plan(Vector2i(-18,13),group)
 check(blueprint.valid and b.apply(blueprint),"atomic group with rotations")
 var after:int=p.cash;var snap:Dictionary=m.snapshot()
 check(not b.apply(blueprint) and p.cash==after and m.snapshot()==snap,"duplicate plan rejected atomically")
 check(b.save_group(Vector2i(-21,12),Vector2i(-17,16),"my gate"),"save custom group")
 check(b.undo_last() and not m.modules.has(Vector2i(-18,13)),"undo entire group and refund")
 var parsed:Dictionary=b.blueprint_plan(Vector2i(-20,18),"my gate",0)
 check(parsed.valid and b.apply(parsed),"custom blueprint actual placement")
 var paint:Dictionary=b.paint_plan(Vector2i(-8,18),"desert",1)
 check(paint.valid and b.apply(paint),"local paint brush")
 check(m.painted.size()==9,"nine local material cells")
 var service:Dictionary=b.blueprint_plan(Vector2i(-25,1),"service",1)
 check(service.valid and b.apply(service),"preset places actual paid food drink and bench")
 check(p.guests.facilities.size()==3,"three functioning service facilities")
 check(b.apply(b.road_plan(Vector2i(-21,1),Vector2i(-21,3),"corner","pavers",1.8)),"habitat approach")
 var land:Dictionary=b.blueprint_plan(Vector2i(-21,3),"savanna",0)
 check(land.valid and b.apply(land),"savanna preset places real fences gates and vegetation "+str(land.get("message")))
 check(p.habitats.usable(p.habitats.region_at(Vector2i(-18,5))),"savanna actual usable habitat")
 var wet:=Vector2i(-18,6)
 check(p.wetland.edit(wet,"shallow"),"existing wetland system digs real water")
 check(m.wet_cells.has(wet),"real water remains in animal simulation")
 check(b.apply(b.road_plan(Vector2i(-24,1),Vector2i(-24,6),"corner","pavers",1.8)),"bridge approach")
 var water_bridge:Dictionary=b.road_plan(Vector2i(-24,6),Vector2i(-5,6),"stairs","concrete",1.8)
 check(water_bridge.valid and b.apply(water_bridge),"stair bridge actually crosses water and enclosed habitat "+str(water_bridge.get("message")))
 check(m.wet_cells.has(wet) and m.decks.has(m.upper_node(wet)) and p.habitats.usable(p.habitats.region_at(wet)),"wetland and high deck stay distinct")
 var crossing:=Vector2i(-11,6)
 check(m.paths.has(crossing) and m.decks.has(m.upper_node(crossing)) and not p.staff.allowed(crossing,m.upper_node(crossing)),"ground and deck cross at same grid coordinate but not connected")
 check(m.walk_cell(m.walk_world(crossing))==crossing and m.walk_cell(m.walk_world(m.upper_node(crossing)))==m.upper_node(crossing),"world height identifies actual crossing layer")
 var approach2:Dictionary=b.road_plan(Vector2i(-5,6),Vector2i(-5,10),"corner","pavers",1.8)
 check(approach2.valid and b.apply(approach2),"second connected approach")
 var curve:Dictionary=b.road_plan(Vector2i(-5,10),Vector2i(0,13),"curve","gravel",1.5)
 check(curve.valid and b.apply(curve) and not m.curves.is_empty(),"rounded road added to live network")
 var bend:Array=[]
 for i in range(1,b.line(Vector2i(-5,10),Vector2i(0,13),"curve").size()-1):
  var seq:Array=b.line(Vector2i(-5,10),Vector2i(0,13),"curve")
  var points:Array=m.bend_points(seq[i-1],seq[i],seq[i+1])
  if points.size()>0:bend=points
 check(bend.size()==4 and bend[0].distance_to(bend[-1])>0.2,"rounded geometry generates real quadratic traversal points")
 # insufficient cash must not mutate even a geometrically valid blueprint
 var saved_cash:int=p.cash;var before_cash:Dictionary=m.snapshot()
 var candidate:Dictionary=b.part_plan(Vector2i(12,12),[[Vector2i.ZERO,b.row("wall")]])
 p.cash=0
 check(candidate.valid and not b.apply(candidate) and m.snapshot()==before_cash and p.cash==0,"insufficient funds no partial change")
 p.cash=saved_cash
 var before:Dictionary=m.snapshot()
 p.persist();w.node.queue_free()
 p.queue_free();await process_frame
 p=start("user://p32-test.cfg");await process_frame
 var after_save:Dictionary=p.construction.snapshot()
 for key in before:
  if before[key]!=after_save[key]:print("DIFF ",key," before=",before[key]," after=",after_save[key])
 check(after_save==before,"new construction save roundtrip")
 check(p.guests.reachable.has(p.construction.upper_node(Vector2i(-14,13))),"reload actual upper network")
 check(p.advanced_build.user_blueprints.has("my gate"),"custom blueprint local persistence")
 var b2:Node=p.advanced_build
 var move:Dictionary=b2.move_plan(Vector2i(-20,18),Vector2i(-17,22),Vector2i(12,12),1)
 check(move.valid and b2.apply(move),"atomic move of selected group")
 check(b2.undo_last(),"atomic move undo")
 p.habitat_target=Vector2i(-18,5);p.habitat_animal=0;p.habitat_starter=false;p.transfer_animal()
 p.guests.refresh_views()
 check(p.relocated[0] and p.guests.views.any(func(v):return p.construction.is_upper(v.cell)),"high bridge becomes actual animal observation destination")
 check(p.guests.views.filter(func(v):return p.construction.is_upper(v.cell)).all(func(v):return p.guests.reachable.has(v.cell)),"all elevated observation points are in the actual guest graph")
 check(S.DATA.size()==115,"all species retained")
 print("RESULT failures=",fails);quit(1 if fails else 0)
