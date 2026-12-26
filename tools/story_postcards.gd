extends SceneTree
## Render real starting residents and the research centre from the six career parks.
const Park=preload("res://Park.gd")
const Subject={"story_founder":"capybara","story_rescue":"deer","story_savanna":"giraffe","story_rainforest":"blue_yellow_macaw","story_ocean":"blacktip_reef_shark","story_prehistoric":"lab"}
func _initialize():call_deferred("run")

func run():
 var out:=OS.get_environment("P29_VISUAL")
 if DisplayServer.get_name()=="headless" or out.is_empty() or OS.get_environment("XDG_DATA_HOME").is_empty():
  quit(2)
  return
 DirAccess.make_dir_recursive_absolute(out)
 root.size=Vector2i(640,360)
 for key in Subject:
  if not OS.get_cmdline_user_args().is_empty() and key not in OS.get_cmdline_user_args():continue
  Park.session_slot={"mode":key,"name":key,"path":"user://pond-slot-"+key+".cfg"}
  var p:Node=load("res://Park.tscn").instantiate()
  root.add_child(p)
  p.set_process(false)
  await process_frame
  if not p.challenge.career.ready:quit(1);return
  p.ui.hide()
  if Subject[key]=="lab":
   p.set_view(false)
   p.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
   p.camera.size=6.4
   p.camera.position=Vector3(16,6,8)
   p.camera.look_at(Vector3(11.1,1.,-2.3))
  else:
   var selected:=-1
   for i in p.animals.size():
    if p.population.records[i].species==Subject[key]:
     selected=i
     break
   if selected<0:quit(3);return
   p.selected=selected
   p.set_view(true)
   p.camera_control.track(p.animals[selected])
   if key=="story_rainforest" or key=="story_savanna":
    var animal:Node3D=p.animals[selected]
    var aim:Vector3=animal.global_position+Vector3.UP*animal.get_meta("focus_height")*animal.scale.y
    p.camera.position=aim+(Vector3(-.16,.30,1.28) if key=="story_rainforest" else Vector3(-3.8,1.2,6.7))
    p.camera.look_at(aim)
  for j in 4:await RenderingServer.frame_post_draw
  if root.get_texture().get_image().save_jpg(out.path_join(key+".jpg"),.96)!=OK:quit(4);return
  print("FRAME ",key," ",p.camera.position)
  p.queue_free()
  await process_frame
 quit()
