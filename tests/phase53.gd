extends SceneTree
const PARK=preload("res://Park.gd")
const C=preload("res://ParkCareer.gd")
const SLOTS=preload("res://ParkSaveSlots.gd")
var failures:=0
var p:Node
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 root.size=Vector2i(932,430)
 check(C.STORIES.size()==6 and preload("res://ParkChallenge.gd").SCENARIOS.size()==3,"six story parks, original challenges retained")
 for key in C.STORIES:
  var file:=SLOTS.path("test_"+key)
  PARK.session_slot={"mode":key,"name":C.STORIES[key].name,"path":file}
  p=load("res://Park.tscn").instantiate();root.add_child(p)
  p.set_process(false)
  await process_frame
  check(p.challenge.is_story() and p.challenge.career.ready,key+" valid paid seeding "+p.challenge.career.seed_error)
  check(p.challenge.medal==0 and C.best(key).is_empty(),key+" no pre-awarded medals")
  check(p.cash>0 and p.cash<C.STORIES[key].cash and p.economy.grants==0,key+" opening capital after actual costs; no grants")
  check(p.capacity.animal_limit()==24 and p.guide.tutorial.step==-1,key+" normal capacity/no forced tutorial")
  var v:Dictionary=p.challenge.career.metrics()
  print("DATA ",key," cash=",p.cash," animals=",p.animals.size()," metrics=",v," roles=",p.staff.workers.map(func(w):return w.role))
  check(p.guests.reachable.size()>0 and p.animals.size()>=2,key+" navigation and animals")
  if key=="story_ocean":
   check(v.salt==1 and v.fresh==1 and v.underwater==0,"two working water types and no fabricated crossing")
   var target:Vector2i=p.aquarium.tanks.keys()[0]
   var dry:Vector2i=p.staff.aquatic_waste_target(target)
   check(target!=dry and p.staff.serviceable(dry),"water waste has physically reachable dry collection")
   p.staff.waste[target]=3;p.staff.reconcile_aquatic_waste()
   check(not p.staff.waste.has(target) and p.staff.waste.get(dry,0)==3,"preserve exactly three existing waste units at service point")
   var sea_id:int=p.habitats.region_at(target)
   var circulation:Variant=null;var temp:Variant=null
   for c in p.aquarium.props:
    if p.habitats.region_at(c)==sea_id:
     if p.aquarium.props[c]=="circulation":circulation=c
     if p.aquarium.props[c]=="temperature":temp=c
   if circulation!=null and temp!=null:
    p.aquarium.tanks[target].temp=p.aquarium.tanks[target].setpoint-3
    check(p.aquarium.service_target(temp) and not p.aquarium.service_target(circulation),"temperature drift cannot dispatch redundant water-quality repair")
    p.aquarium.tanks[target].temp=p.aquarium.tanks[target].setpoint
   else:check(false,"sea equipment available")
  if key=="story_rescue":check(p.crisis.sick.size()==1 and p.economy.upkeep_debt==60 and v.repaired==0,"inherited illness, debt and gate wear")
  if key=="story_savanna":check(v.savanna==2 and v.mixed==1 and v.savanna_birth==0,"real compatible herd, no fabricated births")
  if key=="story_rainforest":check(v.halls==1 and v.boxes==1 and v.aviary==1,"real three facility types")
  if key=="story_prehistoric":check(v.lab==1 and v.dna==0 and v.hatches==0,"no free genetic discoveries or hatches")
  check(SLOTS.valid(SLOTS.read(file)),key+" saved valid independent slot")
  p.challenge.open();await process_frame
  check(p.challenge.panel.visible and p.challenge.story_course.visible,key+" story goal panel")
  p.challenge.close()
  # Averages cannot hide an individually unsafe animal.
  var old_health:float=p.welfare.individuals[0].health
  p.welfare.individuals[0].health=20.0
  check(not p.challenge.career.safe(),key+" critical individual blocks gold")
  p.welfare.individuals[0].health=old_health
  for i in 120:p.simulate(.1)
  print("SIM ",key," medal=",p.challenge.medal," welfare=",p.challenge.career.metrics().worst)
  if key in ["story_savanna","story_rainforest","story_ocean"]:
   check(p.challenge.medal==1 and int(C.best(key).get("medal",0))==1 and p.economy.grants==0,key+" bronze from existing real facilities, collection and no bonus")
  else:check(p.challenge.medal==0,key+" cannot pass without required real events")
  var previous:int=p.challenge.medal
  p.persist();p.queue_free();await process_frame;await process_frame
  PARK.session_slot={"mode":key,"name":C.STORIES[key].name,"path":file}
  p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false);await process_frame
  check(p.challenge.career.ready and p.challenge.id==key and p.challenge.seconds>=10 and p.challenge.medal==previous,key+" reload progress")
  p.queue_free();await process_frame;await process_frame
  if key=="story_savanna":
   PARK.session_slot={"mode":key,"name":"重玩","path":SLOTS.path("replay_"+key)}
   p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false);await process_frame
   check(p.challenge.medal==0 and C.best(key).get("medal",0)==1 and SLOTS.valid(SLOTS.read(file)),"replay independent, original medal remains in collection")
   p.queue_free();await process_frame;await process_frame
 print("RESULT failures=",failures)
 quit(1 if failures else 0)
