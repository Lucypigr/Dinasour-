extends SceneTree
func _initialize():call_deferred("run")
func run():
 seed(271)
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://phase26-profile271.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.guide.dismiss()
 if not preload("res://ParkStressScenario.gd").build(p,2):quit(1);return
 p.rc2_profiling=true
 var samples:Array=[]
 for i in 360:
  var t:=Time.get_ticks_usec()
  p.simulate(.1)
  samples.append((Time.get_ticks_usec()-t)/1000.)
  if i%60==59:print("PROFILE_PART ",i+1," ",JSON.stringify(p.rc2_profile));await process_frame
 samples.sort()
 print("PROFILE ",JSON.stringify({"segments_usec":p.rc2_profile,"steps":samples.size(),"p50":samples[180],"p95":samples[341],"max":samples[-1],"seconds":p.elapsed}))
 p.queue_free();await process_frame;quit()
