extends SceneTree
const PARK=preload("res://Park.gd")
const C=preload("res://ParkCareer.gd")
var p:Node
func _initialize():call_deferred("run")
func capture(file:String,extent:Vector2i):
 root.size=extent
 await process_frame;await process_frame
 await RenderingServer.frame_post_draw;await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty():push_error("empty screenshot "+file);return
 if img.save_jpg(file,.84)!=OK:push_error("capture failed "+file)
 print("FRAME ",file," ",img.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
func run():
 var out:=OS.get_environment("P29_VISUAL")
 DirAccess.make_dir_recursive_absolute(out)
 for key in C.STORIES:
  root.size=Vector2i(640,360)
  PARK.session_slot={"mode":key,"name":C.STORIES[key].name,"path":"user://pond-slot-"+key+".cfg"}
  p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false)
  await process_frame
  if not p.challenge.career.ready:quit(1);return
  p.ui.hide();p.set_view(false)
  if key=="story_founder":
   p.camera_control.center=Vector3(0,0,0);p.camera_control.overview_size=17
  else:
   p.camera_control.center=Vector3(18,0,8) if key in ["story_savanna","story_rescue","story_prehistoric"] else Vector3(18,0,0)
   p.camera_control.overview_size=24 if key in ["story_ocean","story_rainforest"] else 22
  p.camera_control.heading=3.5;p.camera_control.apply_overview()
  if key=="story_rainforest":p.rainforest.roof_mode=2
  await capture(out.path_join(key+".jpg"),Vector2i(640,360))
  if key in ["story_rainforest","story_ocean"]:
   p.ui.show();p.challenge.open()
   await capture(out.path_join(key+"-portrait.jpg"),Vector2i(390,844))
   await capture(out.path_join(key+"-landscape.jpg"),Vector2i(932,430))
  p.queue_free();await process_frame;await process_frame
 quit(0)
