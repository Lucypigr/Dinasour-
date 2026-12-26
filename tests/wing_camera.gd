extends SceneTree
## Project deformed wing vertices at phone aspect ratios, without a park HUD.
const S=preload("res://ParkSpecies.gd")
var failures:=0

func _initialize():call_deferred("run")

func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:failures+=1

func run():
 if DisplayServer.get_name()=="headless":quit(2);return
 var builder:=preload("res://Habitat.gd").new()
 var view:=SubViewport.new()
 root.add_child(view)
 var stage:=Node3D.new()
 view.add_child(stage)
 var camera:=Camera3D.new()
 view.add_child(camera)
 var control:=preload("res://ParkCamera.gd").new(camera,Rect2(-50,-50,100,100))
 for key in S.PTEROSAURS:
  var animal:=builder.create_animal_visual(stage,1.,key)
  var player:AnimationPlayer=animal.get_meta("animation_player")
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var parts:Array=animal.get_meta("motion_model").find_children("*","MeshInstance3D",true,false)
  for size in [Vector2i(844,390),Vector2i(390,844)]:
   view.size=size
   var aspect:float=float(size.x)/size.y
   var base:=maxf(2.2,maxf(animal.get_meta("focus_height")*(7.65 if aspect>1 else 5.55),S.DATA[key].length*1.64/minf(1.,aspect)))
   animal.set_meta("ground_distance",base)
   control.eye_distance=base
   control.set_view(true,animal)
   for clip in ["takeoff","flap","glide","land"]:
    player.play(clip,0)
    var fits:=true
    for phase in 8:
     player.seek(player.current_animation_length*phase/8.,true)
     await RenderingServer.frame_post_draw
     var points:=PackedVector3Array()
     for part:MeshInstance3D in parts:
      var mesh:Mesh=part.bake_mesh_from_current_skeleton_pose()
      if mesh==null:quit(3);return
      points.append_array(part.global_transform*mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
     if points.is_empty():quit(4);return
     for angle in [0.,PI*.25,PI*.5,PI*.75,PI]:
      control.orbit=angle
      control.track(animal)
      var frame:=camera.get_camera_projection()
      var local:PackedVector3Array=camera.global_transform.affine_inverse()*points
      for pt in local:
       if pt.z>=0 or absf(pt.x*frame.x.x)>-pt.z or absf(pt.y*frame.y.y)>-pt.z:
        fits=false
        break
    check(fits,key+" "+clip+" "+str(size))
   var start:=camera.position
   control.zoom(1.15)
   control.track(animal)
   check(start.distance_to(camera.position)>.1,key+" manual zoom "+str(size))
   player.play("perch",0)
   control.track(animal)
   check(is_equal_approx(control.wing_distance,1.),key+" fold "+str(size))
  animal.free()
 for node in [builder.camera,builder.sun,builder.bowl,builder.starter_gate]:node.free()
 builder.free()
 quit(int(failures>0))
