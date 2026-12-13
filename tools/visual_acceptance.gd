extends SceneTree
## Run on actual Compatibility renderer, not --headless. Captures genuine game frames.
var park:Node
var output:String
var baseline:=false
var report:Array=[]
var failures:=0

func _initialize():call_deferred("run")

func frame(name:String,extent:Vector2i,focus:Vector3,zoom:float,heading:float=1.3,hide_ui:=false):
	root.size=extent
	park.camera_control.center=focus
	park.camera_control.overview_size=zoom
	park.camera_control.heading=heading
	park.set_view(false)
	park.ui.visible=not hide_ui
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image==null or image.is_empty():
		push_error("No rendered frame: "+name)
		failures+=1
		return
	var path:=output.path_join(name+".png")
	if image.save_png(path)!=OK:failures+=1
	var row={"name":name,"width":image.get_width(),"height":image.get_height(),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"objects":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),"nodes":get_node_count(),"video_mem":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"static_memory":OS.get_static_memory_usage(),"fps":Engine.get_frames_per_second()}
	report.append(row)
	print("FRAME ",JSON.stringify(row))

func run():
	if DisplayServer.get_name()=="headless":
		push_error("Visual acceptance needs a real display")
		quit(1);return
	output=OS.get_environment("POND_VISUAL_DIR")
	if output.is_empty():output="/tmp/pond-visual"
	DirAccess.make_dir_recursive_absolute(output)
	baseline=OS.get_environment("POND_BASELINE")=="1"
	park=load("res://Park.tscn").instantiate()
	park.save_path="user://visual-art-fixture.cfg"
	DirAccess.remove_absolute(park.save_path)
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	park.cash=100000
	park.sandbox=true
	park.guide.dismiss()
	var landscape_size:=Vector2i(1280,720)
	var gate:Vector3=Vector3(-11,0,4.2) if baseline else Vector3(-52,0,4.2)
	await frame("01-gate",landscape_size,gate+Vector3(-1,0,0),14,2.5,true)
	await frame("02-arrival-plaza",landscape_size,gate+Vector3(-7,0,0),27,2.7,true)
	await frame("03-park-overview",landscape_size,Vector3(-21 if not baseline else 0,0,4.2),58,1.3,true)
	await frame("04-exterior-forest",landscape_size,Vector3(-58,0,-27),42,1.3,true)
	await frame("05-capybara-habitat",landscape_size,Vector3(0,0,0),12,1.3,true)
	# Actual sandbox market builds, not detached mock geometry.
	var habitats:Array=[]
	for key in ["fox","giant_panda"]:
		park.market.open()
		park.market.select_species(key)
		if not park.market.quick_build() or not park.market.buy():
			push_error("Failed visual fixture habitat "+key)
			failures+=1
		else:
			habitats.append(park.animals[-1].position)
		park.market.close()
	if habitats.size()==2:
		await frame("06-fox-habitat",landscape_size,habitats[0],16,1.3,true)
		await frame("07-panda-habitat",landscape_size,habitats[1],16,1.3,true)
	park.research.build("lab")
	park.research.build("hatchery")
	park.crisis.build_clinic()
	await frame("08-research-and-hatchery",landscape_size,Vector3(11,0,-2.4),13,1.3,true)
	await frame("09-veterinary-centre",landscape_size,Vector3(-9.4,0,-1.9),9,1.3,true)
	park.ux.open_category("build")
	await frame("10-mobile-portrait-build",Vector2i(390,844),Vector3(3,0,2),18,1.3)
	await frame("11-mobile-landscape-build",Vector2i(844,390),Vector3(3,0,2),16,1.3)
	park.exit_construction()
	park.market.open()
	await frame("12-market",Vector2i(844,390),Vector3.ZERO,16,1.3)
	park.market.close()
	park.finance.open()
	await frame("13-finance",Vector2i(390,844),Vector3.ZERO,16,1.3)
	park.finance.close()
	root.size=landscape_size
	park.ui.hide()
	park.subject=0
	park.set_view(true)
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img==null or img.is_empty() or img.save_png(output.path_join("14-animal-observation.png"))!=OK:failures+=1
	var f:=FileAccess.open(output.path_join("metrics.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"  "))
	f.close()
	print("VISUAL FRAMES ",report.size()+1," failures ",failures)
	park.queue_free()
	await process_frame
	quit(failures)
