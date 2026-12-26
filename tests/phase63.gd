extends SceneTree
## Touch through the real viewport, with non-contiguous IDs and stale relative motion.
var failures:=0
var p:Node
var g:Node
var cam:RefCounted
var out:=""
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func settle():
	for i in 4:await process_frame
func touch(id:int,at:Vector2,down:bool,cancel:=false):
	var e:=InputEventScreenTouch.new()
	e.index=id;e.position=at;e.pressed=down;e.canceled=cancel
	Input.parse_input_event(e)
func drag(id:int,at:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id;e.position=at;e.relative=Vector2(999,-999)
	Input.parse_input_event(e)
func angle(mode:String)->float:
	if mode=="book":return g.angle
	return cam.heading if mode=="park" else cam.orbit
func scale_of(mode:String)->float:
	if mode=="book":return 1./g.magnification
	return cam.overview_size if mode=="park" else cam.eye_distance
func turns(mode:String,at:Vector2):
	var before:=scale_of(mode)
	var last:=angle(mode)
	var total:=0.
	var worst:=0.
	var v:=Vector2(46,0)
	touch(7,at-v,true);touch(2,at+v,true)
	await process_frame
	for j in range(1,73):
		v=Vector2(46.+j/9.,0).rotated(TAU*j/24.)
		drag(7,at-v);drag(2,at+v)
		await process_frame
		var a:=angle(mode)
		var diff:=angle_difference(last,a)
		total+=diff
		worst=maxf(worst,absf(diff+TAU/24.))
		last=a
		if out!="" and j<=24:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out.path_join(mode+str(j)+".png"))
	print(mode," degrees ",rad_to_deg(total)," max step error ",rad_to_deg(worst)," zoom ",scale_of(mode)/before)
	check(absf(total+3*TAU)<.002 and worst<.001,mode+" three continuous revolutions")
	check(absf(scale_of(mode)/before-46./54.)<.002,mode+" simultaneous pinch")
	touch(2,at+v,false)
	touch(21,at+Vector2(6,-80),true)
	touch(3,at,true)
	drag(7,at-v+Vector2.ONE)
	touch(21,at,false,true)
	touch(3,at,false)
	touch(7,at-v,false)
	await process_frame
	check(is_equal_approx(angle(mode),last),mode+" recontact, third finger and cancel preserve pose")
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	var args:=OS.get_cmdline_user_args()
	if DisplayServer.get_name()!="headless" and not args.is_empty():
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844)
	p=load("res://Park.tscn").instantiate()
	p.save_path="user://touch64.cfg"
	root.add_child(p)
	g=p.guide;cam=p.camera_control
	g.dismiss();p.set_speed(0)
	cam.center=p.animals[0].position
	cam.overview_size=14.
	cam.apply_overview()
	await settle()
	var at:=Vector2(195,407)
	var pivot:Vector3=cam.center
	await turns("park",at)
	check(pivot.is_equal_approx(cam.center) and not p.watching and p.selected<0,"fixed park pivot, no selection")
	touch(12,at,true);drag(12,at+Vector2(32,0));touch(12,at,false)
	await process_frame
	check(not pivot.is_equal_approx(cam.center),"one finger pans")
	p.enter_construction()
	await settle()
	var cash:int=p.cash
	var hud:=Vector2(190,815)
	touch(9,at,true);touch(4,hud,true);drag(9,Vector2(45,40));touch(4,hud,false)
	drag(9,at);touch(9,at,false)
	await settle()
	check(not p.build_anchored and p.build_plan.is_empty() and p.cash==cash and p.build_mode=="path","cross HUD without building or tool switch")
	p.exit_construction()
	touch(4,at,true);touch(7,at+Vector2(60,0),true)
	await process_frame
	var saved:float=cam.heading
	var pos:Vector3=cam.center
	root.size=Vector2i(844,390)
	await settle()
	drag(4,Vector2(442,188));touch(4,at,false)
	touch(2,Vector2(422,201),true);touch(2,Vector2(422,201),false);touch(7,at,false)
	await settle()
	check(p.gesture.touches.is_empty() and saved==cam.heading and pos==cam.center,"orientation drops old viewport coordinates")
	at=Vector2(422,201)
	p.select_animal(0);p.set_view(true)
	await settle()
	var start:float=cam.orbit
	var height:float=cam.eye_height
	touch(5,at,true);drag(5,at+Vector2(100,42));touch(5,at,false)
	await process_frame
	check(absf(angle_difference(start,cam.orbit)+.9)<.001 and cam.eye_height>height,"single-finger orbit and elevation")
	await turns("animal",at)
	var spin:float=cam.orbit
	touch(7,at,true);touch(2,at+Vector2(64,0),true)
	drag(2,at+Vector2(0,64));touch(2,at,false)
	await process_frame
	check(absf(angle_difference(spin,cam.orbit)+PI/2)<.001,"fast quarter-turn without snapping")
	spin=cam.orbit
	drag(7,at+Vector2(6,0));touch(7,at,false)
	await process_frame
	check(absf(angle_difference(spin,cam.orbit)+.054)<.001,"lift leaves correct one-finger baseline")
	var manual:float=cam.orbit
	p.track_subject(.1)
	check(cam.manual_orbit and cam.orbit==manual and p.subject==0,"manual camera keeps priority")
	g.open_encyclopedia("capybara")
	await settle()
	await turns("book",g.gallery_holder.get_global_rect().get_center())
	check(g.modal=="gallery" and g.species=="capybara" and g.gallery_gesture.touches.is_empty(),"gallery retains selection and clears IDs")
	p.queue_free()
	await process_frame
	print("PHASE63 FAILURES ",failures)
	quit(1 if failures else 0)
