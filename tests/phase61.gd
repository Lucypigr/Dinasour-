extends SceneTree
## Supplemental checks. The complete touch route lives in tools/mentor_walk.gd.
var failures:=0
func check(value:bool,label:String):
	print("PASS " if value else "FAIL ",label)
	if not value:failures+=1
func _initialize():call_deferred("run")
func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://pond-v1.cfg"):quit(2);return
	root.size=Vector2i(390,844)
	var p:Node=load("res://Park.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	await process_frame
	var g:Node=p.guide
	var t:RefCounted=g.tutorial
	var m:RefCounted=g.mentor
	check(g.modal=="help" and m.portrait.is_visible_in_tree(),"keeper introduction")
	g.dismiss()
	check(t.status=="skipped" and not m.face.is_visible_in_tree(),"skip without persistent overlay")
	g.open_help();g.restart();g.practice()
	check(t.status=="active" and p.cash==760 and p.economy.grants==600,"replay without duplicate subsidy")
	p.pan(Vector2(12,2));p.zoom(.9);p.rotate_camera();p.fit_park();p.refresh()
	await process_frame
	p.refresh()
	check(g.highlighted.text.begins_with("近側") and not m.has_method("perform") and t.step==1,"tool suggestion follows camera")
	g.highlighted.pressed.emit()
	check(p.preview==0 and p.cash==760,"preview before payment")
	p.cash=35;p.refresh()
	check(p.banner.text.contains("25") and not m.speech.text.contains("25") and p.site<0,"insufficient funds show exact shortage")
	p.cash=760;p.refresh();g.highlighted.pressed.emit()
	check(p.cash==700 and t.step==2 and p.site==0,"recover with one payment")
	p.cash=21;p.elapsed+=4;p.refresh()
	check(t.contexts.has("lin_budget") and m.face.mood=="concern" and m.alert!="","low budget warning")
	p.park_alert.pressed.emit();p.elapsed+=4;p.refresh()
	check(g.care.showing and g.care.kind=="finance" and g.care.action.text=="看財務","budget action leads to finance")
	g.care.close()
	check(m.alert=="" and p.banner.text.contains("補料"),"low budget warning stays dismissed")
	p.welfare.individuals[0].water=14.;p.elapsed+=4;p.refresh()
	check(t.contexts.has("lin_water") and m.speech.text.contains("池邊"),"water advice for original pond")
	p.park_alert.pressed.emit();p.elapsed+=4;p.refresh()
	check(g.care.showing and g.care.uid==p.crisis.id_at(0),"water advice locates thirsty animal")
	g.care.close()
	check(m.alert=="" and t.step==2,"water advice never supplies false evidence")
	g.open_help();g.review_context()
	check(t.contexts.values().has(g.lesson_text.text),"read saved advice")
	g.practice()
	check(p.crisis.infect(0),"disease event")
	p.refresh()
	check(p.park_alert.text.contains("患病") and m.speech.text.contains("不大對勁"),"emergency takes priority")
	p.park_alert.pressed.emit();p.refresh()
	check(g.care.showing and p.crisis.chosen()==0 and g.care.action.text=="看財務" and m.speech.text.contains("59"),"diagnosis with clinic shortfall")
	p.cash=80;p.refresh()
	check(g.care.action.text.begins_with("建院"),"diagnose before building")
	g.care.close()
	check(g.academy.primary()=="" and p.crisis.ill(0) and p.banner.text.contains("補料"),"dismiss without healing or blocking main lesson")
	g.open_help();g.toggle_context();g.pause_tutorial()
	check(not t.contextual_enabled and t.status=="paused" and not g.assistant_row.visible,"quiet mode and pause")
	var data:Dictionary=t.snapshot()
	t.restore(data)
	check(t.contexts.has("lin_water") and t.contexts.has("lin_budget") and t.step==2 and not t.contextual_enabled,"v2 saved reminders and progress survive reload")
	p.queue_free()
	await process_frame
	print("PHASE61 FAILURES ",failures)
	quit(1 if failures else 0)
