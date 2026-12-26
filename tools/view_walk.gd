extends SceneTree
const Slots=preload("res://ParkSaveSlots.gd")
var out:String
var idx:=0
var fingers:={}
var fail:=0
var p:Node
var g:Node
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label," frame ",idx)
	if not ok:fail+=1
func record(n:int=1):
	for i in n:
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		for v in fingers.values():
			for y in range(-10,11):
				for x in range(-10,11):
					var pt:=Vector2i(v)+Vector2i(x,y)
					if Rect2i(Vector2i.ZERO,img.get_size()).has_point(pt) and x*x+y*y<=100:
						img.set_pixelv(pt,Color("fff2cf") if x*x+y*y>=65 else img.get_pixelv(pt).lerp(Color("e0aa48"),.65))
		if img.save_png(out.path_join("%03d.png"%idx))!=OK:quit(2)
		idx+=1
func finger(i:int,at:Vector2,down:bool):
	var t:=InputEventScreenTouch.new()
	t.index=i;t.pressed=down;t.position=at
	if down:fingers[i]=at
	else:fingers.erase(i)
	Input.parse_input_event(t)
func move(i:int,at:Vector2):
	var d:=InputEventScreenDrag.new()
	d.index=i;d.relative=at-fingers[i];d.position=at
	fingers[i]=at
	Input.parse_input_event(d)
func tap(at:Vector2):
	finger(0,at,true)
	await record(2)
	finger(0,at,false)
	await record(4)
func press(node:Node,caption:String):
	var b:Button=g.find_button(node,caption)
	if not b:
		check(false,"button "+caption)
		return
	await tap(b.get_global_rect().get_center())
func explore(book:bool):
	var center:Vector2=g.gallery_holder.get_global_rect().get_center() if book else Vector2(root.size)*.5
	var cam:RefCounted=p.camera_control
	var before:float=g.angle if book else cam.orbit
	var elevation:float=g.elevation if book else cam.eye_height
	var distance:float=g.magnification if book else cam.eye_distance
	var travel:=0.
	var prev:=before
	for j in 3:
		var start:=center-Vector2(123 if book else 132,22)
		finger(0,start,true)
		await record()
		for i in range(1,11):
			move(0,start+Vector2((23 if book else 25)*i,3*i))
			await record()
			var now:float=g.angle if book else cam.orbit
			travel+=absf(angle_difference(prev,now))
			prev=now
		finger(0,fingers[0],false)
		await record()
	check(travel>=TAU and (g.elevation if book else cam.eye_height)>elevation,"orbit and tilt "+str(travel))
	for i in 2:finger(i,center+Vector2(-60+120*i,0),true)
	await record()
	for i in range(1,8):
		move(1,center+Vector2(60+7*i,0))
		await record()
	finger(1,fingers[1],false);finger(0,fingers[0],false)
	await record(3)
	check((g.magnification>distance if book else cam.eye_distance<distance) and p.watching and p.subject==0 and p.build_mode=="" and g.modal==("gallery" if book else ""),"pinch without stray action")
	await press(g.gallery if book else p.ux.observation,"重置")
	check(is_equal_approx(g.angle if book else cam.orbit,before) and is_equal_approx(g.magnification if book else cam.eye_distance,distance) and is_equal_approx(g.elevation if book else cam.eye_height,elevation),"reset")
func run():
	if DisplayServer.get_name()=="headless" or OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	var args:=OS.get_cmdline_user_args()
	out=args[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844) if args.has("portrait") else Vector2i(844,390)
	seed(3333)
	var id:=Slots.import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
	p=load("res://Park.tscn").instantiate()
	p.save_path=Slots.path(id)
	root.add_child(p)
	g=p.guide
	g.dismiss()
	p.set_view(false)
	p.camera_control.center=p.animals[0].position
	p.camera_control.overview_size=10.
	p.camera_control.apply_overview()
	p.set_speed(1)
	await record(6)
	var t:float=p.elapsed
	await tap(p.camera.unproject_position(p.animal_focus_point(0)))
	check(p.watching and p.subject==0,"live follow")
	await explore(false)
	check(p.elapsed>t and p.camera_control.tracked_id==p.animals[0].get_instance_id(),"simulation continues")
	await press(p.ux.observation,"百科")
	check(g.gallery.visible,"open viewer")
	if g.gallery.visible:
		await explore(true)
		await press(g.gallery,"返回園區")
	check(g.modal.is_empty() and p.clock.speed==1 and p.watching,"return to follow")
	await press(p.ux.observation,"全園")
	check(not p.watching and is_equal_approx(p.camera.near,p.camera_control.default_near),"return to overview")
	await record(4)
	quit(1 if fail else 0)
