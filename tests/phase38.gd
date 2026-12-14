extends "res://tests/aviary_suite.gd"
func _initialize():call_deferred("extra")
func extra():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 var path:="user://phase38-aviary.cfg"
 await fresh(path);p.sandbox=true
 build_enclosure()
 var target:=Vector2i(6,2);var id:int=p.habitats.region_at(target)
 for theme in p.aviary.THEMES:
  check(p.aviary.preset(target,theme),theme+" theme")
  check(p.aviary.sealed(id).closed,theme+" sealed")
 check(p.aviary.build_roof(target,"mesh"),"lower roof")
 check(not p.aviary.rejection("quetzalcoatlus",id).is_empty(),"low roof rejects large wings")
 check(p.aviary.build_roof(target,"dome"),"correct large canopy")
 check(p.aviary.build_door(target,"keeper"),"keeper anti-escape gate")
 for kind in p.aviary.PROPS:
  if p.aviary.props.values().has(kind):
   check(true,kind+" existing theme facility");continue
  var cells:Array=p.habitats.regions[id].cells if kind!="high_walk" else [Vector2i(16,1)]
  var placed:=false
  for c in cells:
   if p.aviary.valid_prop(c,kind):
    placed=p.aviary.place(c,kind);break
  check(placed,kind+" actual facility")
 check(p.aviary.props.values().has("high_walk"),"elevated pathway")
 # Rebuild one clear enclosure for the actual wetland and visitor path.
 for c in p.aviary.props.keys():
  if p.aviary.props[c]!="high_walk":p.aviary.remove(c)
 var pond:=Vector2i(13,8)
 check(p.wetland.edit(pond,"shallow",true),"real shallow pool")
 check(p.wetland.edit(pond,"deep"),"deeper connected cell")
 for k in ["great_white_pelican","white_stork"]:
  p.market.select_species(k);p.market.target=target
  check(p.market.buy(),k+" wetland purchase")
  var i:int=p.animals.size()-1;var uid:int=p.population.records[i].id
  p.hunger[i]=100.;p.welfare.individuals[i].water=100.;p.welfare.individuals[i].energy=100.
  check(p.wetland.start(i),k+" water start")
  var wet:=false
  for j in 2000:
   if not p.wetland.states.has(uid):break
   p.wetland.step_animal(i,.1)
   if p.construction.wet_cells.has(p.construction.cell(p.animals[i].position)):wet=true
  check(wet,k+" real water movement")
  p.wetland.release(uid)
  if k=="great_white_pelican":
   p.guests.refresh_views()
   var guest:Dictionary=p.guests.spawn(false)
   var dest:=Vector2i(16,1)
   var view:Dictionary={}
   for v in p.guests.views:
    if v.cell==dest:view=v;break
   check(not view.is_empty() and p.guests.goal(guest,dest,"view"),"guest connected high walk")
   if not view.is_empty():
    guest.view_key=view.key
    for j in 1000:
     p.guests.step(.1)
     if guest.path.is_empty():break
    check(guest.path.is_empty() and guest.node.position.y>1.4,"guest actually climbs")
    p.animals[i].position=p.construction.cell_world(Vector2i(16,3))+Vector3.UP*3.0
    p.animate(i,"flap")
    p.guests.quality_cache.clear()
    var sample:Dictionary=p.guests.view_sample(view)
    check(sample.index==i and sample.active and sample.quality>0,"elevated guest observes flying bird")
    p.aviary.ground(i,Vector2i(16,3))
  p.market.sale_id=uid
  check(p.market.sell(),k+" sale")
 # A real same-species pair uses the original courtship clock, reserves a nest,
 # and produces a child with both parent IDs, not an injected pregnancy.
 p.market.select_species("blue_yellow_macaw")
 p.market.target=target
 var ids:Array=[]
 for gender in ["F","M","M"]:
  p.market.sex=gender
  check(p.market.buy(),"breeding flock "+gender)
  var idx:int=p.animals.size()-1
  ids.append(p.population.records[idx].id)
  p.population.records[idx].cooldown=0.
  p.hunger[idx]=100.
  var welfare:Dictionary=p.welfare.individuals[idx]
  welfare.water=100.;welfare.energy=100.;welfare.health=100.;welfare.stress=0.
  p.animals[idx].position=p.construction.grounded(p.construction.cell_world(Vector2i(8,8)))+Vector3(.2*ids.size(),0,0)
 var nest:=Vector2i(8,6)
 check(p.aviary.place(nest,"nest_box"),"breeding nest")
 var parent_idx:int=p.population.index_of(ids[0])
 for t in 50:
  p.population.step(.5)
  if not p.population.records[parent_idx].pregnancy.is_empty():break
 var pregnancy:Dictionary=p.population.records[parent_idx].pregnancy
 check(not pregnancy.is_empty() and pregnancy.get("nest")==nest,"live courtship reserves nest")
 if not pregnancy.is_empty():
  var baby:int=pregnancy.child.id
  p.population.step(S.DATA.blue_yellow_macaw.gestation+.1)
  check(p.population.eggs.any(func(e):return e.child.id==baby and e.get("nest")==nest),"live nest egg")
  p.population.step(S.DATA.blue_yellow_macaw.incubation+.1)
  var chick:int=p.population.index_of(baby)
  check(chick>=0 and p.population.records[chick].parents.size()==2,"live baby genealogy")
  if chick>=0:
   p.animals[chick].position=p.animals[parent_idx].position+Vector3(.25,0,0)
   p.population.sample_care()
   check(p.population.care.get(baby,false),"live parental care")
 # Genuine market quick-build provides enclosure without manual setup.
 await fresh("user://phase38-quick.cfg")
 p.sandbox=true;p.market.select_species("blue_yellow_macaw")
 check(p.market.quick_build(),"market aviary quick build")
 var home:int=p.market.destination()
 check(home>=0 and p.aviary.sealed(home).closed,"quick build safe roof and gate")
 check(p.market.buy(),"quick build playable purchase")
 print("PHASE38 failures=",failures);quit(0 if failures==0 else 1)
