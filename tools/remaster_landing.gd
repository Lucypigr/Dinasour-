extends "res://tools/remaster_water.gd"
## Capture the real shore state machine without waiting in real time for arrival.
func run():
 if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 out=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(out)
 seed(470)
 root.size=Vector2i(640,360)
 var keys:=["california_sea_lion","ringed_seal","sea_otter"]
 if "--turtles" in OS.get_cmdline_user_args():keys=["green_sea_turtle","hawksbill"]
 for key in keys:
  await scene()
  var c:=build_enclosure()
  setup_tank(key,c)
  p.construction_view.rebuild()
  p.market.select_species(key)
  p.market.target=c
  check(p.market.buy(),key+" purchase")
  var i:int=p.animals.size()-1
  var uid:int=p.population.records[i].id
  var player:AnimationPlayer=p.players[i]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var frame:=0
  var arrived:=false
  for n in 1800:
   p.hunger[i]=100
   p.step_animal(i,.1)
   player.advance(.1)
   var st:Dictionary=p.aquarium.states.get(uid,{})
   if not arrived and st.get("going_shore",false):
    arrived=true
    var platform:Vector3=p.construction.cell_world(c+Vector2i(2,1))
    platform.y=p.aquarium.ceiling(st.landing)
    var delta:Vector3=p.construction.cell_world(st.landing)-platform
    delta.y=0
    var focus:=platform+delta*.5
    p.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
    p.camera.size=3.65
    p.camera.position=focus+delta.rotated(Vector3.UP,PI*.5)*3+Vector3.UP*3.4
    p.camera.look_at(focus)
   if arrived:
    await RenderingServer.frame_post_draw
    if root.get_texture().get_image().save_png(out.path_join("%s_%03d.png"%[key,frame]))!=OK:quit(3);return
    if frame%10==0:print(key," ",frame," ",player.current_animation," ",p.animals[i].position)
    frame+=1
    if not st.get("onshore",false) and not st.get("going_shore",false):break
  check(frame>=75 and frame<100,key+" complete crossing")
 p.queue_free()
 await process_frame
 quit(int(fails>0))
