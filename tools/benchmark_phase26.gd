extends SceneTree
# Identical fixture and scripted sim deltas for pre/post comparison.
var p:Node
var model_ms:=0.0
func _initialize():call_deferred("run")
func box(c:Vector2i)->void:
 var d:RefCounted=p.construction
 d.commit(d.path_preview(Vector2i(6,1),Vector2i(c.x+8,1)),p.cash)
 var corners:=[c,c+Vector2i(8,0),c+Vector2i(8,8),c+Vector2i(0,8)]
 for j in 4:d.commit(d.fence_preview(corners[j],corners[(j+1)%4]),p.cash)
 d.commit(d.gate_preview(d.edge_center(Vector3i(c.x,c.y,0))),p.cash)
 p.habitats.rebuild()
 p.reconcile_habitats()
 p.guests.reconcile()
func populate(c:Vector2i,k:String):
 var t:=Time.get_ticks_usec()
 var r:Dictionary=p.population.founder(p.population.next_id,"Benchmark","F",6.0,.5,k)
 p.population.next_id+=1
 p.population.records.append(r)
 p.append_individual(r,p.construction.cell_world(c),true)
 model_ms+=(Time.get_ticks_usec()-t)/1000.0
func percentile(a:Array,f:float)->float:
 a.sort();return a[clampi(ceili(a.size()*f)-1,0,a.size()-1)]
func profile_tick(dt:float)->Dictionary:
 var t:=Time.get_ticks_usec()
 p.elapsed+=dt;p.wetland.step(dt);p.aquarium.step(dt);p.ecology.step(dt)
 var values:Dictionary={"environment":(Time.get_ticks_usec()-t)/1000.0}
 t=Time.get_ticks_usec()
 if p.has_method("build_tick_index") and p.animals.size()>12:p.build_tick_index();p.tick_grouping=true
 for i in p.animals.size():p.step_animal(i,dt)
 if p.has_method("build_tick_index"):p.tick_grouping=false
 values.animals=(Time.get_ticks_usec()-t)/1000.0
 t=Time.get_ticks_usec();p.population.step(dt);p.market.tick_candidate()
 values.population=(Time.get_ticks_usec()-t)/1000.0
 t=Time.get_ticks_usec()
 if p.has_method("build_tick_index") and p.animals.size()>12:p.build_tick_index();p.tick_grouping=true
 p.step_visitors(dt)
 if p.has_method("build_tick_index"):p.tick_grouping=false
 values.guests=(Time.get_ticks_usec()-t)/1000.0
 t=Time.get_ticks_usec();p.staff.step(dt);values.staff=(Time.get_ticks_usec()-t)/1000.0
 t=Time.get_ticks_usec();p.crisis.step(dt);p.research.step(dt);p.economy.step(dt);p.progress.step(dt);p.guide.tutorial.tick(dt);p.challenge.step(dt)
 values.other=(Time.get_ticks_usec()-t)/1000.0
 return values
func run():
 root.size=Vector2i(900,506)
 for scenario in ["general","wetland","aviary","aquarium","mixed"]:
  seed(2600)
  model_ms=0
  var t:=Time.get_ticks_usec()
  p=load("res://Park.tscn").instantiate()
  p.save_path="user://benchmark-"+scenario+".cfg";DirAccess.remove_absolute(p.save_path)
  root.add_child(p);p.set_process(false);p.guide.dismiss();
  if p.has_method("build_tick_index"):p.performance_mode.set_process(false);p.performance_mode.apply_level(2)
  p.set_speed(1);p.sandbox=true;p.cash=1000000
  var load_ms:float=(Time.get_ticks_usec()-t)/1000.0
  t=Time.get_ticks_usec()
  var c:=Vector2i(6,2)
  box(c)
  if scenario=="wetland" or scenario=="mixed":
   p.wetland.edit(c+Vector2i(3,3),"shallow",true)
   p.wetland.place(c+Vector2i(2,1),"fish_feeder")
   populate(c+Vector2i(1,1),"flamingo")
  if scenario=="aviary" or scenario=="mixed":
   c=Vector2i(16,2) if scenario=="mixed" else c
   if scenario=="mixed":box(c)
   p.aviary.build_wall(c,"metal_mesh")
   p.aviary.build_roof(c,"dome")
   p.aviary.build_door(c,"double")
   populate(c+Vector2i(1,1),"blue_yellow_macaw")
  if scenario=="aquarium" or scenario=="mixed":
   c=Vector2i(6,12) if scenario=="mixed" else c
   if scenario=="mixed":
    p.construction.commit(p.construction.path_preview(Vector2i(5,1),Vector2i(5,12)),p.cash)
    p.construction.commit(p.construction.path_preview(Vector2i(5,11),Vector2i(14,11)),p.cash)
    box(c)
   for cell in p.habitats.regions[p.habitats.region_at(c)].cells:
    p.aquarium.configure(cell,3,26,35)
   p.aquarium.draw()
   populate(c+Vector2i(2,2),"blue_tang")
  if scenario=="general":populate(c+Vector2i(2,2),"deer")
  p.construction_view.rebuild()
  for i in 8:p.guests.spawn(false)
  p.staff.hire()
  var setup_ms:float=(Time.get_ticks_usec()-t)/1000.0
  p.ui.visible=false;p.camera_control.center=p.construction.cell_world(Vector2i(12,8));p.camera_control.overview_size=38;p.set_view(false)
  var sim:Array=[]
  var groups:Dictionary={}
  for n in 60:
   t=Time.get_ticks_usec();var split:=profile_tick(.1);sim.append((Time.get_ticks_usec()-t)/1000.0)
   for k in split:
    if not groups.has(k):groups[k]=[]
    groups[k].append(split[k])
  var phases:Dictionary={}
  for k in groups:phases[k]=percentile(groups[k],.95)
  t=Time.get_ticks_usec();p.habitats.rebuild();var map_ms:float=(Time.get_ticks_usec()-t)/1000.0
  t=Time.get_ticks_usec();p.persist();var save_ms:float=(Time.get_ticks_usec()-t)/1000.0
  var frames:Array=[]
  if DisplayServer.get_name()!="headless":
   for n in 21:
    t=Time.get_ticks_usec();await process_frame;await RenderingServer.frame_post_draw
    if n>0:frames.append((Time.get_ticks_usec()-t)/1000.0)
  var result:={"name":scenario,"animals":p.animals.size(),"guests":p.visitors.size(),"staff":p.staff.workers.size(),"load_ms":load_ms,"setup_ms":setup_ms,"model_spawn_ms":model_ms,"sim_p50":percentile(sim,.5),"sim_p95":percentile(sim,.95),"map_ms":map_ms,"save_ms":save_ms,"static_mem":OS.get_static_memory_usage(),"stage_p95":phases,"habitat_route_searches":p.habitats.route_searches}
  if not frames.is_empty():
   result.merge({"fps":1000.0*frames.size()/frames.reduce(func(a,b):return a+b,0.0),"frame_p50":percentile(frames,.5),"frame_p95":percentile(frames,.95),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"video_mem":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)})
   var out:=OS.get_environment("POND_VISUAL_DIR")
   if not out.is_empty():DirAccess.make_dir_recursive_absolute(out);root.get_texture().get_image().save_png(out.path_join(scenario+".png"))
  print("BENCH ",JSON.stringify(result))
  p.queue_free();await process_frame
 quit()
