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
	await action("旋轉");await action("全園")
	await action("近側");await action("建造");await action("補料")
	check(t.step==2,"stock is not evidence of eating")
	tick(20);await settle()
	await action("找水豚");await pin()
	check(t.step==5,"chapter 1")
	await shot("welfare")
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
	check(t.step==8,"road, perimeter and entrance")
	await action("棲地");await pin();await action("設施")
	await action("食槽");await pin();await shot("water")
	await action("水槽");await pin();await action("休息區")
	await action("返回");await action("補肉")
	await action("造景")
	for name in ["樹木","遮蔭棚","氣味木"]:
		await action(name);await pin();await action("放置")
	check(t.step==4,"chapter 3")
	await action("看赤狐")
	check(g.species=="fox" and g.modal=="gallery","fox profile")
	await press(button_under(g.gallery,"返回園區"))
	await action("市場");await shot("market")
	await action("選棲地");await pin();await action("購買")
	await action("員工");await action("聘僱");await action("備料");await action("休息");await pin()
	check(t.step==13,"paid fox and assigned keeper")
	await action("返回");await shot("care")
	for i in 70:
		if p.stock<=1 and p.cash>=12 and m.route.text.begins_with("補料"):await action("補料")
		tick(10)
		if t.step==16:break
		if i%10==0:print("WAIT ",i,t.step,t.evidence,t.care,t.seen,t.stable)
	await settle()
	check(t.step==16 and t.ready(13) and t.seen and t.healthy(),"real care, visitors and health")
	await shot("advice")
	if m.route.text=="知道了":await action("知道了")
	await action("帳本");await action("報表");await shot("ledger");await action("管理")
	await press(button_under(p.management.panel,"棲地"))
	await press(p.management.back_button)
	await settle()
	check(t.status=="completed" and t.chapter_seen.size()==5 and p.economy.grants==600,"five chapters completed, one grant")
	await shot("finish")
	print("END ",taps," touches ",failures," failures")
	quit(1 if failures else 0)
