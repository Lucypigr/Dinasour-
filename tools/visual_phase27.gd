extends SceneTree
var out:String
func _initialize():call_deferred("run")
func capture(name:String,extent:Vector2i):
 root.size=extent
 for i in 4:
  await process_frame
  await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty() or img.save_png(out.path_join(name+".png"))!=OK:
  push_error("Capture failed "+name)
  quit(1)
 print("VISUAL ",name," ",extent," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func run():
 out=OS.get_environment("POND_VISUAL_DIR")
 DirAccess.make_dir_recursive_absolute(out)
 var p:Node=load("res://Park.tscn").instantiate()
 p.save_path="user://pond-slot-visual.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss()
 p.set_speed(0);p.persist()
 p.queue_free();await process_frame
 var title:Node=load("res://ParkTitle.tscn").instantiate()
 root.add_child(title)
 await capture("01-title-portrait",Vector2i(390,844))
 await capture("02-title-landscape",Vector2i(844,390))
 title.show_slots()
 await capture("03-save-slots",Vector2i(390,844))
 title.create_page("career")
 await capture("04-new-park",Vector2i(844,390))
 title.queue_free();await process_frame
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase26-p27-visual.cfg";p.sandbox=true
 root.add_child(p);p.set_process(false);p.guide.dismiss();p.performance_mode.set_process(false)
 p.performance_mode.apply_level(2)
 if not preload("res://ParkStressScenario.gd").build(p,2):
  quit(1);return
 p.set_speed(0)
 await capture("05-mixed-park",Vector2i(844,390))
 p.builder.open()
 await capture("06-build-search",Vector2i(390,844))
 p.builder.close()
 p.progress.open();p.progress.select_page(5)
 await capture("07-achievements",Vector2i(844,390))
 p.progress.close();p.toggle_photo()
 await capture("08-photo-mode",Vector2i(844,390))
 p.toggle_photo();p.finance.open()
 await capture("09-finance",Vector2i(390,844))
 p.finance.close();p.management.open()
 await capture("10-management",Vector2i(844,390))
 p.management.close();p.queue_free();await process_frame
 quit()
