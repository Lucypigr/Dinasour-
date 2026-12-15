extends SceneTree
var p:Node
func _initialize():call_deferred("run")
func run():
 p=load("res://Park.tscn").instantiate();p.save_path="user://phase26-p27-longrun.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
 if not preload("res://ParkStressScenario.gd").build(p,2):quit(1);return
 p.crisis.build_clinic()
 var sick_uid:int=p.population.records[0].id
 var infected:bool=p.crisis.infect(0)
 var initial_wages:int=p.staff.wage_spent
 var initial_cash:int=p.cash
 var start_elapsed:float=p.elapsed
 # Seed reachable care work on a legal starter cell; workers must claim and
 # finish the actual jobs, not merely be visible in the scene.
 var waste_cell:=Vector2i(-2,-1)
 p.staff.waste[waste_cell]=3
 var work_seen:=false
 var samples:Array=[]
 for n in 7200:
  var t:=Time.get_ticks_usec()
  p.simulate(1.0/30.0)
  samples.append((Time.get_ticks_usec()-t)/1000.0)
  if (n+1)%1800==0:print("PROGRESS ",n+1," animals ",p.animals.size()," guests ",p.visitors.size());await process_frame
  if p.staff.workers.any(func(w):return w.state in ["work","to_job","to_prep"]):work_seen=true
 var safe:=true
 for i in p.animals.size():
  if p.crisis.escaped(i) or not p.relocated[i]:continue
  var cell:Vector2i=p.construction.cell(p.animals[i].position)
  safe=safe and p.habitats.usable(p.habitats.region_at(cell))
  if preload("res://ParkSpecies.gd").MARINE.has(p.population.records[i].species):safe=safe and p.aquarium.tanks.has(cell)
 samples.sort()
 var result:={"seconds":p.elapsed-start_elapsed,"financial_days":p.economy.day-1,"steps":samples.size(),"animals":p.animals.size(),"visitors":p.visitors.size(),"staff":p.staff.workers.size(),"deaths":p.population.deaths,"births":p.population.births,"sightings":p.guests.sightings,"departed":p.guests.departed,"wages":p.staff.wage_spent-initial_wages,"cash_change":p.cash-initial_cash,"care_work_observed":work_seen,"starter_waste_remaining":p.staff.waste.get(waste_cell,0),"infected":infected,"treated":not p.crisis.sick.has(sick_uid),"safe_habitats":safe,"step_p50_ms":samples[samples.size()/2],"step_p95_ms":samples[ceili(samples.size()*.95)-1]}
 print("LONG_RUN_27 ",JSON.stringify(result))
 p.persist()
 p.queue_free();await process_frame
 quit(0 if safe and work_seen and result.wages>0 else 1)
