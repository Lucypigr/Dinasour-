extends SceneTree
const PARK=preload("res://Park.gd")
const C=preload("res://ParkCareer.gd")
var p:Node
func _initialize():call_deferred("run")
func run():
 var key:String=OS.get_environment("P29_STORY")
 root.size=Vector2i(932,430)
 PARK.session_slot={"mode":key,"name":C.STORIES[key].name,"path":"user://pond-slot-test.cfg"}
 p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false)
 await process_frame
 if not p.challenge.career.ready:quit(1);return
 if key=="story_founder":
  p.market.select_species("deer");print("BUILD ",p.market.quick_build(5));p.market.sex="F";print("BUY ",p.market.buy());p.market.sex="M";print("BUY ",p.market.buy());p.market.close()
  p.staff.build("rest");p.staff.build("cleaning");p.staff.hire("cleaner")
  p.staff.hire("keeper")
 if key=="story_rescue":
  print("TREAT ",p.crisis.treat(0)," REPAIR ",p.crisis.repair(p.challenge.career.initial_gate))
  p.staff.hire("vet");p.staff.hire("mechanic")
 if key=="story_prehistoric":
  print("RESEARCH ",p.research.start("expedition","triceratops"))
  p.market.select_species("deer");print("BUILD2 ",p.market.quick_build(5,true));p.market.sex="F";print("BUY ",p.market.buy());p.market.sex="M";print("BUY ",p.market.buy());p.market.close()
 # Add paid services only where absent.
 for kind in ["restaurant","drink","toilet","education","pavilion"]:
  if p.guests.facilities.values().has(kind):continue
  var done:=false
  for road:Vector2i in p.guests.reachable:
   for d:Vector2i in p.guests.DIRS:
    if p.guests.build(road+d,kind):done=true;break
   if done:break
 # Ticket price change through economy (not invented revenue).
 for j in 5:p.economy.change("ticket",1)
 if key=="story_ocean":
  p.staff.hire("cleaner")
  for r in p.population.records:p.population.set_breeding(r.id,false)
  for j in 2:p.economy.change("drink",1)
  p.economy.change("food",1)
  # Keep public roads clean, especially near the new tunnel exit.
  for i in p.staff.workers.size():
   if p.staff.workers[i].role=="cleaner":
    p.staff_selected=i;p.assign_staff("public")
    break
 if key=="story_rescue":
  for j in 2:p.economy.change("ticket",1)
 for c in p.guests.education:
  if key=="story_savanna":p.guests.education[c]="zebra"
  elif key=="story_rainforest":p.guests.education[c]="blue_yellow_macaw"
 # Use actual simulation, no writes to welfare, income or task counters.
 var hatched:=false
 var released:=false
 for i in range(18000 if key=="story_savanna" else 9600):
  if key=="story_prehistoric" and p.research.job.is_empty():
   if p.research.genome("triceratops")<100:
    p.research.start("analysis" if p.research.fossils.get("triceratops",0)>0 else "expedition","triceratops")
   elif not hatched:
    var cell:Vector2i=p.habitats.regions[0].entries[0]
    for sex in ["F","M"]:
     print("HATCH ",p.research.hatch("triceratops",sex,cell))
    hatched=true
  if key=="story_savanna" and not released:
   for index in p.population.records.size():
    if p.population.records[index].species in C.SAVANNA and p.research.release_reason(index).is_empty():
     released=p.research.release(index);break
  if i%60==0:
   if p.stock<3:p.feed()
   if key in ["story_savanna","story_ocean"]:
    for index in p.animals.size():
     if not p.relocated[index]:continue
     var id:int=p.crisis.home_id(index)
     var kind:String=p.feed_kind(index)
     var target:Variant=p.feed_target(id,kind)
     if target!=null and int(p.food_supply(kind).get(target,0))<3:
      p.habitat_mode=true;p.habitat_starter=false;p.habitat_target=target;p.feed_habitat(kind);p.habitat_mode=false
   for c in p.construction.gates:
    if p.crisis.condition(c)<60:p.crisis.repair(c)
   for index in p.animals.size():
    if p.crisis.ill(index):p.crisis.treat(index)
  p.simulate(.1)
  if i%1200==1199 or p.challenge.medal==3:
   var v:Dictionary=p.challenge.career.metrics()
   print("DAY ",p.economy.day," medal=",p.challenge.medal," cash=",p.cash," profit=",p.economy.history.map(func(r):return r.operating_profit)," healthy=",p.challenge.career.safe()," sick=",p.crisis.sick.size()," metrics=",v)
   if key=="story_ocean":
    print("DETAIL ",p.population.records.map(func(r):return r.species)," ",range(p.animals.size()).map(func(n):return p.welfare_scores(n))," LAST ",p.economy.history[0] if not p.economy.history.is_empty() else {})
   if p.challenge.medal==3:break
 p.persist()
 print("FINAL ",key," medal=",p.challenge.medal," safe=",p.challenge.career.safe())
 var success:bool=p.challenge.medal==3 and p.challenge.career.safe()
 p.queue_free();await process_frame;quit(0 if success else 1)
