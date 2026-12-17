extends SceneTree
func _initialize():call_deferred("run")
func run():
 for level in [0,1,2]:
  seed(3100+level)
  var p:Node=load("res://Park.tscn").instantiate()
  p.save_path="user://phase26-phase31-bench-%d.cfg"%level
  root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
  if not preload("res://ParkStressScenario.gd").build(p,level):quit(1);return
  var start:int=OS.get_static_memory_usage()
  for i in 30:p.simulate(1.0/30)
  var samples:Array=[]
  for i in 240:
   var t:=Time.get_ticks_usec();p.simulate(1.0/30)
   samples.append((Time.get_ticks_usec()-t)/1000.0)
  samples.sort()
  print("BENCH31 ",JSON.stringify({"capacity":level,"animals":p.animals.size(),"guests":p.visitors.size(),"staff":p.staff.workers.size(),"p50":samples[120],"p95":samples[228],"memory_bytes":start,"memory_end":OS.get_static_memory_usage()}))
  p.queue_free();await process_frame;await process_frame
 quit()
