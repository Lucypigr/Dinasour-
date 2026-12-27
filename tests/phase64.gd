extends SceneTree
## Isolate a named career slot. The separate touch walk covers the full player path.
var p:Node
var g:Node
var errors:=0
var path:="user://opening-%s.cfg"%Time.get_ticks_usec()

func _initialize():call_deferred("run")

func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:errors+=1

func enter():
	preload("res://Park.gd").session_slot={"path":path,"mode":"career","name":"林伯"}
	p=load("res://Park.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	g=p.guide
	await process_frame
	if g.modal=="help":g.practice()

func wait_game(seconds:int):
	for j in 10*seconds:p.simulate(.1)
	p.refresh()

func act(label:String):
	p.refresh()
	var b:Button=g.highlighted
	var ok:bool=is_instance_valid(b) and b.is_visible_in_tree() and not b.disabled and not g.assistant_row.is_ancestor_of(b) and str(b.get_meta("base_title",b.text)).begins_with(label)
	check(ok,"real control "+label)
	if ok:b.pressed.emit()
	p.ux.sync()
	p.refresh()

func run():
	await enter()
	wait_game(1200)
	check(p.elapsed==0 and p.cash==760 and p.crisis.sick.is_empty() and p.welfare.individuals[0].health==100,"20 minutes idle protected")
	g.open_help()
	g.toggle_review()
	for j in 16:g.manual_step(1)
	check(g.lesson_title.text.contains("17/17") and g.step==0,"review without credit")
	g.practice()
	p.pan(Vector2(40,0))
	p.refresh()
	act("近側")
	act("確認")
	check(p.stock==0 and not g.tutorial.starter_ate and g.mentor.speech.text.contains("空空"),"no success line on empty bowl")
	act("補料")
	wait_game(90)
	act("動物")
	act("查看個體")
	var uid:int=p.crisis.id_at(0)
	p.park_alert.pressed.emit()
	check(g.first.d.get("checked",false) and p.crisis.selected_id==uid and p.crisis.active,"HUD selects actual patient")
	var before:float=p.elapsed
	wait_game(1200)
	check(p.elapsed==before and p.crisis.sick.size()==1 and not p.crisis.clinic,"reading during infection holds risk")
	p.persist()
	p.queue_free()
	await process_frame
	await enter()
	check(g.step==3 and g.first.patient()==0 and p.crisis.ill(0) and p.economy.grants==600,"reload sick animal without extra subsidy")
	p.cash=0
	p.refresh()
	check(p.banner.text.contains("80") and p.economy.loan.is_empty(),"shortfall does not borrow")
	if p.crisis.active:act("返回")
	check(p.ux.category_buttons.staff.is_visible_in_tree(),"staff stays directly reachable during instruction")
	act("經營")
	act("財務管理")
	act("貸款")
	act("申請")
	p.finance.close()
	check(p.cash==150 and not p.economy.loan.is_empty() and not p.crisis.clinic,"loan requires choice and does not build")
	act("患病")
	act("獸醫中心")
	act("診療")
	wait_game(9)
	check(not g.first.recovered(),"no early cure")
	wait_game(12)
	check(g.first.recovered() and not g.first.clean(),"cure requires separate cleaning")
	g.open_help()
	g.dismiss()
	p.crisis.infect(1)
	p.management.open()
	p.management.choose_tab(3)
	for b in p.management.listing.get_children():
		if b is Button and b.text.contains("患病"):
			b.pressed.emit()
			break
	check(g.care.showing and g.care.uid==p.crisis.id_at(1) and p.crisis.chosen()==1 and g.modal.is_empty(),"management warning focuses second animal")
	g.care.open("staff","cleaner","缺清潔員")
	check(g.care.action.text.begins_with("聘用") and g.care.action.visible,"normal care panel outside tutorial")
	g.care.action.pressed.emit()
	check(g.first.worker("cleaner")>=0 and p.staff_mode,"staff warning hires and opens assignment")
	quit(1 if errors else 0)
