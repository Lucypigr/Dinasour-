extends SceneTree
## Actual Compatibility renderer, identical stage/camera for old vs new rig loops.
## P31_VISUAL output directory; 15 representative clips, 16 sampled frames each.
const FIXTURES={"capybara":["forage","sniff"],"lion":["social","groom"],"tiger":["alert","display"],"elephant":["alert","display"],"wolf":["social","play"],"fox":["alert","watch"],"giraffe":["forage","sniff"],"koala":["rest","stretch"],"rockhopper":["social","preen"],"nile_crocodile":["alert","display"],"blacktip_reef_shark":["swim","bank"],"trex":["alert","display"],"raptor":["social","play"],"triceratops":["alert","display"],"brachiosaurus":["alert","watch"]}
func _initialize():call_deferred("run")
func run():
 if DisplayServer.get_name()=="headless":print("FAIL no renderer");quit(1);return
 root.size=Vector2i(640,360)
 var stage:=Node3D.new();root.add_child(stage)
 var h:Node=preload("res://Habitat.gd").new()
 var world:=WorldEnvironment.new();world.environment=Environment.new()
 world.environment.background_mode=Environment.BG_COLOR;world.environment.background_color=Color("22332f")
 world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;world.environment.ambient_light_color=Color("f6eac7");world.environment.ambient_light_energy=.85
 stage.add_child(world)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-40,-28,0);sun.light_energy=1.25;stage.add_child(sun)
 h.shape(stage,Vector3(0,-.08,0),Vector3(12,.14,9),"566d57")
 var cam:=Camera3D.new();stage.add_child(cam);cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=5.2;cam.position=Vector3(0,4,7.5);cam.look_at(Vector3(0,.8,0));cam.current=true
 var ui:=CanvasLayer.new();stage.add_child(ui)
 var title:=Label.new();title.position=Vector2(16,8);title.add_theme_font_size_override("font_size",18);ui.add_child(title)
 var sub:=Label.new();sub.position=Vector2(15,322);sub.add_theme_font_size_override("font_size",15);ui.add_child(sub)
 var out:=OS.get_environment("P31_VISUAL");DirAccess.make_dir_recursive_absolute(out)
 var index:=0
 for key in FIXTURES:
  var pair:Array=FIXTURES[key]
  var models:Array=[]
  var players:Array=[]
  for j in 2:
   var body:Node3D=h.create_animal_visual(stage,1,key)
   var factor:float=2.2/maxf(preload("res://ParkSpecies.gd").DATA[key].length,float(body.get_meta("focus_height",.5))*2.3)
   body.scale=Vector3.ONE*factor;body.rotation.y=PI*.15;body.position=Vector3(-1.55 if j==0 else 1.55,0,0)
   var player:AnimationPlayer=body.get_meta("animation_player")
   player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   var clip:String=pair[0] if j==0 else "p31_"+pair[1]
   if not player.has_animation(clip):print("FAIL ",key," ",clip);quit(1);return
   player.play(clip,0);players.append(player);models.append(body)
  title.text=key.to_upper()+"   |   SAME RIG / SAME LIGHT / SAME CAMERA"
  sub.text="       BEFORE: "+pair[0]+"                      AFTER: "+pair[1]
  for frame in 16:
   for player in players:player.seek(player.current_animation_length*float(frame)/16,true)
   await process_frame;await RenderingServer.frame_post_draw
   var image:=root.get_texture().get_image()
   if image.is_empty():print("FAIL empty frame");quit(1);return
   if image.save_jpg(out.path_join("%03d.jpg"%(index*16+frame)),.85)!=OK:print("FAIL save frame");quit(1);return
  print("CAPTURE ",key," ",pair," 16 actual frames")
  for node in models:node.free()
  index+=1
 for orphan in [h.camera,h.sun,h.bowl,h.starter_gate]:
  if is_instance_valid(orphan):orphan.free()
 h.free();stage.queue_free();await process_frame;await process_frame;quit()
