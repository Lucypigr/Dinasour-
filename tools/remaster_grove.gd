extends SceneTree
## Fixed view of the production foliage shaders, one frame per simulation tick.
## godot --fixed-fps 24 --audio-driver Dummy -s tools/remaster_grove.gd -- /tmp/leaves
func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,450)
	var light:=DirectionalLight3D.new()
	light.rotation_degrees=Vector3(-43,-36,0)
	root.add_child(light)
	var cam:=Camera3D.new()
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=7.2
	root.add_child(cam)
	cam.position=Vector3(0,3.0,10)
	cam.look_at(Vector3(0,2.95,0))
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("dee5d2")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.47
	cam.environment=env
	var species:=["tree_oak","tree_pineTallB","tree_oak_fall","plant_bushDetailed"]
	for i in species.size():
		var obj:=MeshInstance3D.new()
		obj.mesh=preload("res://ParkFormalArt.gd").mesh("world/"+species[i])
		obj.position=Vector3((i-1)*4.35,0,0) if i<3 else Vector3(-2.2,0,1.5)
		if i==3:obj.scale=Vector3.ONE*.52
		root.add_child(obj)
	for i in 76:
		await RenderingServer.frame_post_draw
		if i<4:continue
		if root.get_texture().get_image().save_png(out.path_join("%03d.png"%(i-4)))!=OK:
			quit(1)
			return
	quit()
