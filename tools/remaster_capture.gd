extends SceneTree
## Use isolated XDG_DATA_HOME. Pass output directory after --.
const Slots = preload("res://ParkSaveSlots.gd")
var out: String

func _initialize():
	call_deferred("run")

func capture(tag: String):
	for i in 4:
		await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.save_png(out.path_join(tag+".png")) != OK:
		quit(1)

func run():
	if DisplayServer.get_name()=="headless" or OS.get_cmdline_user_args().is_empty() or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	seed(3333)
	root.size = Vector2i(844,390)
	var title = load("res://ParkTitle.tscn").instantiate()
	root.add_child(title)
	await capture("title")
	root.size = Vector2i(390,844)
	await capture("portrait")
	title.queue_free()
	await process_frame
	root.size = Vector2i(844,390)
	var id := Slots.import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
	if id.is_empty():
		quit(3)
		return
	seed(3333)
	var start := Time.get_ticks_usec()
	var p = load("res://Park.tscn").instantiate()
	p.save_path = Slots.path(id)
	root.add_child(p)
	p.guide.dismiss()
	p.performance_mode.set_process(false)
	p.set_speed(0)
	p.set_view(false)
	p.camera_control.overview_size = 32.0
	p.camera_control.apply_overview()
	await RenderingServer.frame_post_draw
	print("first park frame ms ",(Time.get_ticks_usec()-start)*.001)
	if "hud" in OS.get_cmdline_user_args():
		var success:bool=await capture_hud(p)
		quit(0 if success else 4)
		return
	await capture("park")
	p.set_view(true)
	await capture("resident")
	p.set_view(false)
	p.set_process(false)
	var frames: Array[float] = []
	var ticks: Array[float] = []
	var previous := Time.get_ticks_usec()
	for i in 70:
		var t := Time.get_ticks_usec()
		p.simulate(1.0/30)
		var sim := (Time.get_ticks_usec()-t)*.001
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		if i>=10:
			frames.append((now-previous)*.001)
			ticks.append(sim)
		previous = now
	frames.sort()
	ticks.sort()
	print(JSON.stringify({"fps":60000.0/frames.reduce(func(a,b):return a+b),"frame_p95_ms":frames[56],"sim_p95_ms":ticks[56],"static_bytes":OS.get_static_memory_usage(),"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"animals":p.animals.size(),"guests":p.visitors.size()}))
	# Additional lighting fixtures run after performance sampling.
	p.climate.enabled=true
	p.set_view(false)
	p.camera_control.center=Vector3.ZERO
	p.camera_control.overview_size=13
	p.camera_control.apply_overview()
	for sample in [["day",40.0,"clear"],["night",96.0,"clear"],["rain",43.0,"rain"]]:
		p.economy.day_time=sample[1]
		p.climate.fill()
		p.climate.schedule[0].kind=sample[2]
		p.climate.schedule[0].duration=1.0
		p.climate.kind=sample[2]
		p.climate.step(8.0)
		p.climate.visuals(.25)
		p.refresh()
		print(sample[0]," active=",p.climate.active()," kind=",p.climate.kind," light=",p.climate.light_factor)
		await capture(sample[0])
	quit()


func capture_hud(park:Node)->bool:
	for size in [Vector2i(320,640),Vector2i(390,844),Vector2i(844,390)]:
		root.size=size
		for level in [0,2]:
			park.ux.set_scale(level)
			for i in 6:
				await process_frame
			await capture("grid-%d-%d"%[size.x,level])
	root.size=Vector2i(390,844)
	park.ux.set_scale(0)
	await capture("idle")
	for menu in ["animal","manage"]:
		var button:Button=park.ux.category_buttons[menu]
		for down in [true,false]:
			var tap:=InputEventScreenTouch.new()
			tap.index=0
			tap.position=button.get_global_rect().get_center()
			tap.pressed=down
			Input.parse_input_event(tap)
			await process_frame
		await capture(menu)
		if park.ux.category!=menu:
			push_error("Touch did not open "+menu)
			return false
	return true
