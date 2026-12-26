extends SceneTree
## Real home viewer, live camera ownership, clipping and cache lifecycle.
var failures:=0
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func touch(id:int,point:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=point
	e.pressed=down
	Input.parse_input_event(e)
	await process_frame

func run():
	root.size=Vector2i(390,844)
	change_scene_to_file("res://ParkTitle.tscn")
	await scene_changed
	current_scene.encyclopedia()
	await scene_changed
	var library:=current_scene
	var gallery:Node=library.guide
	check(library.preview_session and not library.has_method("simulate") and not FileAccess.file_exists(library.save_path),"home viewer has no simulation or save")
	check(gallery.encyclopedia_selector.item_count==115,"full catalogue")
	gallery.select_dino("fox")
	var fox:Node3D=gallery.gallery_model
	gallery.select_dino("tiger")
	check(not fox.visible and not fox.can_process(),"cached animal inactive")
	gallery.select_dino("fox")
	check(gallery.gallery_model==fox and fox.visible and fox.can_process(),"revisit uses same rig")
	gallery.select_dino("moon_jelly")
	gallery.select_dino("tokay_gecko")
	gallery.select_dino("ostrich")
	check(gallery.model_cache.size()==2 and not is_instance_valid(fox),"bounded viewer cache evicts old rigs")
	gallery.close_gallery()
	await scene_changed
	check(not is_instance_valid(gallery) and current_scene.has_method("new_park"),"viewer released on return")
	unload_current_scene()
	await process_frame
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://view-test.cfg"
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	p.camera_control.center=p.animals[0].position
	p.camera_control.overview_size=10.
	p.camera_control.apply_overview()
	for i in 3:await process_frame
	var at:Vector2=p.camera.unproject_position(p.animal_focus_point(0))
	await touch(0,at,true)
	await touch(0,at,false)
	for i in 3:await process_frame
	check(p.watching and p.ux.observation.is_visible_in_tree() and p.subject==0,"tap follows without opening inspector")
	var cam:RefCounted=p.camera_control
	var base:float=cam.eye_distance
	var base_angle:float=cam.orbit
	p.pan(Vector2(841,120))
	p.zoom(.82)
	check(cam.manual_orbit and cam.eye_distance<base and cam.eye_height>.25,"paused free camera")
	var center:=Vector2(195,410)
	var hud:Vector2=p.ux.observation.get_child(1).get_global_rect().get_center()
	await touch(0,center,true)
	await touch(1,hud,true)
	await touch(1,hud,false)
	await touch(0,center,false)
	check(p.subject==0 and p.watching and p.gesture.touches.is_empty(),"second finger on switch cannot change subject")
	p.reset_observation()
	check(is_equal_approx(cam.eye_distance,base) and is_equal_approx(cam.orbit,base_angle) and not cam.manual_orbit,"one-step tracking reset")
	var block:=Node3D.new()
	p.add_child(block)
	block.add_to_group("view_obstacles")
	block.position=p.animals[0].position+Vector3(cos(cam.orbit),0,sin(cam.orbit))*2.
	var height:float=p.camera.position.y
	p.track_subject()
	check(p.camera.position.y>height,"building raises sightline")
	block.free()
	p.inspect_subject()
	check(p.welfare_panel.visible,"welfare still accessible")
	p.set_view(false)
	check(is_equal_approx(p.camera.near,cam.default_near) and not p.ux.observation.visible,"overview restores projection")
	p.queue_free()
	await process_frame
	quit(1 if failures else 0)
