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
	p.refresh()
	await settle(3)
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
		check(false,"unavailable button "+str(b)+(" "+b.text if is_instance_valid(b) else "")+" "+str(g.modal)+" "+str(p.ux.category))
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
	if g.first.active() and t.step>=5 and g.first.running():tick(7)
	p.refresh()
	await settle(4)
	var b:Button=g.highlighted if g.outline.visible else null
	var title:String=str(b.get_meta("base_title",b.text)) if is_instance_valid(b) else "-"
	print("ACTION ",t.step," ",title," ",m.speech.text," / ",p.banner.text)
	if not title.begins_with(expect) or not b or g.assistant_row.is_ancestor_of(b):
		if is_instance_valid(g.highlighted):print("last ",g.highlighted.text,g.highlighted.get_global_rect(),p.ux.scroll.get_global_rect(),p.ux.scroll.scroll_vertical,g.last_highlight)
		check(false,"wanted "+expect+" got "+title+" / "+str(g.modal)+" / "+str(p.ux.category))
		await shot("failure")
		quit(1);await process_frame;return
	check(g.outline.get_global_rect().intersects(b.get_global_rect()),"regular control "+expect)
	await press(b)

func world(at:Vector3):
	var pos:Vector2=p.camera.unproject_position(at)
	for attempt in 16:
		var top:float=p.ui.get_child(0).get_global_rect().end.y+12
		var bottom:float=p.ux.bottom.get_global_rect().position.y-12
		var mid:=Vector2(root.size.x*.5,(top+bottom)*.5)
		if pos.y>=top and pos.y<=bottom and pos.x>=16 and pos.x<=root.size.x-16 and not p.ui_has_point(pos):break
		var delta:Vector2=(mid-pos).clamp(Vector2(-mid.x*.7,-(bottom-top)*.65),Vector2(mid.x*.7,(bottom-top)*.65))
		await event(0,mid-delta*.5,true)
		await drag(0,mid+delta*.5,delta)
		await event(0,mid+delta*.5,false)
		pos=p.camera.unproject_position(at)
	if p.ui_has_point(pos) or not Rect2(Vector2.ZERO,Vector2(root.size)).has_point(pos):
		check(false,"covered marker "+str(t.step)+" "+str(pos))
		await shot("covered");quit(1);await process_frame;return
	await tap(pos)

func pin(i:=0):
	await settle()
	await world(g.world_markers.get_child(i).position)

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
	for side in ["近側","遠側"]:
		var bowl:=button_under(p.buttons,side)
		check(bowl!=null and p.ux.scroll.get_global_rect().grow(1).encloses(bowl.get_global_rect()),side+" feeder fully visible")
	var at:=Vector2(root.size)*.5
	await event(0,at,true)
	await drag(0,at+Vector2(32,0),Vector2(32,0))
	await event(0,at+Vector2(32,0),false)
	await event(0,at,true);await event(1,at+Vector2(64,0),true)
	await drag(1,at+Vector2(96,0),Vector2(32,0))
	await event(1,at+Vector2(96,0),false);await event(0,at,false)
	p.refresh();await settle()
	check(t.step==1,"basic pan accepted")
	await shot("choose")
	await action("近側");await action("確認")
	check(p.site==0 and p.stock==0 and not t.starter_ate,"empty feeder is not a meal")
	await shot("empty")
	await press(p.ux.category_buttons.build)
	await press(button_under(p.buttons,"棲地"))
	await action("返回")
	await action("補料")
	check(t.step==2 and p.stock==3 and p.cash==688 and not t.starter_ate,"purchase three grass for twelve, no eating credit")
	await shot("grass")
	tick(90);await settle()
	check(t.step==2 and g.first.fed(),"real meal, water, rest")
	await action("動物");await shot("welfare");await action("查看個體")
	await shot("patient")
	await action("患病");await action("獸醫中心");await action("診療")
	for step in [1,2,3,4]:
		tick(step);await settle();await shot("approach%d"%step)
	check(not p.crisis.sick.is_empty() and not g.first.recovered(),"treatment is not immediate")
	await shot("doctor")
	tick(10);await settle()
	check(g.first.recovered() and not g.first.clean(),"cure alone not enough")
	await action("返回");await action("員工");await action("聘清潔員")
	tick(46);await settle()
	check(g.first.clean(),"actual worker cleaned starter")
	await shot("clean")
	await action("返回")
	check(t.step==5,"confirmed recovery")
	await action("建造");await action("道路")
	await pin();await shot("road");await pin(1);await action("確認")
	await action("圍欄")
	var balance:int=p.cash
	await pin();await pin();await shot("retry");await action("取消")
	check(p.cash==balance and not p.build_anchored and t.step==6,"invalid side reset without charge")
	for j in 4:
		await pin();await pin(1);await action("確認")
	await action("大門");await pin();await action("確認")
	check(t.step==12,"road, perimeter and entrance")
	await action("返回");await action("經營");await action("帳本");await action("返回")
	await action("員工");await action("聘僱");await action("備料室");await action("返回")
	await action("經營");await action("帳本");await action("報表");await shot("ledger");await action("返回")
	check(t.step==8 and p.ledger[0]>0 and t.ledger_viewed,"admission, keeper, report before adoption")
	await action("建造");await action("棲地");await pin();await action("設施")
	var before_preview:int=p.cash
	await action("大食槽")
	check(p.cash==before_preview and p.pending_facility=="food","facility preview charges nothing")
	check(p.ux.scroll.size.y<=65,"compact placement keeps map visible")
	await shot("fixture")
	await action("確認")
	check(p.cash==before_preview-40 and p.pending_facility.is_empty(),"facility paid exactly once");await pin();await shot("water")
	await action("水槽");await action("確認");await pin();await action("休息區");await action("確認")
	await action("返回棲地");await action("補肉")
	await action("返回");await action("動物");await action("市場");await shot("market");await action("赤狐")
	await action("選棲地");await pin();await action("購買")
	await settle()
	check(t.status=="completed" and t.target_valid() and p.economy.grants==600,"paid adoption last, one grant")
	await shot("finish")
	if t.contextual_enabled:await press(g.context_button)
	await press(g.practice_button)
	var before:float=p.elapsed
	tick(10);await settle()
	check(p.elapsed>before+9 and not p.market.active and p.ux.category_buttons.staff.visible,"normal simulation and full controls after graduation")
	await shot("normal")
	check(not t.contextual_enabled and not g.assistant_row.visible,"no teaching hints")
	if p.ux.category_back.is_visible_in_tree():await press(p.ux.category_back)
	var stock:int=p.stock
	balance=p.cash
	await press(button_under(p.buttons,"補料"))
	check(p.stock==stock+3 and p.cash==balance-12,"unguided grass purchase")
	await shot("repeat_feed")
	await press(p.ux.category_buttons.build)
	await press(button_under(p.buttons,"道路"))
	var c:Vector2i=t.origin+Vector2i(3,-1)
	await world(p.construction.cell_world(c))
	await world(p.construction.cell_world(c+Vector2i.RIGHT))
	await press(p.confirm_build)
	check(p.construction.paths.has(c) and p.cash<balance-12,"unguided path construction")
	await shot("repeat_build")
	await press(p.ux.tab_buttons.exit)
	check(p.crisis.infect(1),"second case fixture")
	p.refresh()
	await press(p.ux.category_buttons.animal)
	await press(button_under(p.buttons,"獸醫"))
	await press(button_under(p.buttons,"診療"))
	check(p.crisis.ill(1) and p.crisis.sick[p.crisis.id_at(1)].treatment>0,"unguided vet treatment starts")
	await shot("repeat_vet")
	tick(20)
	check(not p.crisis.ill(1) and p.crisis.treatments==2,"unguided recovery")
	await shot("repeat_cure");await settle(5)
	await press(button_under(p.buttons,"返回"))
	await press(p.ux.category_buttons.manage)
	p.refresh()
	check(p.banner.text.contains("盈虧") and p.banner.text.contains(str(p.economy.daily().operating_profit)),"live operating profit")
	await shot("overview")
	await press(button_under(p.buttons,"財務管理"))
	check(g.modal=="finance","finance page")
	await shot("finance")
	await press(button_under(p.finance.panel,"返回"))
	await press(p.ux.category_buttons.build)
	await shot("projects")
	await settle(6)
	await press(p.ux.category_back)
	check(p.ux.category.is_empty(),"back to park without firing build")
	await world(p.animal_focus_point(0))
	check(p.watching and p.selected==0 and p.banner.text.contains("健"),"tap actual animal shows live care")
	await shot("animal")
	await press(button_under(p.ux.observation,"個體"))
	check(p.welfare_panel.visible and p.welfare_bars.size()==7,"individual need bars")
	await shot("health")
	await press(button_under(p.ux.observation,"百科"))
	check(g.modal=="gallery" and g.encyclopedia_uid==p.population.records[0].id,"individual genealogy")
	await shot("family")
	await press(button_under(g.gallery,"返回園區"))
	await press(button_under(p.ux.observation,"全園"))
	await press(p.ux.category_buttons.staff)
	await shot("team")
	print("END ",taps," touches ",failures," failures")
	quit(1 if failures else 0)
