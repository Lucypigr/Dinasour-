extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
var failures:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var file:="user://phase35-wetland.cfg"
 DirAccess.remove_absolute(file)
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path=file
 root.add_child(p)
 p.set_process(false)
 p.set_speed(1)
 p.cash=1000000
 p.sandbox=true
 p.guide.dismiss()
 var data:RefCounted=p.construction
 var road:Dictionary=data.path_preview(Vector2i(6,1),Vector2i(13,1))
 if not road.items.is_empty():check(data.commit(road,p.cash),"public road")
 var corners:=[Vector2i(6,2),Vector2i(14,2),Vector2i(14,10),Vector2i(6,10)]
 for j in 4:check(data.commit(data.fence_preview(corners[j],corners[(j+1)%4]),p.cash),"fence "+str(j))
 check(data.commit(data.gate_preview(data.edge_center(Vector3i(6,2,0))),p.cash),"gate")
 p.habitats.rebuild()
 p.reconcile_habitats()
 p.guests.reconcile()
 var id:int=p.habitats.region_at(Vector2i(6,2))
 check(p.habitats.usable(id),"wetland enclosure")
 var center:=Vector2i(9,5)
 check(p.wetland.edit(center,"shallow",true),"shallow brush")
 check(p.wetland.wet_cells.size()==9,"nine flooded cells")
 check(p.wetland.edit(center,"deep",false),"deep brush")
 check(p.wetland.edit(center,"deep",false),"second deep brush")
 check(p.wetland.depth(center)>1.0,"deep water")
 check(p.wetland.dry_connected(id,p.wetland.wet_cells),"safe banks and dry connectivity")
 var impossible:Dictionary=p.wetland.wet_cells.duplicate()
 for c in p.habitats.regions[id].cells:impossible[c]=true
 check(not p.wetland.dry_connected(id,impossible),"reject completely isolated dry land")
 check(p.habitats.route(Vector2i(6,2),center).is_empty(),"land route excludes water")
 check(not p.staff.walkable(center),"employee cannot walk into pool")
 check(p.wetland.water_view.mesh!=null,"visible water mesh")
 check(p.wetland.place(Vector2i(8,5),"water_reeds"),"water plants")
 check(p.wetland.place(Vector2i(10,5),"underwater_rock"),"submerged rock")
 check(p.wetland.place(Vector2i(8,3),"fish_feeder"),"fish feeder")
 check(p.wetland.place(Vector2i(9,3),"filter"),"water filter")
 check(p.wetland.place(Vector2i(10,3),"penguin_deck"),"penguin platform")
 check(p.wetland.place(Vector2i(7,5),"beaver_lodge"),"beaver lodge")
 check(p.wetland.place(Vector2i(11,5),"croc_bask"),"crocodile platform")
 check(p.wetland.place(Vector2i(9,7),"turtle_bask"),"turtle basking platform")
 check(p.wetland.place(Vector2i(9,1),"glass_view"),"glass viewing")
 check(p.wetland.place(Vector2i(10,1),"wet_boardwalk"),"boardwalk")
 check(p.wetland.place(Vector2i(8,4),"float_log"),"floating log")
 check(p.wetland.place(Vector2i(10,6),"water_toy"),"water enrichment")
 check(p.wetland.prop_root.has_node("EnrichmentRing"),"floating ring replaces the crate")
 for kind in preload("res://ParkWetlandProps.gd").KINDS:
  var installed:=p.wetland.prop_root.get_node_or_null(kind) as MeshInstance3D
  check(installed!=null and installed.mesh!=null and installed.mesh.get_surface_count()==1 and installed.get_aabb().has_volume(),"wetland prop installed with geometry "+kind)
 check(p.wetland.prop_root.get_node("filter").mesh!=p.wetland.prop_root.get_node("fish_feeder").mesh,"filter and feeder have distinct meshes")
 for c in p.wetland.wet_cells:p.wetland.quality[c]=30.0
 check(p.wetland.filter_target(Vector2i(9,3)),"maintenance job eligible")
 check(p.staff.hire("mechanic"),"hire wetland mechanic")
 var mechanic:Dictionary=p.staff.workers[-1]
 var jobs:Array=p.staff.job_candidates(mechanic)
 check(jobs.any(func(job):return job.kind=="filter" and job.target==Vector2i(9,3)),"actual employee maintenance candidate")
 var before_cash:int=p.cash
 mechanic.job={"kind":"filter","target":Vector2i(9,3)}
 mechanic.node.position=p.construction.grounded(p.construction.cell_world(Vector2i(9,3)))
 p.staff.complete_job(mechanic)
 check(p.cash==before_cash-p.staff.REPAIR_COST,"employee maintenance charges cost")
 check(p.wetland.pool_quality(id)>30.0,"maintenance improves water")
 check(p.research.build("lab"),"research lab")
 check(p.crisis.build_clinic(),"vet clinic")
 check(p.staff.build("prep"),"food prep")
 for k in S.PHASE243+["capybara","hippo","tapir"]:
  if k in S.PHASE243:
   p.sandbox=false
   p.research.reputation=60
   check(not p.research.unlocked(k),"locked before research "+k)
   check(p.research.start("modern",k),"paid research "+k)
   p.research.step(30)
   check(p.research.unlocked(k),"research unlocked "+k)
   p.sandbox=true
  p.market.select_species(k)
  p.market.target=Vector2i(6,2)
  var bought:bool=p.market.buy()
  check(bought,"market "+k)
  if not bought:
   print("market reason ",p.market.status)
   continue
  var i:int=p.animals.size()-1
  if k in ["american_alligator","nile_crocodile","green_anaconda","polar_bear"]:
   var delivery:Vector2i=data.cell(p.animals[i].position)
   check(p.habitats.neighbors(delivery).size()==4 and not p.wetland.props.has(delivery),"long body clear of perimeter and wetland props "+k)
   check(p.market.delivery_cells([Vector2i(6,2)])==[Vector2i(6,2)],"preserve fallback without a clear interior "+k)
  var uid:int=p.population.records[i].id
  for clip in M.CLIPS+M.WATER_CLIPS:
   check(p.players[i].has_animation(clip),"animation "+k+" "+clip)
  if k in S.PHASE243:
   p.guide.open_encyclopedia(k)
   check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),"encyclopedia model "+k)
   p.guide.close_gallery()
   p.ecology.refresh()
   check(p.ecology.report(i).parts.has("實際水域"),"water habitat welfare "+k)
  var diet:String=p.diet(i)
  var food_c:=Vector2i(8,3)
  if diet in ["fish","aquatic"]:
   p.food_supply(diet).erase(food_c)
   var refill:Dictionary={}
   for candidate in p.staff.job_candidates({"zone":null}):
    if candidate.get("diet")==diet:refill=candidate;break
   check(not refill.is_empty(),"keeper refill "+k)
   if not refill.is_empty():
    var cash:int=p.cash
    p.staff.complete_job({"job":refill})
    check(p.food_supply(diet).get(food_c)==3 and p.cash==cash-p.feed_cost(diet),"paid feed refill "+k)
   p.food_supply(diet)[food_c]=3
  p.hunger[i]=96.0
  p.welfare.individuals[i].water=100.0
  p.welfare.individuals[i].energy=100.0
  check(p.wetland.start(i),"water approach "+k)
  var entered:=false
  var submerged:=false
  var dry_again:=false
  var moved:=false
  var matched_stride:=false
  var basked:=false
  var glass_scored:=false
  var scoop_ticks:=0
  var before:Vector3=p.animals[i].position
  for j in 1000:
   if not p.wetland.states.has(uid):
    dry_again=entered and not p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position))
    break
   var previous:Vector3=p.animals[i].position
   p.wetland.step_animal(i,.1)
   if k=="polar_bear" and p.players[i].current_animation=="walk":
    var step:Vector3=p.animals[i].position-previous
    var velocity:=Vector2(step.x,step.z).length()/.1
    var stride:Vector2=p.animals[i].get_meta("gait_cycle_m")
    var metres:float=stride.x*p.animals[i].scale.x*p.animals[i].get_meta("motion_model").scale.z
    var rate:float=p.animals[i].get_meta("motion_rate")
    if velocity>1. and absf(rate*metres/p.players[i].current_animation_length-velocity)<.01:matched_stride=true
   if p.players[i].current_animation=="water_forage":scoop_ticks+=1
   basked=basked or p.players[i].current_animation=="bask"
   if k=="rockhopper" and p.animals[i].position.y<-.35 and p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)) and not glass_scored:
    p.guests.refresh_views()
    for view in p.guests.views:
     if view.cell==Vector2i(9,1) and view.animals.has(i):
      var result:Dictionary=p.guests.view_sample(view)
      glass_scored=result.quality>0 and result.index==i
   var pos:Vector3=p.animals[i].position
   if p.wetland.wet_cells.has(p.construction.cell(pos)):
    entered=true
    submerged=submerged or pos.y<-.25
   moved=moved or before.distance_to(pos)>.4
  if k=="polar_bear":check(matched_stride,"wetland foot cycle follows actual approach speed")
  check(entered and moved,"actual water movement "+k)
  check(submerged,"water height "+k)
  check(dry_again,"returned ashore "+k)
  if not str(p.wetland.PROFILES[k][5]).is_empty():check(basked,"species-specific shore rest "+k)
  if diet in ["fish","aquatic"]:
   check(p.food_supply(diet).get(food_c)==2,"water feed stock consumed "+k)
   p.food_supply(diet).erase(food_c)
  if k=="rockhopper":
   check(scoop_ticks>=20,"penguin fish catch completes before resurfacing")
   check(glass_scored,"underwater viewing improves actual guest observation")
   var original_env:Environment=p.camera.environment
   var original_fov:float=p.camera.fov
   p.wetland.observe(Vector2i(9,1))
   check(p.camera.environment!=original_env and p.camera.environment.fog_enabled,"local freshwater atmosphere")
   check(p.camera.position.y<0.0 and p.wetland.viewing!=null,"player submerged camera")
   p.wetland.observe(Vector2i(9,1))
   check(p.camera.environment==original_env and is_equal_approx(p.camera.fov,original_fov),"restore dry view")
  p.wetland.release(uid)
  if k in S.PHASE243:
   check(p.wetland.start(i),"second water entry "+k)
   for j in 500:
    p.wetland.step_animal(i,.1)
    if p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)):break
   check(p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)),"illness begins in water "+k)
   check(p.crisis.infect(i),"infection "+k)
   p.wetland.step_animal(i,.1)
   check(not p.wetland.states.has(uid) and p.wetland.is_dry(p.construction.cell(p.animals[i].position)),"illness safe bank "+k)
   check(p.crisis.treat(i),"vet treatment "+k)
   p.crisis.step(19)
   check(not p.crisis.ill(i),"recovered "+k)
   var mate:Dictionary=p.population.founder(99999,k,"M",float(S.DATA[k].adult)+1,.5,k)
   var child:Dictionary=p.population.offspring(p.population.records[i],mate)
   check(child.species==k and child.parents.size()==2,"hereditary offspring "+k)
   p.population.records[i].pregnancy={"remaining":.1,"child":child}
   p.population.finish_pregnancy(i)
   if S.DATA[k].mode=="egg":p.population.step(float(S.DATA[k].incubation)+.1)
   check(p.population.index_of(child.id)>=0,"birth or hatch "+k)
   check(p.wetland.start(i),"water entry before save "+k)
   for j in 500:
    p.wetland.step_animal(i,.1)
    if p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)):break
   check(p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)),"save while swimming "+k)
   p.persist()
   p.queue_free()
   await process_frame
   p=load("res://Park.tscn").instantiate()
   p.save_path=file
   root.add_child(p)
   p.set_process(false)
   p.set_speed(1)
   p.sandbox=true
   i=p.population.index_of(uid)
   check(i>=0 and p.population.records[i].species==k and p.population.index_of(child.id)>=0,"animal and family reload "+k)
   check(i>=0 and p.wetland.is_dry(p.construction.cell(p.animals[i].position)),"safe reload bank "+k)
   var child_i:int=p.population.index_of(child.id)
   if child_i>=0:
    p.population.records.remove_at(child_i)
    p.remove_individual(child_i)
  # Keep independent cases from interfering with other species' habitat compatibility.
  p.market.sale_id=uid
  check(p.market.sell(),"market sale "+k)
 check(p.wetland.remove(Vector2i(8,5)),"remove aquatic prop")
 check(p.wetland.remove(Vector2i(10,5)),"remove rock")
 p.persist()
 var saved:Dictionary=p.wetland.snapshot()
 p.queue_free()
 await process_frame
 p=load("res://Park.tscn").instantiate()
 p.save_path=file
 root.add_child(p)
 p.set_process(false)
 check(p.wetland.snapshot()==saved,"exact wetland save reload")
 check(p.wetland.remove(Vector2i(8,4)),"remove log")
 check(p.wetland.remove(Vector2i(10,6)),"remove toy")
 check(p.wetland.edit(center,"drain",true),"drain safely")
 check(p.wetland.wet_cells.is_empty(),"water removed")
 for i in p.animals.size():check(p.animals[i].position.y>=p.construction.height_at(p.animals[i].position)-.03,"grounded after removal "+str(i))
 p.queue_free()
 await process_frame
 quit(failures)
