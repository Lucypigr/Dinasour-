extends SceneTree
var p:Node
var out:String
func _initialize():call_deferred("run")
func capture(name:String,size:Vector2i):
 root.size=size
 await process_frame;await RenderingServer.frame_post_draw
 await process_frame;await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty():quit(1);return
 img.save_png(out.path_join(name+".png"))
 print("VISUAL ",JSON.stringify({"name":name,"size":[size.x,size.y],"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"video_memory":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)}))
func run():
 out=OS.get_environment("POND_VISUAL_DIR");DirAccess.make_dir_recursive_absolute(out)
 p=load("res://Park.tscn").instantiate();p.save_path="user://phase26-visual.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.guide.dismiss();p.performance_mode.set_process(false);p.performance_mode.apply_level(2)
 if not preload("res://ParkStressScenario.gd").build(p,2):quit(1);return
 p.set_speed(0);p.ui.hide()
 await capture("large-mixed-overview",Vector2i(900,506))
 p.camera_control.center=p.construction.cell_world(Vector2i(10,6));p.camera_control.overview_size=26;p.set_view(false)
 await capture("large-close-habitats",Vector2i(900,506))
 p.ui.show();p.minimap.show()
 await capture("large-minimap-landscape",Vector2i(844,390))
 await capture("large-minimap-portrait",Vector2i(390,844))
 p.expansion.open()
 await capture("land-management-portrait",Vector2i(390,844))
 await capture("land-management-landscape",Vector2i(844,390))
 p.expansion.close()
 p.performance_mode.open()
 await capture("benchmark-portrait",Vector2i(390,844))
 await capture("benchmark-landscape",Vector2i(844,390))
 p.performance_mode.set_process(true)
 await p.performance_mode.begin(0)
 var limit:=Time.get_ticks_msec()+70000
 while is_instance_valid(p.performance_mode.benchmark) and Time.get_ticks_msec()<limit:
  await process_frame
 if is_instance_valid(p.performance_mode.benchmark):push_error("Benchmark timed out");quit(1);return
 if not p.performance_mode.report.contains("1% low"):push_error("Benchmark report missing "+p.performance_mode.report);quit(1);return
 print("INTERACTIVE BENCH ",p.performance_mode.report.replace("\n"," | "))
 await capture("benchmark-result-portrait",Vector2i(390,844))
 p.performance_mode.close()
 p.queue_free();await process_frame;quit()
