extends "res://tests/marine_suite.gd"
## Matched shore, wetland and tunnel views. Build only through the normal model.
var out:String

func scene():
	await fresh("user://water-"+str(Time.get_ticks_usec())+".cfg",false)
	p.guide.dismiss()
	p.set_view(false)
	p.performance_mode.set_process(false)
	p.cash=1000000
	p.sandbox=true
	p.ui.hide()

func view(tag:String,center:=Vector3.ZERO,span:=0.,offset:=Vector3(2,6,8)):
	if span>0:
		p.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		p.camera.size=span
		p.camera.position=center+offset
		p.camera.look_at(center)
	for i in 4:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(tag+".png"))!=OK:quit(3)
	print(tag," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func weather(clock_time:float,kind:String):
	p.climate.enabled=true
	p.economy.day_time=clock_time
	p.climate.fill()
	p.climate.schedule[0].kind=kind
	p.climate.schedule[0].duration=1.
	p.climate.kind=kind
	p.climate.step(8.)
	p.climate.visuals(.25)
	p.refresh()

func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,480)
	seed(470)
	await scene()
	weather(40.,"clear")
	await view("pond",p.pool,3.25)
	await view("bank",p.pool,2.45,Vector3(-2,2.1,6))
	weather(43.,"rain")
	await view("rain",p.pool,3.25)
	if "film" in OS.get_cmdline_user_args():
		p.set_speed(1)
		for i in 36:
			p.simulate(1./24.)
			p.climate.visuals(1./24.)
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(out.path_join("%03d.png"%i))!=OK:quit(4);return
		p.queue_free()
		await process_frame
		quit()
		return
	weather(96.,"clear")
	await view("evening",p.pool,3.25)
	await scene()
	build_enclosure()
	var c:=Vector2i(9,5)
	check(p.wetland.edit(c,"shallow",true),"wetland")
	for i in 2:check(p.wetland.edit(c,"deep"),"pool depth")
	p.construction_view.rebuild()
	await view("marsh",p.construction.cell_world(c),6.37)
	await scene()
	var gate:=build_enclosure()
	var a:Node=p.aquarium
	check(a.preset(gate,"reef"),"reef")
	var top:=Vector2i(8,2)
	check(a.edit(top,"deepen"),"connect reef")
	for pair in [[Vector2i(7,2),"circulation"],[Vector2i(9,2),"temperature"],[Vector2i(10,4),"coral"],[Vector2i(10,5),"seagrass"],[Vector2i(10,6),"cave"]]:
		check(a.place(pair[0],pair[1]),pair[1])
	for z in range(2,14):check(a.tunnel_edit(Vector2i(8,z),"entrance" if z in [2,13] else "straight"),"tunnel "+str(z))
	p.construction_view.rebuild()
	p.market.select_species("blue_tang")
	p.market.target=gate
	check(p.market.buy(),"blue tang")
	var target:Vector3=p.construction.cell_world(Vector2i(10,6))
	await view("reef",target+Vector3.UP,14.,Vector3(2,6,-9))
	await view("entry",p.construction.cell_world(top)+Vector3.UP*1.45,5.4,Vector3(-3,3,-9))
	check(a.observe(Vector2i(8,8)),"underwater")
	await view("tunnel")
	p.queue_free()
	await process_frame
	quit(1 if fails else 0)
