extends SceneTree
## Use native skinning to catch importer and motion-library regressions.
func _initialize():call_deferred("run")

func run():
 if DisplayServer.get_name()=="headless":quit(2);return
 var builder:=preload("res://Habitat.gd").new()
 var stage:=Node3D.new()
 root.add_child(stage)
 root.size=Vector2i(128,80)
 var camera:=Camera3D.new()
 stage.add_child(camera)
 camera.position=Vector3(0,1,3)
 var failures:=0
 for key in ["rockhopper","flamingo","eurasian_otter","beaver","platypus","nile_crocodile","american_alligator"]:
  var body:=builder.create_animal_visual(stage,1.,key)
  var player:AnimationPlayer=body.get_meta("animation_player")
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var pieces:Array=body.get_meta("motion_model").find_children("*","MeshInstance3D",true,false)
  var clips:=["idle","walk","run","eat","drink","rest","forage","wade","water_forage","swim","dive"]
  if key=="rockhopper":clips.append_array(["p31_preen","p31_shake","p31_display"])
  if key=="nile_crocodile":clips.append_array(["p31_watch","p31_sniff","p31_display"])
  for clip in clips:
   if not player.has_animation(clip):
    print("FAIL ",key," missing ",clip)
    failures+=1
    continue
   player.play(clip,0)
   player.advance(0)
   var low:=INF
   var high:=-INF
   var poses:={}
   for i in 16:
    player.seek(i*player.current_animation_length/16.,true)
    await RenderingServer.frame_post_draw
    var sole:=INF
    for part:MeshInstance3D in pieces:
     var baked:=part.bake_mesh_from_current_skeleton_pose()
     var box:AABB=part.global_transform*baked.get_aabb()
     poses[box]=true
     sole=minf(sole,box.position.y)
    low=minf(low,sole)
    high=maxf(high,sole)
   var wet:bool=key!="flamingo" and clip in ["swim","dive","water_forage"]
   var ok:bool=poses.size()>1 and (wet or (low>-.004 and high<.004))
   if not ok:failures+=1
   print("PASS " if ok else "FAIL ",key," ",clip," ",low," ",high)
  body.free()
 for child in [builder.camera,builder.sun,builder.bowl,builder.starter_gate]:child.free()
 builder.free()
 quit(int(failures>0))
