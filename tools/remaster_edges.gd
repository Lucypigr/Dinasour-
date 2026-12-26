extends SceneTree
## Render the actual park without overlays, using construction commands and fixed views.
const C=preload("res://ParkBuildCatalog.gd")
var park:Node
var out:String
func _initialize():
	call_deferred("run")

func shot(tag:String,target:Vector3,span:float):
	var cam:Camera3D=park.camera
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=span
	cam.global_position=target+Vector3(2,3.2,9)
	cam.look_at(target)
	for frame in 3:await RenderingServer.frame_post_draw
	var image:=root.get_texture().get_image()
	if image.save_png(out.path_join(tag+".png"))!=OK:
		quit(4)
	print(tag," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))

func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	out=OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(960,480)
	seed(447)
	park=load("res://Park.tscn").instantiate()
	park.save_path="user://fences-"+str(Time.get_ticks_usec())+".cfg"
	root.add_child(park)
	park.guide.dismiss()
	park.set_speed(0)
	park.ui.hide()
	park.set_view(false)
	park.set_process(false)
	park.performance_mode.set_process(false)
	var d:RefCounted=park.construction
	var view:Node=park.construction_view
	if "trails" in OS.get_cmdline_user_args():
		park.cash=10000
		park.sandbox=true
		for i in 6:
			var c:=Vector2i(8+2*i,14)
			var road:Dictionary=d.path_preview(c,c+Vector2i(1,0),C.ROADS.keys()[i],C.THEMES.keys()[i%3])
			if not d.commit(road,park.cash):push_error(str(road));quit(6);return
		var bend:Dictionary=d.path_preview(Vector2i(19,15),Vector2i(19,17),"staff","modern")
		if not d.commit(bend,park.cash):quit(7);return
		view.rebuild()
		var target:Vector3=d.vertex_world(Vector2i(14,14))+Vector3.BACK
		await shot("path",target-Vector3.RIGHT*6,6.9)
		await shot("staff",target+Vector3.RIGHT*7+Vector3.BACK,7.2)
		var b:Node=park.advanced_build
		if not b.apply(b.road_plan(Vector2i(-8,1),Vector2i(-8,7),"corner","boardwalk",1.5)):quit(9);return
		var bridge:Dictionary=b.road_plan(Vector2i(-8,7),Vector2i(-17,7),"bridge","boardwalk",1.5)
		if not b.apply(bridge):push_error(str(bridge.get("message")));quit(8);return
		var span:Vector3=d.cell_world(Vector2i(-13,7))+Vector3.UP*2.5+Vector3.RIGHT
		if "crossing" in OS.get_cmdline_user_args():
			root.size=Vector2i(720,360)
			await shot("span",span,11.3)
			var guest:Dictionary=park.guests.spawn(false)
			var finish:=Vector2i(-17,7)
			guest.node.position=d.walk_world(Vector2i(-8,7))
			if not park.guests.goal(guest,finish,"roam"):quit(10);return
			var peak:=0.
			for index in 80:
				park.guests.walk_route(guest,1./6.)
				peak=maxf(peak,guest.node.position.y)
				await RenderingServer.frame_post_draw
				if root.get_texture().get_image().save_png(out.path_join("%03d.png"%index))!=OK:quit(4);return
				if guest.path.is_empty():
					print("reached ",d.walk_cell(guest.node.position)," peak ",peak," frame ",index)
					break
			var ok:bool=guest.path.is_empty() and d.walk_cell(guest.node.position)==finish and peak>4.4
			park.queue_free()
			await process_frame
			quit(0 if ok else 11)
			return
		await shot("span",span,11.3)
		await shot("ramp",span-Vector3.RIGHT*5,5.7)
		park.queue_free()
		await process_frame
		quit()
		return
	var start:=Vector2i(8,10)
	var center:Vector3=d.vertex_world(start+Vector2i(6,0))+Vector3.UP*.92
	for i in 6:
		var v:=start+Vector2i(2*i,0)
		var plan:Dictionary=d.fence_preview(v,v+Vector2i(2,0),C.FENCES.keys()[i],C.THEMES.keys()[i%3])
		if not d.commit(plan,10000):push_error(str(plan));quit(3);return
	view.rebuild()
	await shot("light",center-Vector3.RIGHT*6,6.8)
	await shot("solid",center+Vector3.RIGHT*6,6.8)
	await shot("timber",center-Vector3.RIGHT*5,2.42)
	var edge:=Vector3i(start.x+2,start.y,0)
	var gate:Dictionary=d.gate_preview(d.edge_center(edge))
	if not d.commit(gate,10000):quit(3);return
	view.rebuild()
	var latch:Vector3=d.edge_center(edge)+Vector3.UP*.6
	await shot("closed",latch,2.5)
	var active:Array[Vector3i]=[edge]
	view.set_open_gates(active)
	await shot("open",latch,2.5)
	var v:=start+Vector2i(4,2)
	var plan:Dictionary=d.fence_preview(v,v+Vector2i(4,0),"steel","modern")
	view.preview(plan,d.vertex_world(v),true,true)
	await shot("preview",center+Vector3.BACK*4,4.8)
	view.preview(plan,d.vertex_world(v),true,false)
	await shot("blocked",center+Vector3.BACK*4,4.8)
	view.clear_preview()
	await shot("starter",Vector3(-3,.58,3.3),3.45)
	park.queue_free()
	await process_frame
	quit()
