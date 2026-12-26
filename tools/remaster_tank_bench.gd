extends "res://tools/remaster_water.gd"
## Fixed orthographic camera and identical stock on both revisions.
func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	root.size=Vector2i(844,390)
	seed(470)
	var start:=Time.get_ticks_usec()
	await scene()
	var gate:=build_enclosure()
	setup_tank("whale_shark",gate)
	p.construction_view.rebuild()
	for key in ["whale_shark","reef_manta"]:
		p.market.select_species(key)
		p.market.target=gate
		if not p.market.buy():
			push_error(str(key," ",p.market.status))
			quit(4)
			return
	p.set_view(false)
	p.ui.show()
	p.refresh()
	var center:Vector3=p.construction.cell_world(Vector2i(12,8))+Vector3.UP*2.5
	p.camera.size=22.
	p.camera.position=center+Vector3(3,20,-13)
	p.camera.look_at(center)
	var follow:bool="follow" in OS.get_cmdline_user_args()
	if follow:
		p.selected=p.animals.size()-1
		p.set_view(true)
		p.refresh()
	await RenderingServer.frame_post_draw
	var load_ms:float=(Time.get_ticks_usec()-start)*.001
	p.set_speed(1)
	if "profile" in OS.get_cmdline_user_args():
		for i in 70:
			p.simulate(1./30.)
			p.animation_budgeter.update(p,1./30.)
			p.track_subject(1./30.)
		p.set_speed(0)
		await profile()
		p.queue_free()
		await process_frame
		quit(int(fails>0))
		return
	if "film" in OS.get_cmdline_user_args():
		p.set_process(true)
		for frame in 90:
			await RenderingServer.frame_post_draw
			if frame%15==0:print("follow ",frame," ",p.animals[-1].position," ",p.animals[-2].position," ",p.camera_control.orbit)
			if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"%03d.png"%frame)!=OK:quit(5);return
		p.set_process(false)
		p.queue_free()
		await process_frame
		quit(int(fails>0))
		return
	if "angles" in OS.get_cmdline_user_args():
		for i in 70:
			p.simulate(1./30.)
			p.animation_budgeter.update(p,1./30.)
		p.set_speed(0)
		p.camera_control.manual_orbit=true
		for n in 16:
			p.camera_control.orbit=n*TAU/16.
			p.track_subject()
			for frame in 2:await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"%02d.png"%n)!=OK:quit(5);return
		p.queue_free()
		await process_frame
		quit(int(fails>0))
		return
	var frames:Array[float]=[]
	var ticks:Array[float]=[]
	var draws:Array[float]=[]
	var prev:=Time.get_ticks_usec()
	for i in 70:
		var t:=Time.get_ticks_usec()
		p.simulate(1./30.)
		var sim:float=(Time.get_ticks_usec()-t)*.001
		p.animation_budgeter.update(p,1./30.)
		if follow:p.track_subject(1./30.)
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>=10:
			frames.append((now-prev)*.001)
			ticks.append(sim)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		prev=now
	frames.sort()
	ticks.sort()
	draws.sort()
	print("TANK ",JSON.stringify({"fps":60000./frames.reduce(func(a,b):return a+b),"p95_ms":frames[56],
		"sim_p95_ms":ticks[56],"static_bytes":OS.get_static_memory_usage(),"draws_median":draws[29],
		"first_frame_ms":load_ms,"animals":p.animals.size(),"guests":p.visitors.size(),"frames":frames.size()}))
	if root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])!=OK:quit(5);return
	p.queue_free()
	await process_frame
	quit(int(fails>0))

# Cost isolation only. These are not acceptance runs.
func profile():
	var layers:Dictionary={}
	for node in p.find_children("*","GeometryInstance3D",true,false):
		if not node.is_visible_in_tree():continue
		var branch:Node=node
		while branch.get_parent()!=p:branch=branch.get_parent()
		var layer:String=branch.name
		if p.aquarium.is_ancestor_of(node):layer="tank"
		elif branch is Node3D and p.animals.has(branch):layer="animals"
		elif branch==p.ui:layer="UI"
		if not layers.has(layer):layers[layer]=[]
		layers[layer].append(node)
	for layer in layers:
		print("LAYER ",layer," ",layers[layer].size()," ",layers[layer][0].get_path())
	var shadows:bool=p.sun.shadow_enabled
	var runs:Array=["full","shadows","tank","animals","UI"]
	for key in layers:
		if not runs.has(key) and layers[key].size()>5:runs.append(key)
	runs.append("repeat")
	for mode in runs:
		if mode=="shadows":p.sun.shadow_enabled=false
		elif mode=="UI":p.ui.hide()
		else:
			for piece in layers.get(mode,[]):piece.hide()
		var times:Array[float]=[]
		var previous:=Time.get_ticks_usec()
		for i in 13:
			await RenderingServer.frame_post_draw
			var now:=Time.get_ticks_usec()
			if i>=3:times.append((now-previous)*.001)
			previous=now
		times.sort()
		print("PROFILE ",mode," median ms ",times[5]," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		if mode=="shadows":p.sun.shadow_enabled=shadows
		elif mode=="UI":p.ui.show()
		else:
			for piece in layers.get(mode,[]):piece.show()
