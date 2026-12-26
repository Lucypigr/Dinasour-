extends SceneTree
## Evaluate rendered low points, including skinned feet, with an isolated stage.
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var habitat := preload("res://Habitat.gd").new()
	root.size=Vector2i(160,90)
	root.add_child(habitat)
	var body:Node3D = habitat.animals[0]
	var player:AnimationPlayer = body.get_meta("animation_player")
	var model:Node3D = body.get_meta("motion_model")
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for clip in ["idle","walk","eat","rest","run"]:
		var values: Array[float] = []
		player.play(clip,0)
		player.advance(0)
		for i in 24:
			player.seek(i*player.current_animation_length/24,true)
			await RenderingServer.frame_post_draw
			var low := INF
			for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
				var baked = part.bake_mesh_from_current_skeleton_pose() if part.skin else part.mesh
				var space := body.global_transform.affine_inverse()*part.global_transform
				for s in baked.get_surface_count():
					for point in baked.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
						low = minf(low,(space*point).y)
			values.append(snappedf(low,.0001))
		print(clip," min=",values.min()," max=",values.max()," samples=",values)
	quit()
