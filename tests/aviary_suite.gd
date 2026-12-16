extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
var p:Node
var failures:=0
var species_subset:Array=[]
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func fresh(path:String,erase:=true):
 if is_instance_valid(p):p.queue_free();await process_frame
 if erase:DirAccess.remove_absolute(path)
 p=load("res://Park.tscn").instantiate()
 p.save_path=path;root.add_child(p);p.set_process(false);p.set_speed(0)
 if erase:p.cash=1000000
 p.guide.dismiss()
func build_enclosure():
 var data:RefCounted=p.construction
 var road:Dictionary=data.path_preview(Vector2i(6,1),Vector2i(17,1))
 if not road.items.is_empty():check(data.commit(road,p.cash),"connected public road")
 var corners:=[Vector2i(6,2),Vector2i(18,2),Vector2i(18,14),Vector2i(6,14)]
 for j in 4:check(data.commit(data.fence_preview(corners[j],corners[(j+1)%4]),p.cash),"fence "+str(j))
 check(data.commit(data.gate_preview(data.edge_center(Vector3i(6,2,0))),p.cash),"gate")
 p.habitats.rebuild();p.reconcile_habitats();p.guests.reconcile()
func unlock(k:String):
 p.research.lab_built=true;p.research.hatchery_built=true;p.research.reputation=60
 if k in S.PTEROSAURS:
  for n in 3:
   check(p.research.start("expedition",k),k+" fossil expedition");p.research.step(18)
   check(p.research.start("analysis",k),k+" DNA analysis");p.research.step(12)
 else:
  check(p.research.start("modern",k),k+" paid research");p.research.step(30)
 check(p.research.unlocked(k),k+" unlocked")
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 check(S.DATA.size()==85+S.PHASE245.size()+S.REPTILES_11.size() and S.BIRDS_244.size()==12 and S.PTEROSAURS.size()==3 and S.DINOS.size()==16,"85 distinct species and prehistoric taxonomy")
 check(S.PREHISTORIC.size()==19+S.MARINE_REPTILES.size() and S.THUMB_KEYS.size()==S.DATA.size(),"catalogue complete")
 for k:String in S.PHASE244:
  if not species_subset.is_empty() and not species_subset.has(k):continue
  if not OS.get_environment("BIRD_TEST_FILTER").is_empty() and not OS.get_environment("BIRD_TEST_FILTER").split(",").has(k):continue
  var path:="user://phase36-"+k+".cfg"
  await fresh(path)
  unlock(k)
  var target:=Vector2i(6,2)
  build_enclosure()
  var id:int=p.habitats.region_at(target)
  var flyer:bool=S.FLIGHT[k][0]>0
  if flyer:check(not p.aviary.rejection(k,id).is_empty(),k+" reject open roof")
  check(p.aviary.build_wall(target,"reinforced"),k+" walls charged")
  check(p.aviary.build_roof(target,"dome"),k+" roof charged")
  if flyer:check(not p.aviary.rejection(k,id).is_empty(),k+" reject unsecured gate")
  check(p.aviary.build_door(target,"double"),k+" secured gate")
  check(p.aviary.sealed(id).closed,k+" complete enclosure")
  check(p.aviary.rejection(k,id).is_empty(),k+" space usable")
  p.market.select_species(k);p.market.target=target
  var bought:bool=p.market.buy()
  check(bought,k+" purchased: "+p.market.status)
  if not bought:continue
  var i:int=p.animals.size()-1;var uid:int=p.population.records[i].id
  var body:Node3D=p.animals[i];var rig:Array=body.find_children("*","Skeleton3D",true,false)
  check(rig.size()==1 and rig[0].get_bone_count()>7,k+" full rig")
  check(body.find_children("*","MeshInstance3D",true,false).any(func(m):return m.skin!=null),k+" mesh skin")
  for clip in M.CLIPS+M.FLIGHT_CLIPS if flyer else M.CLIPS+["court","nest"]:
   check(p.players[i].has_animation(clip),k+" authored "+clip)
  if flyer:
   check(rig[0].find_bone("wingL")>=0 and rig[0].find_bone("wingRtip")>=0,k+" articulated wing rig")
   p.players[i].speed_scale=1.;p.players[i].play("flap");p.players[i].seek(.25,true)
   var before:Quaternion=rig[0].get_bone_pose_rotation(rig[0].find_bone("wingL"))
   p.players[i].seek(.8,true)
   check(not before.is_equal_approx(rig[0].get_bone_pose_rotation(rig[0].find_bone("wingL"))),k+" actual wing motion")
  else:check(not p.players[i].has_animation("flap") and not p.aviary.eligible(i),k+" flightless")
  p.guide.open_encyclopedia(k)
  check(p.guide.species==k and is_instance_valid(p.guide.gallery_model),k+" 3D catalogue")
  p.guide.close_gallery()
  var nest:=Vector2i(8,4)
  check(p.aviary.place(nest,S.FLIGHT[k][5]),k+" nest placed")
  check(p.aviary.nest_for(i)==nest,k+" nest selection")
  var feeder:=Vector2i(13,8)
  var diet:String=p.diet(i)
  var kind:String={"fish":"raptor_feed","meat":"raptor_feed","seed":"seed_feeder","fruit":"fruit_rack","insect":"insect_feeder"}[diet]
  check(p.aviary.place(feeder,kind),k+" feeder")
  check(p.feed_target(id,diet)==feeder,k+" keeper target")
  p.staff.prep_built=true
  p.hunger[i]=20.0
  p.food_supply(diet).clear()
  var job:Dictionary={}
  for candidate in p.staff.job_candidates({"zone":null}):
   if candidate.get("diet")==diet:job=candidate;break
  check(not job.is_empty(),k+" staff refill task")
  if not job.is_empty():
   var cash:int=p.cash;p.staff.complete_job({"job":job})
   check(p.cash==cash-p.feed_cost(diet) and p.food_supply(diet).get(feeder,0)==3,k+" feed purchase and stock")
  p.hunger[i]=98.0;p.welfare.individuals[i].water=100.0;p.welfare.individuals[i].energy=100.0
  if flyer:
   var perch:=Vector2i(16,11)
   var perch_kind:String="ptero_platform" if S.FLIGHT[k][0]>3.0 else "large_perch"
   check(p.aviary.place(perch,perch_kind),k+" perch built")
   var corridor:Dictionary=p.aviary.corridor(id,k)
   check(corridor.volume>=S.FLIGHT[k][2] and not corridor.ground.is_empty(),k+" connected volumetric route")
   check(p.aviary.start(i),k+" flight start")
   var rose:=false;var moved:=false;var stayed:=true;var peaked:=false;var rest:=false;var initial:Vector3=body.position
   var highest:=0.0
   for n in 2400:
    if not p.aviary.states.has(uid):break
    p.aviary.step_animal(i,.075)
    p.players[i].advance(.075)
    var pos:Vector3=body.position
    var state:Dictionary=p.aviary.states.get(uid,{})
    if pos.y>1.0:rose=true;highest=maxf(highest,pos.y)
    if rose and Vector2(pos.x-initial.x,pos.z-initial.z).length()>2.0:moved=true
    if state.get("phase")=="perch":rest=true
    if pos.y>p.aviary.sealed(id).height or p.habitats.region_at(p.construction.cell(pos))!=id:stayed=false
    if p.players[i].current_animation in ["flap","glide"]:peaked=true
   check(rose and moved and stayed and peaked,k+" actual bounded XYZ flight max "+str(highest))
   check(p.aviary.landings>0,k+" landed")
   check(not p.aviary.states.has(uid) and absf(body.position.y-p.construction.height_at(body.position))<.1,k+" returns safely")
   # Save from the air and ensure roof removal grounds any flight.
   p.hunger[i]=98.;check(p.aviary.start(i),k+" second flight")
   for n in 900:
    if body.position.y>1.0:break
    p.aviary.step_animal(i,.1)
   check(body.position.y>1.0,k+" airborne save")
   p.persist()
   await fresh(path,false)
   i=p.population.index_of(uid);body=p.animals[i];id=p.habitats.region_at(p.construction.cell(body.position))
   check(p.aviary.sealed(id).closed and absf(body.position.y-p.construction.height_at(body.position))<.1,k+" reload lands safely")
   p.hunger[i]=98.;p.welfare.individuals[i].water=100.;check(p.aviary.start(i),k+" restart after reload")
   check(p.aviary.remove_roof(Vector2i(7,3)) and not p.aviary.states.has(uid) and not p.aviary.sealed(id).closed,k+" roof removal cancels flight")
   check(p.aviary.build_roof(target,"dome"),k+" repaired roof")
  else:
   check(not p.aviary.start(i),k+" no flight")
   p.hunger[i]=15
   for n in 900:
    p.step_animal(i,.1)
    if p.hunger[i]>25:break
   check(p.hunger[i]>25,k+" ground feeding")
  # Same disease/paid veterinary path, including emergency grounding from flight.
  if flyer:
   p.hunger[i]=98.;p.welfare.individuals[i].water=100.;p.welfare.individuals[i].energy=100.
   check(p.aviary.start(i),k+" disease flight start")
   for n in 1000:
    if body.position.y>1.0:break
    p.aviary.step_animal(i,.1)
  if flyer:check(body.position.y>1.0,k+" airborne infection setup")
  check(p.crisis.infect(i) and p.crisis.ill(i) and not p.aviary.states.has(uid) and absf(body.position.y-p.construction.height_at(body.position))<.1,k+" infection and ground recovery")
  p.crisis.clinic=true
  check(p.crisis.treat(i),k+" veterinarian paid treatment")
  p.crisis.step(18.1)
  check(not p.crisis.ill(i),k+" veterinarian healed")
  if flyer and p.aviary.PROPS[kind][2]>.65:
   p.hunger[i]=20.;p.welfare.individuals[i].water=100.;p.welfare.individuals[i].energy=100.
   var before_stock:int=p.food_supply(diet).get(feeder,0)
   if p.aviary.PROPS[kind][5]>=S.FLIGHT[k][0]:
    check(p.aviary.start(i),k+" high feeding flight")
    check(p.aviary.reservations.get(feeder)==uid,k+" food perch reserved")
    for n in 3000:
     if not p.aviary.states.has(uid):break
     p.aviary.step_animal(i,.1)
    check(p.food_supply(diet).get(feeder,0)==before_stock-1 and p.hunger[i]>=50,k+" actual high feeding stock")
    check(not p.aviary.reservations.has(feeder),k+" perch released")
  # Same lifecycle and reserved nest; forcing only the timer is not a replacement for the live path above.
  var r:Dictionary=p.population.records[i];var mate:Dictionary=p.population.founder(9900,"Mate","M",S.DATA[k].adult+1,.5,k)
  r.pregnancy={"remaining":.01,"child":p.population.offspring(r,mate),"nest":nest}
  p.population.finish_pregnancy(i)
  check(p.population.eggs.size()==1 and p.population.eggs[0].get("nest")==nest,k+" reserved egg")
  if p.population.eggs.size()==1:
   var child_id:int=p.population.eggs[0].child.id
   p.population.step(S.DATA[k].incubation+.1)
   check(p.population.index_of(child_id)>=0,k+" hatched")
  if k in S.PTEROSAURS:
   # Allow enough certified flight volume for a second egg rather than assuming
   # the habitat can hold a third adult after natural breeding. Age only the
   # already tested offspring for this market sale scenario.
   if p.animals.size()>i+1:
    var child:Dictionary=p.population.records[-1]
    child.age=float(S.DATA[k].adult)+.1
    p.market.sale_id=child.id
    check(p.market.sell(),k+" clear habitat capacity for hatchery")
   check(p.research.hatch(k,"F",Vector2i(11,11)),k+" actual research hatchery")
   if not p.population.eggs.is_empty():
    var hatch_id:int=p.population.eggs[-1].child.id
    p.population.step(S.DATA[k].incubation+.1)
    check(p.population.index_of(hatch_id)>=0,k+" hatchery offspring")
  p.ecology.refresh()
  check(p.ecology.report(i).parts.has("鳥園"),k+" aviary welfare")
  check(p.population.pending_count()<=24 and p.staff.MAX_WORKERS==12,k+" original limits")
  p.persist()
  await fresh(path,false)
  check(p.population.index_of(uid)>=0 and p.aviary.props.has(nest),k+" persistent animal and facilities")
  if k=="blue_yellow_macaw":
   for extent in [Vector2i(390,844),Vector2i(844,390)]:
    root.size=extent;await process_frame;await process_frame
    p.habitat_art.open();p.habitat_art.category=10;p.habitat_art.target=target;p.habitat_art.update()
    check(p.habitat_art.active and p.buttons.get_child_count()>3,"responsive aviary "+str(extent))
    p.habitat_art.close()
 print("AVIARY SUITE failures=",failures)
 quit(0 if failures==0 else 1)
