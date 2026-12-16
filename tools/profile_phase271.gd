extends SceneTree
## Same simulation order as Park.simulate; isolated diagnostic, no gameplay changes.
var totals:Dictionary={}
func _initialize():call_deferred("run")
func record(k:String,t:int):
 totals[k]=int(totals.get(k,0))+Time.get_ticks_usec()-t
func run():
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase26-profile271.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
 if not preload("res://ParkStressScenario.gd").build(p,2):quit(1);return
 var dt:=1.0/30
 for n in 360:
  var t:=Time.get_ticks_usec()
  p.elapsed+=dt;p.wetland.step(dt);p.aquarium.step(dt);p.ecology.step(dt)
  record("ecology_water",t);t=Time.get_ticks_usec()
  p.tick_grouping=p.animals.size()>12
  if p.tick_grouping:p.build_tick_index()
  for i in p.animals.size():p.step_animal(i,dt)
  p.tick_grouping=false
  record("animals",t);t=Time.get_ticks_usec()
  p.population.step(dt);p.market.tick_candidate()
  p.tick_grouping=p.animals.size()>12
  if p.tick_grouping:p.build_tick_index()
  p.step_visitors(dt);p.tick_grouping=false
  record("visitors_population",t);t=Time.get_ticks_usec()
  p.staff.step(dt)
  record("staff",t);t=Time.get_ticks_usec()
  p.crisis.step(dt);p.research.step(dt);p.economy.step(dt);p.progress.step(dt);p.guide.tutorial.tick(dt);p.challenge.step(dt)
  record("crisis_finance_other",t)
  if n%60==0:await process_frame
 print("PROFILE271 ",JSON.stringify(totals))
 p.queue_free();await process_frame;quit()
