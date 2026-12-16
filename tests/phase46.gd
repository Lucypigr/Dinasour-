extends SceneTree
var p:Node
var fails:=0
const S=preload("res://ParkSpecies.gd")
func _initialize():call_deferred("run")
func check(v:bool,label:String):
 print("PASS " if v else "FAIL ",label)
 if not v:fails+=1
func fresh(path:String,erase:=true):
 if is_instance_valid(p):p.queue_free();await process_frame
 if erase:DirAccess.remove_absolute(path)
 p=load("res://Park.tscn").instantiate();p.save_path=path
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0);p.cash=1000000 if erase else p.cash
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 await fresh("user://phase26-expand.cfg")
 var d:RefCounted=p.construction
 check(S.DATA.size()-S.REPTILES_11.size()==105,"105 species preserved")
 check(is_equal_approx(p.ground.scale.x,260.0) and is_equal_approx(p.ground.scale.z,260.0),"legacy ground retains actual size")
 check(d.upper()-d.MIN==52 and p.capacity.animal_limit()==24 and p.capacity.staff_limit()==12 and p.capacity.guest_limit()==24,"legacy dimensions and limits")
 var pos:=Vector2i(25,25);var old_world:Vector3=d.cell_world(pos)
 check(d.commit(d.path_preview(Vector2i(6,1),Vector2i(25,1)),p.cash),"legacy road")
 var before:Dictionary=d.snapshot();var cash:int=p.cash
 check(not p.expand_park(2),"economy cannot skip adjacent land")
 p.cash=0;check(not p.expand_park(1),"cannot buy without funds");p.cash=cash
 check(p.expand_park(1),"purchase medium")
 check(p.cash==cash-650 and d.upper()-d.MIN==80 and d.cell_world(pos)==old_world and d.paths.keys()==before.paths,"charge and preserve stable coordinates")
 check(d.within_cell(Vector2i(53,53)) and not d.within_cell(Vector2i(54,54)) and p.entrance.start.x==d.MIN,"new limits and original west entrance")
 check(p.capacity.animal_limit()==24 and p.capacity.set_experimental(true) and p.capacity.animal_limit()==48 and p.capacity.staff_limit()==24 and p.capacity.guest_limit()==80,"opt-in medium sizes")
 var before_pending:int=p.population.pending_count()
 p.population.records[0].pregnancy={"remaining":100}
 p.population.eggs.append({"child":{}})
 check(p.population.pending_count()==before_pending+2,"pregnancy and embryo reserved in same capacity")
 p.population.records[0].pregnancy={};p.population.eggs.pop_back()
 var reflood:int=p.habitats.flood_rebuilds
 p.habitats.rebuild()
 check(p.habitats.flood_rebuilds==reflood,"unchanged fence topology reused")
 p.capacity.rename(Vector2i(2,2),"東側園區")
 check(d.commit(d.path_preview(Vector2i(50,50),Vector2i(53,50)),p.cash),"construction in new land")
 check(p.expand_park(2),"purchase large")
 check(p.ground.scale.x==364.0 and p.ground.position.x==52.0,"expanded visual ground geometry")
 check(d.upper()-d.MIN==104 and d.object_limit()==4096 and p.capacity.animal_limit()==80 and p.capacity.guest_limit()==120,"large bounds and capacities")
 check(d.commit(d.path_preview(Vector2i(70,70),Vector2i(76,70)),p.cash),"large distant path")
 check(d.apply_heights({Vector2i(73,75):-1}),"terrain outside legacy map")
 p.terrain_editor.rebuild()
 var chunks:Dictionary=p.terrain_editor.chunks.duplicate()
 var first_mesh:Mesh=chunks.values()[0].mesh
 check(d.apply_heights({Vector2i(70,75):-1}),"second local terrain edit")
 p.terrain_editor.rebuild()
 check(chunks.values()[0].mesh==first_mesh and p.terrain_editor.chunks.size()>1,"unaffected mesh chunk reused")
 var path:Dictionary=d.snapshot();p.persist()
 await fresh("user://phase26-expand.cfg",false)
 check(p.construction.snapshot()==path and p.capacity.experimental and p.capacity.zone_name(Vector2i(2,2))=="東側園區","large land, roads, terrain, names, capacity reload")
 check(p.entrance.start.x==p.construction.MIN,"entrance reload")
 for tier in 3:
  await fresh("user://phase26-pressure-"+str(tier)+".cfg")
  var started:=Time.get_ticks_usec()
  var ok:=preload("res://ParkStressScenario.gd").build(p,tier)
  check(ok,"fixture "+str(tier))
  if not ok:continue
  var goal:Array=p.capacity.TIERS[tier]
  check(p.animals.size()==goal[0] and p.staff.workers.size()==goal[1] and p.visitors.size()==goal[2],"exact capacity "+str(tier))
  check(not p.staff.hire() and p.guests.spawn(false).is_empty(),"staff and guest hard limits "+str(tier))
  check(not p.population.conceive(0,1),"full capacity prevents conception "+str(tier))
  var w:Dictionary=p.staff.workers[0]
  w.zone=Vector3i(1,1,1)
  check(p.staff.same_zone(Vector2i(1,1),w.zone) and not p.staff.same_zone(Vector2i(-22,-22),w.zone),"zone assignment "+str(tier))
  w.zone=null
  if tier>0:check(not p.capacity.set_experimental(false),"cannot disable over legacy cap "+str(tier))
  var frames:Array=[]
  for n in 120:
   var t:=Time.get_ticks_usec();p.simulate(.1);frames.append(float(Time.get_ticks_usec()-t)/1000.0)
  frames.sort()
  var safe:=true
  for i in p.animals.size():
   if not p.relocated[i]:continue
   var c:Vector2i=p.construction.cell(p.animals[i].position)
   safe=safe and p.habitats.usable(p.habitats.region_at(c))
   if S.MARINE.has(p.population.records[i].species):safe=safe and p.aquarium.tanks.has(c)
  check(safe,"habitat boundaries under pressure "+str(tier))
  var animal_count:int=p.animals.size();var worker_count:int=p.staff.workers.size()
  var elapsed:float=p.elapsed
  p.clock.set_speed(0);p.clock.advance(.1,p.simulate)
  check(is_equal_approx(p.elapsed,elapsed),"pause "+str(tier))
  for speed in [1,2,3]:
   elapsed=p.elapsed;p.clock.set_speed(speed);p.clock.advance(.1,p.simulate)
   check(is_equal_approx(p.elapsed-elapsed,.1*speed),"clock speed %d tier %d"%[speed,tier])
  p.persist()
  print("PRESSURE ",JSON.stringify({"tier":tier,"setup_and_sim_ms":(Time.get_ticks_usec()-started)/1000.0,"sim_p50":frames[59],"sim_p95":frames[113],"animals":animal_count,"staff":worker_count,"guests":p.visitors.size()}))
  await fresh("user://phase26-pressure-"+str(tier)+".cfg",false)
  check(p.animals.size()==animal_count and p.staff.workers.size()==worker_count,"high capacity save reload "+str(tier))
 # challenge rule does not expose high capacity even after tampered experimental flag
 p.challenge.id="test";p.capacity.experimental=true
 check(p.capacity.animal_limit()==24 and p.capacity.staff_limit()==12 and p.capacity.guest_limit()==24 and not p.capacity.can_expand(2),"challenge locked to legacy capacity")
 p.queue_free();await process_frame
 quit(1 if fails else 0)
