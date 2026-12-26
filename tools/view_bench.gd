extends SceneTree
func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	root.size=Vector2i(844,390)
	var slot=preload("res://ParkSaveSlots.gd")
	var id=slot.import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
	for mode in ["preview","new","save"]:
		change_scene_to_file("res://ParkTitle.tscn")
		await scene_changed
		for i in 4:await RenderingServer.frame_post_draw
		var start=Time.get_ticks_msec()
		var last=start
		var worst=0
		var frames=0
		if mode=="preview":current_scene.encyclopedia()
		else:current_scene.launch({"path":slot.path(id) if mode=="save" else "user://bench.cfg","mode":"career","name":"測試"})
		while true:
			await RenderingServer.frame_post_draw
			var now=Time.get_ticks_msec()
			if current_scene and current_scene.get_meta("loading",false):
				print("STAGE ",current_scene.loading_cover.status.text," ",now-last)
			worst=maxi(worst,now-last)
			last=now
			frames+=1
			if current_scene and current_scene.name in ["Park","Library"] and not current_scene.get_meta("loading",false):break
		print("BENCH ",mode," elapsed ",last-start," max ",worst," frames ",frames)
		if mode=="preview":
			var g=current_scene.guide
			for key in ["tiger","fox","tiger","fox"]:
				start=Time.get_ticks_usec()
				g.select_dino(key)
				var cost=Time.get_ticks_usec()-start
				await RenderingServer.frame_post_draw
				print("BENCH ",key," setup_us ",cost," presented_us ",Time.get_ticks_usec()-start)
	quit()
