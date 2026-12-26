extends SceneTree
## Isolated high-capacity benchmark. Warm 20 steps and sample 160 fixed steps.
func _initialize():call_deferred("run")

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var path:="user://phase26-profile.cfg"
 if FileAccess.file_exists(path):quit(2);return
 seed(8483)
 var park:Node=load("res://Park.tscn").instantiate()
 park.save_path=path
 root.add_child(park)
 park.set_process(false)
 park.performance_mode.set_process(false)
 park.guide.dismiss()
 park.set_speed(0)
 park.cash=1000000
 if not preload("res://ParkStressScenario.gd").build(park,2):quit(3);return
 var us:Array[int]=[]
 for i in 180:
  var start:=Time.get_ticks_usec()
  park.simulate(.1)
  if i>=20:us.append(Time.get_ticks_usec()-start)
  if i%20==19:
   var state:Array=[park.cash,park.hunger.duplicate(),park.actions.duplicate()]
   for a in park.animals:state.append(a.position)
   for g in park.visitors:state.append(g.node.position)
   for w in park.staff.workers:state.append(w.node.position)
   print("STATE ",i+1," ",hash(state))
 us.sort()
 print("SIM ",JSON.stringify({"steps":us.size(),"animals":park.animals.size(),"guests":park.visitors.size(),"staff":park.staff.workers.size(),"p50_ms":us[79]/1000.,"p95_ms":us[151]/1000.,"peak_ms":us.back()/1000.}))
 park.queue_free()
 await process_frame
 quit()
