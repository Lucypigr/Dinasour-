extends "res://tests/aviary_suite.gd"

func _initialize():
 call_deferred("preview")

func preview():
 var out:=OS.get_environment("POND_VISUAL_DIR")
 if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty() or out.is_empty():
  quit(2)
  return
 DirAccess.make_dir_recursive_absolute(out)
 await fresh("user://birds-gallery.cfg")
 root.size=Vector2i(390,844)
 p.guide.open_encyclopedia("indian_peafowl")
 var keys:=["indian_peafowl","bald_eagle","snowy_owl","barn_owl","capybara","moon_jelly","giraffe","trex"]
 for key in keys:
  p.guide.select_dino(key)
  var clip:String={"indian_peafowl":"court","bald_eagle":"glide"}.get(key,"idle")
  p.guide.play_clip(clip)
  var player:AnimationPlayer=p.guide.gallery_model.get_meta("animation_player")
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  player.advance(.4)
  player.seek(player.current_animation_length*(.75 if clip=="idle" else .5),true)
  for size in [Vector2i(390,844),Vector2i(844,390)]:
   root.size=size
   for n in 5:await RenderingServer.frame_post_draw
   check(root.get_texture().get_image().save_png(out.path_join(key+str(size.x)+".png"))==OK,key+str(size))
 p.guide.close_gallery()
 p.queue_free()
 await process_frame
 quit(int(failures>0))
