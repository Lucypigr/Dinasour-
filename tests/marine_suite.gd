extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
var p:Node
var fails:=0
var subset:Array=[]
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func fresh(path:String,erase:=true):
 if is_instance_valid(p):p.queue_free();await process_frame
 if erase:DirAccess.remove_absolute(path)
 p=load("res://Park.tscn").instantiate()
 p.save_path=path;root.add_child(p);p.set_process(false);p.set_speed(0)
 if erase:p.cash=1000000
 p.guide.dismiss()
func build_enclosure()->Vector2i:
 var d:RefCounted=p.construction
 for seg in [[Vector2i(6,1),Vector2i(21,1)],[Vector2i(20,1),Vector2i(20,14)],[Vector2i(6,14),Vector2i(20,14)]]:
  check(d.commit(d.path_preview(seg[0],seg[1]),p.cash),"public road "+str(seg))
 var corners:=[Vector2i(6,2),Vector2i(18,2),Vector2i(18,14),Vector2i(6,14)]
 for j in 4:check(d.commit(d.fence_preview(corners[j],corners[(j+1)%4]),p.cash),"boundary "+str(j))
 check(d.commit(d.gate_preview(d.edge_center(Vector3i(6,2,0))),p.cash),"service entrance")
 p.habitats.rebuild();p.reconcile_habitats();p.guests.reconcile()
 return Vector2i(6,2)
func setup_tank(key:String,target:Vector2i):
 var id:int=p.habitats.region_at(target)
 var m:Dictionary=S.MARINE[key]
 for c:Vector2i in p.habitats.regions[id].cells:
  if c.y==2:continue
  p.aquarium.configure(c,m.depth,m.temperature,m.salinity)
 p.aquarium.props[target]="feeder"
 p.aquarium.props[target+Vector2i.RIGHT]="circulation"
 p.aquarium.props[target+Vector2i.RIGHT*2]="temperature"
 if m.shore:p.aquarium.props[target+Vector2i(2,1)]="shore"
 p.aquarium.cache.clear();p.aquarium.draw();p.staff.route_cache.clear()
func unlock(k:String):
 p.research.lab_built=true;p.research.hatchery_built=true;p.research.reputation=60
 if k in S.MARINE_REPTILES:
  for n in 3:
   check(p.research.start("expedition",k),k+" fossil expedition");p.research.step(18)
   check(p.research.start("analysis",k),k+" DNA analysis");p.research.step(12)
 else:
  check(p.research.start("modern",k),k+" research");p.research.step(30)
 check(p.research.unlocked(k),k+" unlocked")
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 check(S.DATA.size()-S.REPTILES_11.size()==105 and S.MARINE_MODERN.size()==17 and S.MARINE_REPTILES.size()==3 and S.DINOS.size()==16 and S.PTEROSAURS.size()==3,"105 species taxonomy")
 for k:String in subset:
  var path:="user://marine-"+k+".cfg"
  await fresh(path)
  var c:=build_enclosure();var id:int=p.habitats.region_at(c)
  unlock(k)
  check(not p.market.rejection(k,id).is_empty(),k+" rejects dry enclosure")
  setup_tank(k,c)
  check(p.market.rejection(k,id).is_empty(),k+" authorized adequate tank "+p.market.rejection(k,id))
  check(not p.market.rejection("wolf",id).is_empty(),k+" rejects land animal")
  var cells:Dictionary=p.aquarium.space(id,k).cells
  check(cells.size()>0,k+" connected volume")
  p.market.select_species(k);p.market.target=c
  var bought:bool=p.market.buy()
  check(bought,k+" purchased "+p.market.status)
  if not bought:continue
  var i:int=p.animals.size()-1;var uid:int=p.population.records[i].id
  check(p.animals[i].find_children("*","Skeleton3D",true,false).size()==1,k+" independent skeleton")
  check(p.animals[i].find_children("*","MeshInstance3D",true,false).any(func(n):return n.skin!=null),k+" skinned mesh")
  for a in M.CLIPS+M.MARINE_CLIPS:check(p.players[i].has_animation(a),k+" animation "+a)
  check(S.thumbnail(k)!=null,k+" real thumbnail")
  p.guide.open_encyclopedia(k)
  check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),k+" encyclopedia")
  p.guide.close_gallery()
  var initial:Vector3=p.animals[i].position
  var moved:=false;var vertical:=false;var safe:=true
  for n in 120:
   p.step_animal(i,.1)
   var pos:Vector3=p.animals[i].position
   moved=moved or Vector2(pos.x-initial.x,pos.z-initial.z).length()>.15
   vertical=vertical or absf(pos.y-initial.y)>.12
   safe=safe and p.aquarium.tanks.has(p.construction.cell(pos)) and pos.y>0.0 and pos.y<=p.aquarium.ceiling(p.construction.cell(pos))
  check(moved,k+" actual horizontal movement")
  check(vertical,k+" actual depth changes")
  check(safe,k+" remains inside tank")
  if S.MARINE[k].air:check(p.aquarium.breaths>0,k+" actual surface breath")
  var diet:String=p.diet(i)
  p.hunger[i]=35
  p.food_supply(diet)[c]=3
  for n in 900:
   p.step_animal(i,.1)
   if p.food_supply(diet).get(c,0)<3:break
  check(p.food_supply(diet).get(c,0)<3 and p.hunger[i]>35,k+" real feeding and nutrition")
  p.food_supply(diet)[c]=0
  check(p.staff.build("prep"),k+" preparation room")
  var job:Dictionary={}
  for j in p.staff.job_candidates({"zone":null}):
   if j.get("diet")==diet:job=j;break
  check(not job.is_empty(),k+" keeper refill job")
  if not job.is_empty():
   var cash:int=p.cash
   p.staff.complete_job({"id":999,"job":job,"state":"work","energy":100.0,"role":"keeper"})
   check(p.food_supply(diet).get(c,0)==3 and p.cash==cash-p.feed_cost(diet),k+" real paid keeper refill")
  check(not p.aquarium.edit(p.construction.cell(p.animals[i].position),"remove"),k+" prevent destructive edits")
  check(p.crisis.infect(i),k+" disease integration")
  var before:Vector3=p.animals[i].position;p.step_animal(i,.1)
  check(p.animals[i].position.y>0,k+" ill animal remains aquatic")
  p.persist()
  await fresh(path,false)
  i=p.population.index_of(uid)
  check(i>=0,k+" save reload individual")
  if i>=0:check(p.aquarium.tanks.has(p.construction.cell(p.animals[i].position)) and p.animals[i].position.y>0,k+" safe underwater reload")
  check(p.population.MAX_ANIMALS==24 and p.staff.MAX_WORKERS==12,k+" original capacities")
 if is_instance_valid(p):p.queue_free();await process_frame
 print("Marine suite: %d failures"%fails);quit(1 if fails else 0)
