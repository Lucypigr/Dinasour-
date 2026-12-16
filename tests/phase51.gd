extends "res://tests/marine_suite.gd"
const R=preload("res://ParkRainforest.gd")
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 check(S.DATA.size()==115 and S.REPTILES_11.size()==10 and S.ECOLOGY.size()==115,"105 legacy plus ten species, ecology complete")
 for key in S.REPTILES_11:
  await fresh("user://phase51-"+key+".cfg")
  p.sandbox=true
  p.market.select_species(key)
  var plan:Dictionary=p.market.blueprint()
  check(not plan.is_empty(),key+" real paid blueprint")
  if plan.is_empty():continue
  var cash:int=p.cash
  check(p.market.quick_build(),key+" build "+p.market.status)
  check(p.cash==cash-plan.cost,key+" construction and feed charged")
  var c:Vector2i=p.market.target
  var id:int=p.habitats.region_at(c)
  check(p.rainforest.rooms.size()==1 and p.rainforest.room_for(id)!=null,key+" actual enclosed exhibit")
  if p.rainforest.rooms.is_empty():continue
  check(p.market.rejection(key,-1)!="" and p.market.rejection("wolf",id)!="",key+" placement restriction")
  check(p.market.rejection(key,id).is_empty(),key+" valid species placement")
  check(p.market.buy(),key+" actual market purchase "+p.market.status)
  if p.population.records[-1].species!=key:continue
  var i:int=p.animals.size()-1
  var player:AnimationPlayer=p.players[i]
  check(player.has_animation("climb") and player.has_animation("hop") and player.has_animation("slither") and player.has_animation("hide"),key+" usable motion clips")
  check(S.thumbnail(key)!=null and p.research.unlocked(key),key+" catalogue and market")
  var r:Dictionary=p.rainforest.rooms.values()[0]
  var initial:float=p.rainforest.score(i)
  p.rainforest.edit(c,"heat");p.rainforest.edit(c,"mist") if r.mist else p.rainforest.edit(c,"vent")
  for n in 90:p.rainforest.step(1.0)
  check(p.rainforest.score(i)<initial,key+" poor climate affects suitability")
  check(p.rainforest.upkeep()>0 and p.economy.upkeep_rate()>0,key+" operating expense")
  r.heat=true;r.vent=true;r.mist=r.kind!="dry";r.temperature=r.target_t;r.humidity=r.target_h;r.condition=100
  var diet:String=S.DATA[key].diet
  p.hunger[i]=40.0
  p.brains[i].reset()
  var feed:Variant=p.food_source(i)
  check(feed is Vector2i,key+" accepts only paid diet "+diet)
  for n in 250:
   p.step_animal(i,.1)
   if p.hunger[i]>60:break
  check(p.hunger[i]>60,key+" real path to feeding and consumption")
  p.staff.build("prep");p.staff.build("cleaning");p.staff.build("maintenance");p.staff.build("rest");p.crisis.build_clinic()
  for role in ["keeper","cleaner","mechanic","vet"]:p.staff.hire(role)
  var dest:Variant=p.feed_target(id,diet)
  if dest is Vector2i:p.food_supply(diet).erase(dest)
  for pos in p.food_supply(diet).keys():
   if p.habitats.region_at(pos)==id:p.food_supply(diet).erase(pos)
  p.staff.waste[c]=2;r.condition=50.0
  p.crisis.infect(i)
  var job_types:Array=p.staff.collect_jobs().map(func(j):return j.kind)
  check("feed" in job_types and "clean" in job_types and "filter" in job_types and "vet" in job_types,key+" keeper/cleaner/mechanic/vet dispatched")
  if key=="ball_python":
   var cash2:int=p.cash
   for n in 1200:
    p.staff.step(.1);p.crisis.step(.1)
    if r.condition>=100 and not p.staff.waste.has(c) and not p.crisis.ill(i) and not p.food_supply(diet).is_empty():break
   check(r.condition>=100 and not p.staff.waste.has(c) and not p.crisis.ill(i) and not p.food_supply(diet).is_empty() and p.cash<cash2,"real four-role care with paid supplies and treatment")
  p.rainforest.edit(c,"warm");var snap:Dictionary=p.rainforest.snapshot();p.persist()
  await fresh("user://phase51-"+key+".cfg",false)
  check(p.rainforest.snapshot()==snap and p.population.records[-1].species==key,key+" save reload climate and animal")
  p.guide.open_encyclopedia(key,p.animals.size()-1)
  check(p.guide.encyclopedia_label.text.contains("RH"),key+" encyclopedia environment")
 await fresh("user://phase51-hall.cfg")
 p.sandbox=true
 var c:=build_enclosure()
 var id:int=p.habitats.region_at(c)
 var cash:int=p.cash
 check(p.rainforest.edit(c,"hall"),"player build tropical greenhouse")
 check(p.cash<cash and p.rainforest.cell_rooms.size()==144,"greenhouse paid modular footprint")
 var roof:=Vector2i(8,1)
 check(p.rainforest.edit(roof,"canopy") and p.guests.reachable.has(roof),"reachable indoor public path")
 var before:Dictionary=p.rainforest.snapshot()
 p.rainforest.edit(c,"roof");p.rainforest._process(.0)
 check(not p.rainforest.roofs.visible,"roof hide for build / camera")
 p.rainforest.restore(before)
 check(not p.rainforest.register_box(c,"dry"),"no duplicate shell")
 p.market.select_species("capybara");p.market.target=c
 check(p.market.buy(),"old forest species can inhabit greenhouse")
 check(p.rainforest.score(p.animals.size()-1)>0,"existing species climate scoring")
 check(p.capacity.animal_limit()==24 and p.capacity.staff_limit()==12,"unchanged normal capacity")
 await fresh("user://phase51-reproduction.cfg")
 p.sandbox=true;p.market.select_species("dyeing_dart_frog")
 check(p.market.quick_build(),"breeding shelter")
 c=p.market.target
 p.market.sex="F";check(p.market.buy(),"female frog purchase")
 p.market.sex="M";p.market.target=c;check(p.market.buy(),"male frog purchase")
 var f:int=p.animals.size()-2;var m:int=f+1
 for i in [f,m]:
  p.population.records[i].cooldown=0.0 # breeding fixture after purchase acclimation
  p.hunger[i]=100;p.welfare.individuals[i]={"water":100.0,"energy":100.0,"health":100.0,"stress":0.0}
 p.ecology.refresh()
 check(p.population.conceive(f,m),"real paired reproduction: "+p.population.pair_reason(f,m)+" | "+str(p.welfare_scores(f))+" | "+str(p.welfare_scores(m))+" | "+str(p.population.records[f].sex)+"/"+str(p.population.records[m].sex))
 if not p.population.records[f].pregnancy.is_empty():
  p.population.finish_pregnancy(f)
  check(p.population.eggs.size()==1 and p.population.eggs[0].child.species=="dyeing_dart_frog","egg in exhibit")
  p.population.eggs[0].remaining=.1;p.population.step(.2)
  check(p.population.records[-1].species=="dyeing_dart_frog" and p.relocated[-1],"real hatch within habitat")
 p.guests.refresh_views()
 var candidates:Array=p.guests.views.filter(func(v):return v.animals.has(f))
 check(not candidates.is_empty() and candidates.any(func(v):return not v.opaque),"transparent reachable viewing cells")
 if not candidates.is_empty():
  var v:Dictionary=candidates.front()
  # Position the adult on the inside of the actual viewing boundary; then a real guest must walk there.
  for d in p.habitats.DIRECTIONS:
   if p.habitats.region_at(v.cell+d)==p.crisis.home_id(f):
    p.animals[f].position=p.construction.cell_world(v.cell+d);break
  p.guests.quality_cache.clear()
  var g:Dictionary=p.guests.spawn(false)
  g.view_key=v.key
  check(p.guests.goal(g,v.cell,"view"),"guest uses actual road route")
  check(g.observed.is_empty(),"no observation before arrival")
  for n in 1000:
   p.guests.step(.1)
   if g.experience.species.has("dyeing_dart_frog"):break
  check(g.experience.species.has("dyeing_dart_frog"),"observed only upon walking to exhibit")
 print("PHASE51 FAILURES ",fails)
 p.queue_free();await process_frame;quit(1 if fails else 0)
