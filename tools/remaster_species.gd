extends SceneTree
## Capture native Compatibility skinning at equal phases of each actual clip.
## Example: godot -s tools/remaster_species.gd -- /tmp/residents
const Species = preload("res://ParkSpecies.gd")
const SAMPLES = 12

func _initialize():
	call_deferred("run")

func run():
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty():
		quit(2)
		return
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(384,240)
	var habitat := preload("res://Habitat.gd").new()
	var stage := Node3D.new()
	root.add_child(stage)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("617c76")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_energy = .7
	env.environment.ambient_light_color = Color("e5eee6")
	stage.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45,30,0)
	sun.light_energy = .98
	stage.add_child(sun)
	var cam := Camera3D.new()
	stage.add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.current = true
	var report := FileAccess.open(out.path_join("clips.csv"),FileAccess.WRITE)
	report.store_csv_line(["species","clip","source","duration_s","frames","visual_review"])
	var dorsal:bool="--dorsal" in OS.get_cmdline_user_args()
	var side:bool="--side" in OS.get_cmdline_user_args()
	var ground_view:bool="--floor" in OS.get_cmdline_user_args()
	var penguin:bool="--penguin" in OS.get_cmdline_user_args()
	var waterfowl:bool="--waterfowl" in OS.get_cmdline_user_args()
	var feeding:bool="--feeding" in OS.get_cmdline_user_args()
	var flight:bool="--flight" in OS.get_cmdline_user_args()
	var grounded:bool="--grounded" in OS.get_cmdline_user_args()
	if grounded:
		sun.light_energy=.66
		env.environment.ambient_light_energy=.36
	if ground_view or grounded:
		var floor_plane:=MeshInstance3D.new()
		var surface:=PlaneMesh.new()
		surface.size=Vector2(80,80)
		floor_plane.mesh=surface
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color("8b9d80")
		floor_plane.material_override=mat
		stage.add_child(floor_plane)
		sun.shadow_enabled=true
	var keys := Species.DATA.keys()
	if OS.get_cmdline_user_args().size()>1:
		keys.assign(OS.get_cmdline_user_args().slice(2 if penguin or waterfowl or feeding or flight or ground_view or grounded or side or dorsal else 1))
	for key in keys:
		var body := habitat.create_animal_visual(stage,1,key)
		var player: AnimationPlayer = body.get_meta("animation_player")
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var height := float(body.get_meta("focus_height",.48))
		var length: float = Species.DATA[key].length
		cam.size = maxf(length*.95,height*3.1) * (1.25 if key=="dyeing_dart_frog" else 1.)
		if grounded:
			height={"lion":.88,"giraffe":2.24,"zebra":1.05}.get(key,height)
			cam.size={"lion":3.2,"giraffe":5.25,"zebra":2.75}.get(key,cam.size)
		var focus := Vector3.UP*height
		cam.position = focus+Vector3(.43,.26,1)*maxf(4,length*2)
		if side:
			cam.position=focus+Vector3(1,.1,.17)*maxf(4,length*2)
			cam.size=length*.87
		if dorsal:
			cam.position=focus+Vector3(.2,1,.29)*maxf(4,length*2)
			cam.size=length*1.12
		cam.look_at(focus)
		var clips := ["idle","walk","eat","rest"]
		if Species.MARINE.has(key):
			clips = ["idle","swim","water_forage","drift"]
		if flight:
			clips=["perch","takeoff","flap","glide","land","court","nest"]
			cam.position=focus+Vector3(.92,.42,.55)*maxf(4,length*2)
			cam.look_at(focus)
			cam.size=maxf(length*1.25,Species.FLIGHT[key][0]*1.25)
		if waterfowl:
			clips=["swim","wade","water_forage","bask"]
		if penguin:clips=["p31_preen","p31_display","p31_shake","dive"]
		if feeding:clips=["drink","forage","nest"]
		if grounded:clips.append("run")
		if ground_view:clips=["rest"]
		for clip in clips:
			if not player.has_animation(clip):
				push_error(str(key," missing ",clip))
				quit(3)
				return
			player.play(clip,0)
			player.advance(0)
			var duration := player.current_animation_length
			for i in SAMPLES:
				player.seek(duration*i/SAMPLES,true)
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				if img.save_png(out.path_join("%s_%s_%02d.png"%[key,clip,i]))!=OK:
					quit(4)
					return
			report.store_csv_line([key,clip,str(body.get_meta("motion_sources").get(clip,"")),str(duration),str(SAMPLES),"pending"])
		report.flush()
		print("captured ",key)
		body.queue_free()
		await process_frame
	# This factory never enters the tree, so _ready never parents these nodes.
	for child in [habitat.camera,habitat.sun,habitat.bowl,habitat.starter_gate]:
		child.free()
	habitat.free()
	quit()
