extends SceneTree
const Architecture=preload("res://ParkArchitecture.gd")
func _initialize():call_deferred("run")
func run():
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	var out:=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	var icons:bool="--icons" in OS.get_cmdline_user_args()
	var sheet:=Image.create_empty(512,512,false,Image.FORMAT_RGBA8)
	root.size=Vector2i(384,384) if icons else Vector2i(440,374)
	root.transparent_bg=icons
	var scene:=Node3D.new()
	root.add_child(scene)
	var camera:=Camera3D.new()
	scene.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=3.42
	camera.position=Vector3(2.7,3.36,5.4)
	camera.look_at(Vector3.UP*.86)
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-24,0)
	sun.light_energy=1.04
	sun.shadow_enabled=true
	scene.add_child(sun)
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("ecf7ff")
	env.ambient_light_energy=.47
	camera.environment=env
	var ground:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(50,50)
	ground.mesh=plane
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color("849468")
	ground.material_override=mat
	scene.add_child(ground)
	ground.visible=not icons
	var sign_font:=FontFile.new()
	sign_font.data=Marshalls.base64_to_raw(preload("res://ParkFont.gd").DATA).decompress(preload("res://ParkFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var extra:=FontFile.new()
	extra.data=Marshalls.base64_to_raw(preload("res://ParkExtraFont.gd").DATA).decompress(preload("res://ParkExtraFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	sign_font.fallbacks=[extra]
	for key in Architecture.LABELS:
		var n:=Architecture.draw(scene,scene,key,Vector3.ZERO,Vector3(2,1,2),0.,sign_font)
		for j in 3:await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		if icons:
			var i:int=Architecture.LABELS.keys().find(key)
			frame.convert(Image.FORMAT_RGBA8)
			frame.fix_alpha_edges()
			frame.resize(128,128,Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(frame,Rect2i(0,0,128,128),Vector2i(i%4,i>>2)*128)
		elif frame.save_png(out.path_join(key+".png"))!=OK:
			quit(1)
			return
		print("FRAME ",key," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		n.free()
	if icons and sheet.save_png(out.path_join("station_atlas.png"))!=OK:
		quit(1)
		return
	quit()
