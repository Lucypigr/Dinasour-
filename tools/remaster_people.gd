extends SceneTree
## Isolated portraits use the same staff and guest constructors as the park.
var p:Node
var out:String
var start_us:int
func _initialize():call_deferred("run")

func shot(name:String,center:Vector3,width:float,offset:Vector3):
	var cam:Camera3D=p.camera
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=width
	cam.position=center+offset
	cam.look_at(center)
	for i in 4:await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png(out.path_join(name+".png"))!=OK:quit(3)
	print(name," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,480)
	seed(441)
	start_us=Time.get_ticks_usec()
	p=load("res://Park.tscn").instantiate()
	p.save_path="user://portrait-%s.cfg"%Time.get_ticks_usec()
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	p.ui.hide()
	p.set_view(false)
	p.set_process(false)
	p.performance_mode.set_process(false)
	var d:RefCounted=p.construction
	if "crowd" in OS.get_cmdline_user_args():
		await crowd(d)
		return
	if "walk" in OS.get_cmdline_user_args():
		await walk(d)
		return
	var start:=Vector2i(7,6)
	var end:=start+Vector2i(8,0)
	var plan:Dictionary=d.path_preview(start,end,"concrete","modern")
	if not d.commit(plan,1000):quit(4);return
	p.construction_view.rebuild()
	var mid:Vector3=d.walk_world(start+Vector2i(4,0))
	var front:=Vector3(.65,2.,-8)
	var center:=mid+Vector3.UP*.82
	for i in 4:
		var w:Dictionary=p.staff.new_worker(300+i,p.staff.ROLES.keys()[i])
		w.node.position=mid+Vector3.RIGHT*(1.5-i)*1.12
		w.node.rotation.y=PI/2 if not w.node.has_node("LegL") else 0.
		p.staff.workers.append(w)
	await shot("staff",center,2.58,front)
	await shot("staff_side",center,2.58,Vector3(5,2,-6))
	for w in p.staff.workers:w.node.hide()
	var group:=[]
	for i in 6:
		var g:Dictionary=p.guests.spawn(false)
		g.type=i
		p.guests.apply_style(g)
		g.node.position=mid+Vector3.RIGHT*(2.5-i)*1.05
		group.append(g)
	await shot("guests",center,3.38,front)
	await shot("back",center,3.38,Vector3(-2,3,8))
	for g in group:
		p.guests.pose(g,.14,true,Vector3.RIGHT)
	await shot("stride",center,3.38,front)
	var lod=preload("res://ParkCrowdLOD.gd").new()
	for g in group:lod.set_far(g.node,str(g.type),true)
	await shot("proxy",center,3.38,front)
	for g in group:lod.set_far(g.node,str(g.type),false)
	for g in group:g.node.hide()
	var guest:Dictionary=group[4]
	guest.node.show()
	guest.node.position=mid
	guest.node.rotation.y=0.
	p.guests.pose(guest,0.,false)
	await shot("camera",center,2.17,Vector3(3,1,-7))
	p.queue_free()
	await process_frame
	quit()

func walk(d:RefCounted):
	var start:=Vector2i(-8,1)
	var end:=Vector2i(-8,11)
	var approach:Dictionary=p.advanced_build.road_plan(start,end,"corner","boardwalk",1.5)
	p.sandbox=true
	p.cash=10000
	if not p.advanced_build.apply(approach):quit(5);return
	p.guests.rebuild_network()
	var g:Dictionary=p.guests.spawn(false)
	g.id=1
	g.type=4
	p.guests.apply_style(g)
	g.node.position=d.walk_world(start)
	if not p.guests.goal(g,end,"roam"):quit(6);return
	var w:Dictionary=p.staff.new_worker(800,"keeper")
	p.staff.workers.append(w)
	w.node.position=d.walk_world(start)
	if not p.staff.start_path(w,end,"to_rest"):quit(7);return
	root.size=Vector2i(720,360)
	var eye:=Vector3(8,1.37,2)
	var center:Vector3=d.walk_world(start)+Vector3.UP*.92
	await shot("start",center,2.55,eye)
	for i in 56:
		p.guests.walk_route(g,1./12.)
		p.staff.walk(w,1./12.)
		center=(g.node.position+w.node.position)*.5+Vector3.UP*.92
		p.camera.position=center+eye
		await RenderingServer.frame_post_draw
		if i>=24 and root.get_texture().get_image().save_png(out.path_join("%03d.png"%(i-24)))!=OK:quit(8);return
	print("guest ",g.node.position," staff ",w.node.position)
	p.queue_free()
	await process_frame
	quit()

func crowd(d:RefCounted):
	root.size=Vector2i(844,390)
	var first:=Vector2i(-8,1)
	var end:=Vector2i(-8,13)
	var approach:Dictionary=p.advanced_build.road_plan(first,end,"corner","boardwalk",1.5)
	p.sandbox=true
	p.cash=10000
	if not p.advanced_build.apply(approach):quit(5);return
	p.guests.rebuild_network()
	for i in 24:
		var g:Dictionary=p.guests.spawn(false)
		g.node.position=d.walk_world(first+Vector2i(0,i/4))+Vector3(float(i%4)*.24-.36,0,0)
		if not p.guests.goal(g,end,"roam"):quit(6);return
	for i in 4:
		var w:Dictionary=p.staff.new_worker(700+i,p.staff.ROLES.keys()[i])
		p.staff.workers.append(w)
		w.node.position=d.walk_world(first+Vector2i(0,6+i))
		if not p.staff.start_path(w,end,"to_rest"):quit(7);return
	p.camera_control.center=d.walk_world(first+Vector2i(0,6))
	p.camera_control.overview_size=32.
	p.camera_control.apply_overview()
	var lod=preload("res://ParkCrowdLOD.gd").new()
	lod.update(p)
	await RenderingServer.frame_post_draw
	var first_ms:=(Time.get_ticks_usec()-start_us)*.001
	var times:Array[float]=[]
	var simulation:Array[float]=[]
	var last:=Time.get_ticks_usec()
	for i in 50:
		var tick:=Time.get_ticks_usec()
		for g in p.visitors:p.guests.walk_route(g,1./30)
		for w in p.staff.workers:p.staff.walk(w,1./30)
		if i%5==0:lod.update(p)
		var cpu:=(Time.get_ticks_usec()-tick)*.001
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		if i>=10:
			times.append((now-last)*.001)
			simulation.append(cpu)
		last=now
	times.sort()
	simulation.sort()
	print(JSON.stringify({"fps":40000./times.reduce(func(a,b):return a+b),"p95":times[37],"simulation_ms_p95":simulation[37],"draws":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"static_bytes":OS.get_static_memory_usage(),"first_ms":first_ms,"guests":p.visitors.size(),"staff":p.staff.workers.size(),"far":lod.far_count,"camera":p.camera.size}))
	if root.get_texture().get_image().save_png(out.path_join("crowd.png"))!=OK:quit(3);return
	p.queue_free()
	await process_frame
	quit()
