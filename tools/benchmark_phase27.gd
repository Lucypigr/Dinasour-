extends SceneTree
func _initialize():call_deferred("run")
func pct(v:Array,q:float)->float:
 v.sort()
 return v[clampi(ceili(v.size()*q)-1,0,v.size()-1)]
func run():
 root.size=Vector2i(900,506)
 for tier in [0,1,2]:
  seed(2700)
  var p:Node=load("res://Park.tscn").instantiate()
  p.save_path="user://phase26-bench27-%d.cfg"%tier;p.sandbox=true
  root.add_child(p);p.guide.dismiss();p.set_process(false);p.performance_mode.set_process(false);p.performance_mode.apply_level(2)
  var t:=Time.get_ticks_usec()
  if not preload("res://ParkStressScenario.gd").build(p,tier):quit(1);return
  var setup:float=(Time.get_ticks_usec()-t)/1000.0
  p.set_speed(1);p.ui.hide()
  var frames:Array=[];var sim:Array=[];var pose:Array=[]
  for n in 100:
   t=Time.get_ticks_usec()
   p.simulate(1.0/30.0)
   var sim_ms:float=(Time.get_ticks_usec()-t)/1000.0
   var start:=Time.get_ticks_usec()
   if p.get("animation_budgeter")!=null:p.animation_budgeter.update(p,1.0/30.0)
   var pose_ms:float=(Time.get_ticks_usec()-start)/1000.0
   if DisplayServer.get_name()!="headless":
    await process_frame;await RenderingServer.frame_post_draw
   if n>=10:
    frames.append((Time.get_ticks_usec()-t)/1000.0);sim.append(sim_ms);pose.append(pose_ms)
  var a:Variant=p.get("animation_budgeter")
  print("P27BENCH ",JSON.stringify({"tier":tier,"headless":DisplayServer.get_name()=="headless","animals":p.animals.size(),"staff":p.staff.workers.size(),"guests":p.visitors.size(),"setup_ms":setup,"far":a.far_count if a!=null else 0,"sim_p50_ms":pct(sim,.5),"sim_p95_ms":pct(sim,.95),"pose_p95_ms":pct(pose,.95),"frame_p50_ms":pct(frames,.5),"frame_p95_ms":pct(frames,.95),"fps":1000.0*frames.size()/frames.reduce(func(x,y):return x+y,0.0),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"video_mem":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"static_mem":OS.get_static_memory_usage()}))
  p.queue_free();await process_frame
 quit()
