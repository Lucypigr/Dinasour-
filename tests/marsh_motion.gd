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
 var dogs:bool="--canids" in OS.get_cmdline_user_args()
 var hyena:bool="--hyena" in OS.get_cmdline_user_args()
 var cats:bool=dogs or hyena or "--cats" in OS.get_cmdline_user_args()
 var forest:bool="--forest" in OS.get_cmdline_user_args()
 for key in ["hyena"] if hyena else ["wolf","fox","dingo"] if dogs else ["tiger","jaguar","leopard","snow_leopard","cheetah","eurasian_lynx"] if cats else ["giant_panda","sun_bear","red_panda"] if forest else ["rockhopper","flamingo","eurasian_otter","beaver","platypus","nile_crocodile","american_alligator","green_anaconda","red_ear_slider","polar_bear"]:
  var body:=builder.create_animal_visual(stage,1.,key)
  var player:AnimationPlayer=body.get_meta("animation_player")
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  var pieces:Array=body.get_meta("motion_model").find_children("*","MeshInstance3D",true,false)
  var clips:=["idle","walk","run","eat","drink","rest","forage","wade","water_forage","swim","dive"]
  if forest or cats:clips=["idle","walk","run","eat","rest","drink","alert","social","forage"]
  if key in ["green_anaconda","red_ear_slider","polar_bear"]:clips.append_array(["bask","bottom_walk","alert","social"])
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
   var chain_error:=0.
   var snake:Skeleton3D=body.find_children("*","Skeleton3D",true,false)[0] if key=="green_anaconda" else null
   var samples:=64 if (forest or cats or key=="polar_bear") and clip in ["walk","run"] else 16
   for i in samples:
    player.seek(i*player.current_animation_length/samples,true)
    await RenderingServer.frame_post_draw
    if snake!=null:
     for j in 32:
      var first:=snake.find_bone("vertebra"+str(j))
      var second:=snake.find_bone("vertebra"+str(j+1))
      if first<0 or second<0:
       chain_error=INF
       break
      var segment:=snake.get_bone_global_pose(first).origin.distance_to(snake.get_bone_global_pose(second).origin)
      var rest:=snake.get_bone_global_rest(first).origin.distance_to(snake.get_bone_global_rest(second).origin)
      chain_error=maxf(chain_error,absf(segment/rest-1.))
    var sole:=INF
    for part:MeshInstance3D in pieces:
     var baked:=part.bake_mesh_from_current_skeleton_pose()
     var box:AABB=part.global_transform*baked.get_aabb()
     poses[box]=true
     sole=minf(sole,box.position.y)
    low=minf(low,sole)
    high=maxf(high,sole)
   var wet:bool=key!="flamingo" and clip in ["swim","dive","water_forage"]
   var ok:bool=chain_error<.05 and poses.size()>1 and (wet or (low>-.004 and high<.004))
   if not ok:failures+=1
   print("PASS " if ok else "FAIL ",key," ",clip," ",low," ",high," chain error ",chain_error)
  body.free()
 for child in [builder.camera,builder.sun,builder.bowl,builder.starter_gate]:child.free()
 builder.free()
 quit(int(failures>0))
