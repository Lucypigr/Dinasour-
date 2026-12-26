extends "res://tests/marine_suite.gd"

func run():
 if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 var out:=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 seed(470)
 var id:=preload("res://ParkSaveSlots.gd").import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
 await fresh(preload("res://ParkSaveSlots.gd").path(id),false)
 var finance:bool="--finance" in OS.get_cmdline_user_args()
 var section:Node=p.finance if finance else p.management
 section.open()
 for size in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=size
  for i in (6 if finance else 9):
   if finance:section.choose_tab(i)
   else:section.choose_tab(i,false)
   for j in 5:await RenderingServer.frame_post_draw
   var tag:="%d-%d"%[size.x,i]
   print(tag," ",section.panel.size," ",section.listing.size)
   if root.get_texture().get_image().save_png(out.path_join(tag+".png"))!=OK:quit(3);return
 section.close()
 p.queue_free()
 await process_frame
 quit()
