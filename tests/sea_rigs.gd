extends "res://tests/marine_suite.gd"

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 await fresh("user://rigs.cfg")
 var stage:=Node3D.new()
 root.add_child(stage)
 for key in S.PHASE245:
  var body:Node3D=p.create_animal_visual(stage,1,key)
  var player:AnimationPlayer=body.get_meta("animation_player")
  var native:=true
  var smooth:=true
  for clip in M.MARINE_CLIPS:
   if not player.has_animation(clip) or body.get_meta("motion_sources").get(clip)!="authored/native":
    native=false
    continue
   var anim:=player.get_animation(clip)
   var motion:=false
   var pulses:=false
   for t in anim.get_track_count():
    if anim.track_get_key_count(t)<2:continue
    var first:Variant=anim.track_get_key_value(t,0)
    var last:Variant=anim.track_get_key_value(t,anim.track_get_key_count(t)-1)
    if not is_equal_approx_variant(first,last):smooth=false
    for frame in anim.track_get_key_count(t):
     if not is_equal_approx_variant(first,anim.track_get_key_value(t,frame)):
      motion=true
      if anim.track_get_type(t)==Animation.TYPE_SCALE_3D:pulses=true
      break
   if not motion:native=false
   if key in ["moon_jelly","giant_pacific_octopus"] and not pulses:native=false
  check(native,key+" animated native water tracks with required deformation")
  check(smooth,key+" matching loop keys")
  body.free()
 stage.free()
 p.queue_free()
 await process_frame
 quit(int(fails>0))

func is_equal_approx_variant(a:Variant,b:Variant)->bool:
 if a is Quaternion:return absf(a.dot(b))>.9999
 return a.distance_to(b)<.0001
