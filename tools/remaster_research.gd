extends "res://tests/marine_suite.gd"
func run():
 if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var out:=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 seed(470)
 var id:=preload("res://ParkSaveSlots.gd").import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
 await fresh(preload("res://ParkSaveSlots.gd").path(id),false)
 p.research.open()
 for size in [Vector2i(390,844),Vector2i(844,390),Vector2i(320,568),Vector2i(568,320)]:
  p.ux.set_scale(2 if size.x in [320,568] else 0)
  root.size=size
  for key in ["triceratops","moon_jelly"]:
   p.research.select_species(key)
   for j in 7:await RenderingServer.frame_post_draw
   var tag:="%d-%s"%[size.x,key]
   print(tag," ",p.research.panel.get_global_rect()," ",p.research.display.get_global_rect())
   if root.get_texture().get_image().save_png(out.path_join(tag+".png"))!=OK:quit(3);return
 p.research.close()
 p.queue_free()
 await process_frame
 quit()
