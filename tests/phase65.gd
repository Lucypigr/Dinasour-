extends SceneTree
var failures:=0
func _initialize():call_deferred("run")

func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1

func run():
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://phase65.cfg"
	root.add_child(p)
	p.set_process(false)
	p.guide.dismiss()
	p.set_speed(0)
	p.cash=3000
	p.choose(0)
	p.build()
	var s:Node=p.staff
	var l:RefCounted=s.logistics
	check(s.feed_note(0).contains("備料室"),"no preparation room")
	check(s.build("prep") and s.feed_note(0).contains("飼養員"),"no keeper")
	check(s.hire(),"hire keeper")
	var facility:Variant=l.find_site(null)
	check(facility!=null and l.build("prep",facility),"build second preparation room on reachable road")
	var cash:int=p.cash
	check(l.restock(facility,"plant",1)==1 and p.cash==cash-12,"pay for one pack")
	p.cash=0
	var feed:Array=s.collect_jobs().filter(func(j):return j.kind=="feed" and j.starter)
	check(feed.size()==1 and s.prep_site(s.workers[0],feed[0],s.PREP)==facility,"bypass nearest empty prep when broke")
	for i in 900:
		s.step(.1)
		if p.stock>0:break
	check(p.stock==3 and p.cash==0 and l.sites[facility].stock.is_empty(),"paid stock delivered once without a second charge")
	check(s.feed_note(0).contains("12"),"purchase shortfall with no stock")
	p.cash=100
	check(s.collect_jobs().any(func(j):return j.kind=="feed" and j.starter),"plan delivery before original bowl empties")
	check(p.economy.leading_cost({"wages":23,"crisis":98,"clinic_build":80})=="人事 23","capital excluded from largest operating cost")
	check(not p.construction.path_preview(Vector2i(-900,0),Vector2i(-899,0)).get("reason","").is_empty(),"invalid path explains refusal")
	for size in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=size
		p.ux.safe=Vector4(0,44,0,34) if size.x<600 else Vector4(44,0,44,21)
		p.ux.resize()
		for f in 6:await process_frame
		var visible:=Rect2(Vector2(p.ux.safe.x,p.ux.safe.y),Vector2(size)-Vector2(p.ux.safe.x+p.ux.safe.z,p.ux.safe.y+p.ux.safe.w))
		for category in ["projects","animal","manage"]:
			p.ux.open_category(category)
			for f in 6:await process_frame
			var bounds:Rect2=p.ux.cat_scroll.get_global_rect()
			check(visible.encloses(bounds) and p.ux.category_buttons.values().all(func(btn):return bounds.encloses(btn.get_global_rect())),"safe area "+category+str(size))
		p.ux.category_back.pressed.emit()
	p.ux.category_buttons.build.pressed.emit()
	var labels:Array=p.buttons.get_children().filter(func(b):return b.visible).map(func(b):return b.get_meta("base_title",b.text))
	for key in ["道路圍欄","棲地","遊客服務","造景","自由建造","交通運輸"]:check(labels.has(key),"builder access "+key)
	p.ux.open_category("animal")
	for key in ["繁殖","族群"]:
		var b:Button=p.buttons.get_children().filter(func(v):return v.visible and v.text==key)[0]
		b.pressed.emit()
		check(p.guide.modal=="management" and p.management.tab==(5 if key=="繁殖" else 6),"advanced animal entry "+key)
		p.management.close()
	p.queue_free()
	await process_frame
	quit(1 if failures else 0)
