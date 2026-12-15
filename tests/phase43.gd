extends "res://tests/marine_suite.gd"
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 await fresh("user://marine-structure.cfg")
 var c:=build_enclosure()
 var id:int=p.habitats.region_at(c)
 check(p.aquarium.preset(c,"reef"),"editable reef preset")
 check(p.aquarium.tanks.size()>90 and p.aquarium.depth(Vector2i(8,3))==3,"actual raised sea volume")
 var top:=Vector2i(8,2)
 check(p.aquarium.edit(top,"deepen"),"expand tank to public entrance")
 check(p.aquarium.edit(Vector2i(9,3),"deepen"),"increase cell depth")
 check(p.aquarium.edit(Vector2i(9,3),"shallower"),"decrease cell depth")
 check(p.aquarium.edit(top,"fresh"),"freshwater setting")
 check(not p.aquarium.rejection("blue_tang",id).is_empty(),"saltwater fish rejects freshwater")
 check(p.aquarium.edit(top,"salt"),"restore seawater")
 check(p.aquarium.place(Vector2i(7,2),"circulation"),"paid service device")
 check(p.aquarium.place(Vector2i(9,2),"temperature"),"paid temperature device")
 check(p.aquarium.place(Vector2i(10,4),"coral"),"coral actual obstacle")
 check(p.aquarium.place(Vector2i(10,5),"seagrass"),"seagrass construction")
 check(p.aquarium.place(Vector2i(10,6),"cave"),"cave obstacle")
 check(p.aquarium.tunnel_edit(top,"entrance"),"tunnel entrance")
 check(p.aquarium.tunnel_path(id).is_empty(),"incomplete tunnel not used")
 for z in range(3,13):check(p.aquarium.tunnel_edit(Vector2i(8,z),"straight"),"transparent tunnel segment "+str(z))
 check(p.aquarium.tunnel_edit(Vector2i(8,13),"entrance"),"tunnel exit")
 var route:Array=p.aquarium.tunnel_path(id)
 check(route.size()==14 and route[0]==Vector2i(8,1) and route[-1]==Vector2i(8,14),"connected road-to-road tunnel")
 check(p.aquarium.surface_node(top)!=p.aquarium.tunnel_node(top),"separate navigation height IDs at same grid")
 check(not p.guests.road(top) and not p.staff.walkable(top),"no ground or staff traversal through water")
 check(p.aquarium.space(id,"blue_tang").cells.has(Vector2i(8,8)) and p.aquarium.bottom(Vector2i(8,8))>=1.9,"swimming above solid tunnel roof")
 p.sandbox=true
 p.market.select_species("blue_tang");p.market.target=c
 check(p.market.buy(),"purchase reef fish")
 var i:int=p.animals.size()-1
 p.animals[i].position=p.construction.cell_world(Vector2i(8,8))+Vector3.UP*2.2
 var g:Dictionary=p.guests.spawn(false)
 g.node.position=p.construction.cell_world(Vector2i(8,1))
 check(p.aquarium.choose_guest(g),"guest selects aquarium by actual connected public route")
 var end:Vector2i=route[-1]
 var in_tunnel:=false
 var above:=false
 for n in 600:
  p.guests.step(.1)
  if not is_instance_valid(g.node):break
  var q:Vector2i=p.construction.cell(g.node.position)
  if p.aquarium.tunnels.has(q):
   in_tunnel=true
   above=above or p.animals[i].position.y>g.node.position.y+1.8
  if g.get("aquarium_done",false):break
 check(in_tunnel and above,"actual guest traverses glass below animal")
 check(g.get("aquarium_done",false) and p.construction.cell(g.node.position)==end and p.aquarium.crossings>0,"actual guest emerges at opposite road")
 check(g.seen>0 and g.satisfaction>70,"actual observation improves visitor satisfaction")
 check(p.aquarium.observe(Vector2i(8,8)) and p.camera.projection==Camera3D.PROJECTION_PERSPECTIVE,"underwater view camera")
 check(p.aquarium.observe(Vector2i(8,8)),"return to prior camera")
 p.aquarium.tanks[top].quality=36;p.aquarium.tanks[top].oxygen=45
 var worker:Dictionary={"zone":null,"role":"mechanic"}
 var jobs:Array=p.staff.job_candidates(worker)
 var job:Dictionary={}
 for j in jobs:
  if j.kind=="filter" and j.target==Vector2i(7,2):job=j;break
 # Degrade shared pool, not merely one tile.
 for n:Vector2i in p.aquarium.tanks:p.aquarium.tanks[n].quality=44;p.aquarium.tanks[n].oxygen=51
 jobs=p.staff.job_candidates(worker)
 for j in jobs:
  if j.kind=="filter" and j.target==Vector2i(7,2):job=j;break
 check(not job.is_empty(),"marine mechanism assigned to mechanic")
 if not job.is_empty():
  var cash:int=p.cash;var before:float=p.aquarium.quality(id)
  p.staff.complete_job({"job":job,"role":"mechanic"})
  check(p.cash==cash-p.staff.REPAIR_COST and p.aquarium.quality(id)>before,"paid device maintenance improves water")
 check(not p.aquarium.tunnel_edit(Vector2i(8,5),"remove"),"occupied tank refuses structural deletion")
 check(p.aquarium.edit(Vector2i(11,2),"deepen"),"safe occupied aquarium extension")
 for sz in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=sz;await process_frame;p.habitat_art.open();p.habitat_art.category=11;p.habitat_art.target=c;p.habitat_art.update();await process_frame
  check(p.ui.get_rect().size.x<=sz.x+1,"aquarium mobile construction "+str(sz))
  p.habitat_art.close()
 await fresh("user://marine-quick.cfg")
 p.sandbox=true;p.market.open();p.market.select_species("mosasaurus")
 check(p.market.quick_build(),"large marine market quick-build")
 var dest:int=p.market.destination()
 check(dest>=0 and p.aquarium.space(dest,"mosasaurus").volume>=S.MARINE.mosasaurus.volume,"large tank has sufficient navigable volume")
 check(p.market.buy(),"large marine genuine purchase")
 p.queue_free();await process_frame
 print("Phase 43: %d failures"%fails);quit(1 if fails else 0)
