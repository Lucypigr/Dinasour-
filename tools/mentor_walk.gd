extends SceneTree
## Start via the actual title and use touch for every decision and map pick.
## Advance quiet observation periods with the same simulation as phase26.
var p:Node
var g:Node
var t:RefCounted
var m:RefCounted
var out:String
var graphics:bool
var failures:=0
var taps:=0
var tall:=false

func _initialize():call_deferred("run")
func check(ok:bool,what:String):
	print("PASS " if ok else "FAIL ",what)
	if not ok:failures+=1

func settle(n:=3):
	for i in n:await process_frame

func shot(key:String):
	if not graphics:return
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png(out.path_join(key+".png"))==OK,key)

func event(id:int,pos:Vector2,down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id;e.position=pos;e.pressed=down
	Input.parse_input_event(e)
	await process_frame

func drag(id:int,pos:Vector2,delta:Vector2):
	var e:=InputEventScreenDrag.new()
	e.index=id;e.position=pos;e.relative=delta
	Input.parse_input_event(e)
	await process_frame

func tap(pos:Vector2):
	taps+=1
	await event(0,pos,true)
	await event(0,pos,false)
	await settle()

func press(b:Button):
	if not is_instance_valid(b) or not b.is_visible_in_tree() or b.disabled:
		check(false,"unavailable button "+str(b))
		quit(1);await process_frame;return
	var box:=b.get_global_rect()
	if not Rect2(Vector2.ZERO,Vector2(root.size)).grow(1.).encloses(box):
		check(false,b.text+" outside "+str(box))
		await shot("failure")
		quit(1);await process_frame;return
	await tap(box.get_center())

func button_under(node:Node,caption:String)->Button:
	if node is Button and node.text.begins_with(caption) and node.is_visible_in_tree():return node
	for c in node.get_children():
		var b:=button_under(c,caption)
		if b:return b
	return null

func action(expect:String):
	if g.first.active() and t.step>=5:
		tick(7)
		await settle()
	print("ACTION ",t.step," ",m.route.text," ",p.banner.text)
	if not m.route.text.begins_with(expect) or not m.route.is_visible_in_tree():
		check(false,"wanted "+expect+" / "+m.speech.text+" / "+str(g.modal))
		await shot("failure")
		quit(1);await process_frame;return
	await settle(2)
	if g.outline.visible and g.highlighted==m.route:
		check(g.outline.get_global_rect().is_equal_approx(m.route.get_global_rect()),"highlight follows "+expect)
	await press(m.route)

func pin(i:=0):
	var points:Array=g.expected_points()
	if i>=points.size():
		check(false,"missing marker "+str(t.step));quit(1);await process_frame;return
	var pos:Vector2=p.camera.unproject_position(g.world_markers.get_child(i).position if t.step>=5 else points[i])
	if p.ui_has_point(pos) or not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(pos):
		check(false,"covered marker "+str(t.step)+" "+str(pos))
		await shot("covered")
		quit(1);await process_frame;return
	await tap(pos)

func tick(seconds:int):
	for i in seconds*10:
		p.simulate(.1)
		if i%10==0:p.refresh()
	p.refresh()

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or not preload("res://ParkSaveSlots.gd").list_slots().is_empty():quit(2);return
	var args:=OS.get_cmdline_user_args()
	graphics=DisplayServer.get_name()!="headless"
	tall=args.has("tall")
	if graphics:
		out=args[0]
		DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(390,844) if tall else Vector2i(844,390)
	seed(1253)
	change_scene_to_file("res://ParkTitle.tscn")
	await scene_changed
	await settle()
	await press(button_under(current_scene,"新建動物園"))
	await press(button_under(current_scene,"開始遊戲"))
	while not current_scene or current_scene.name!="Park" or current_scene.has_meta("loading"):await process_frame
	p=current_scene;p.set_process(false)
	g=p.guide;t=g.tutorial;m=g.mentor
	await settle()
	check(g.modal=="help" and t.step==0 and p.cash==760,"new slot")
	await shot("intro")
	await press(g.practice_button)
	await shot("live")
	var at:=Vector2(root.size)*.5
	await event(0,at,true)
	await drag(0,at+Vector2(32,0),Vector2(32,0))
	await event(0,at+Vector2(32,0),false)
	await event(0,at,true);await event(1,at+Vector2(64,0),true)
	await drag(1,at+Vector2(96,0),Vector2(32,0))
	await event(1,at+Vector2(96,0),false);await event(0,at,false)
	p.refresh();await settle()
	check(t.step==1,"basic pan accepted")
	await action("近側");await action("建造");await action("補料")
	check(t.step==2,"stock is not evidence of eating")
	tick(90);await settle()
	print("NEEDS ",p.hunger,t.opening,p.elapsed)
	check(t.step==2 and g.first.fed(),"food, pond and bedding actually used")
	await action("看池塘");await shot("welfare");await action("看草床")
	await action("巡診")
	await shot("patient")
	await action("查看");await action("建院");await action("治療")
	tick(10);await settle()
	check(not p.crisis.sick.is_empty() and not g.first.recovered(),"treatment is not immediate")
	await shot("doctor")
	tick(10);await settle()
	check(g.first.recovered() and not g.first.clean(),"cure alone not enough")
	await action("清潔")
	tick(46);await settle()
	print("CLEAN ",p.staff.cleanliness(0),p.staff.completed_jobs,t.opening)
	check(g.first.clean(),"actual worker cleaned starter")
	await shot("clean")
	await action("確認康復")
	check(t.step==5,"confirmed recovery")
	await action("建造")
	await shot("road")
	await pin();await pin(1);await action("確認")
	await action("圍欄")
	var balance:int=p.cash
	await pin();await pin();await shot("retry");await action("重選")
	check(p.cash==balance and not p.build_anchored and t.step==6,"invalid side reset without charge")
	for j in 4:
		await pin();await pin(1);await action("確認")
	await action("大門");await pin();await action("確認")
	check(t.step==12,"road, perimeter and entrance")
	await action("看遊客");await action("聘僱");await action("備料")
	await action("帳本");await action("報表");await shot("ledger");await action("備新家")
	check(t.step==8 and p.ledger[0]>0 and t.ledger_viewed,"admission, keeper, report before adoption")
	await action("棲地");await pin();await action("設施")
	await action("食槽");await pin();await shot("water")
	await action("水槽");await pin();await action("休息區")
	await action("返回");await action("補肉")
	await action("市場");await shot("market")
	await action("選棲地");await pin();await action("購買")
	await settle()
	check(t.status=="completed" and t.target_valid() and p.economy.grants==600,"paid adoption last, one grant")
	await shot("finish")
	await press(g.practice_button)
	var before:float=p.elapsed
	tick(10);await settle()
	check(p.elapsed>before+9 and not p.market.active and p.ux.category_buttons.staff.visible,"normal simulation and full controls after graduation")
	await shot("normal")
	print("END ",taps," touches ",failures," failures")
	quit(1 if failures else 0)
