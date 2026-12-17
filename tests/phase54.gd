extends SceneTree
const P=preload("res://ParkClimateProfiles.gd")
const C=preload("res://ParkClimate.gd")
const PARK=preload("res://Park.gd")
var p:Node
var failures:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
 var coverage:=0
 for k in P.S.DATA:
  var d:Dictionary=P.profile(k)
  if P.BASE.has(k) or P.S.TEMPERATURE.has(k):coverage+=1
  else:print("MISSING PROFILE ",k)
  check(d.low<d.ideal and d.ideal<d.high and d.humidity>=0 and d.humidity<=100 and d.speculative==(k in P.S.PREHISTORIC),"climate adaptation "+k)
 check(coverage==115,"all species have explicit temperature source")
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase54.cfg"
 root.add_child(p);p.set_process(false);await process_frame
 var c:Node=p.climate
 check(not c.enabled,"old/independent existing saves opt in")
 p.guide.dismiss()
 check(c.set_season_length(7) and c.set_enabled(true) and c.active(),"opt in and season length")
 check(c.forecast().size()==3 and c.season(1)==0 and c.season(8)==1 and c.season(15)==2 and c.season(22)==3 and c.season(29)==0,"four seasons and three day forecast")
 c.step(.1)
 var initial:Array=c.forecast()
 var state:Dictionary=c.snapshot()
 c.step(1.0)
 check(absf(c.temp-float(state.temp))<=.481,"temperature changes smoothly")
 p.economy.day+=1;c.step(.1)
 check(c.schedule[0]==initial[0] and c.forecast()[0]==initial[1],"committed forecast becomes actual")
 var next:Dictionary=c.snapshot()
 c.restore(state);p.economy.day=c.origin_day+1;c.step(.1)
 check(c.schedule==next.schedule and c.rng.state==next.rng,"forecast RNG continuation exact after restore")
 # Force a committed weather row for a deterministic crisis boundary unit test.
 c.schedule[0].kind="storm";c.schedule[0].duration=1.0
 p.economy.day_time=0.0
 var serial:int=c.storm_serial
 c.step(.1);c.step(.1)
 check(c.storm_serial==serial+1 and c.storm_now(),"one existing crisis storm per weather day")
 var storm_state:Dictionary=c.snapshot()
 c.restore(storm_state);c.step(.1)
 check(c.storm_serial==serial+1,"storm reload cannot duplicate crisis")
 check(c.arrival_multiplier()>1,"real admission interval in heavy weather")
 c.temp=-9.0;p.ecology.invalidate();p.ecology.refresh()
 check(not p.ecology.advice(0).is_empty(),"low thermal suitability advice does not crash")
 check(P.profile("polar_bear").low<P.profile("capybara").low and P.profile("polar_bear").high<P.profile("capybara").high,"cold vs tropical adaptation")
 # Paid build on actual tutorial-style habitat, use the normal construction entry.
 p.cash=5000 # explicit starting fixture capital; all construction is paid
 p.market.select_species("deer")
 check(p.market.quick_build(5),"paid usable enclosure for climate gear")
 var valid:Variant=null
 var valid2:Variant=null
 for r in p.habitats.regions:
  for cell in r.cells:
   if p.habitat_art.free_cell(cell):
    if valid==null:valid=cell
    elif valid.distance_squared_to(cell)>1:valid2=cell;break
  if valid2!=null:break
 check(valid!=null and valid2!=null,"two valid gear cells")
 if valid!=null and valid2!=null:
  var money:int=p.cash
  check(p.habitat_art.place("climate_heater",valid) and money-p.cash==p.habitat_art.ITEMS.climate_heater[1],"heater pays standard construction")
  c.temp=0.0;c.rebuild_influence()
  check(c.local(valid).temperature>c.temp and c.cost_rate()>=3,"heater changes local temperature and incurs ongoing cost")
  c.conditions[valid]=53.0
  check(c.service_target(valid),"worn heater dispatch condition")
  check(p.habitat_art.move_prop(valid,valid2) and c.conditions.get(valid2,0)==53.0,"moving heater preserves wear")
  check(c.local(valid2).temperature>c.temp,"moved heater recalculates effect")
  check(p.staff.collect_jobs().any(func(job):return job.target==valid2 and job.kind=="filter"),"worn heater uses original mechanic queue")
  var repair_cost:int=p.economy.extras.climate_repairs
  check(p.staff.hire("mechanic"),"paid mechanic hire")
  for j in 600:
   p.staff.step(.1)
   if not c.service_target(valid2):break
  check(not c.service_target(valid2) and c.conditions[valid2]==100.0 and p.economy.extras.climate_repairs-repair_cost==p.staff.REPAIR_COST,"actual mechanic travel and repair spends money")
  var before:int=p.economy.extras.climate_upkeep
  p.economy.day_time=0.0;p.economy.step(120.0)
  check(p.economy.extras.climate_upkeep-before==c.cost_rate(),"real daily climate expense counted once")
 # Test climate integration with real paid room and tank construction.
 if valid!=null:
  check(p.rainforest.register_box(valid,"hall"),"paid thermal enclosure")
  c.temp=-4.0;c.humidity=34.0;p.rainforest.step(1.0)
  check(c.local(valid).indoor and c.local(valid).temperature>20.0 and c.local(valid).humidity>60.0,"indoor room retains controlled microclimate")
  p.rainforest.rooms[valid].heat=false
  var before_inside:float=p.rainforest.rooms[valid].temperature
  p.rainforest.step(5.0)
  check(p.rainforest.rooms[valid].temperature<before_inside,"disabled room heater responds to outdoor climate")
 p.market.select_species("ocellaris_clownfish")
 check(p.market.quick_build(5,true),"paid marine enclosure")
 if not p.aquarium.tanks.is_empty():
  var tank:Vector2i=p.aquarium.tanks.keys()[0]
  check(c.local(tank).indoor and c.local(tank).temperature==p.aquarium.tanks[tank].temp,"water temperature uses actual water authority")
 else:check(false,"water tank available")
 c.kind="storm"
 var adverse:float=p.guests.admission_interval()
 c.kind="clear"
 check(adverse>p.guests.admission_interval(),"weather modifies actual guest admission")
 var clock_state:Dictionary=c.snapshot()
 p.set_speed(0);p.clock.advance(2.0,p.simulate)
 check(c.snapshot()==clock_state,"paused simulation does not advance weather")
 p.persist()
 var saved:Dictionary=c.snapshot()
 p.queue_free();await process_frame;await process_frame
 p=load("res://Park.tscn").instantiate();p.save_path="user://phase54.cfg";root.add_child(p);p.set_process(false);await process_frame
 c=p.climate
 var loaded:Dictionary=c.snapshot()
 check(loaded.enabled==saved.enabled and loaded.schedule==saved.schedule and loaded.rng==saved.rng and loaded.condition==saved.condition and is_equal_approx(loaded.temp,saved.temp),"actual persisted climate forecast and equipment condition restore")
 check(c.set_enabled(false) and not c.active(),"opt out preserves legacy rules")
 p.queue_free();await process_frame
 PARK.session_slot={"mode":"story_founder","name":"測試","path":"user://phase54-story.cfg"}
 p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false);await process_frame
 check(not p.climate.enabled and not p.climate.set_enabled(true) and not p.climate.active(),"career climate locked to original balancing")
 p.queue_free();await process_frame
 print("RESULT failures=",failures)
 quit(1 if failures else 0)
