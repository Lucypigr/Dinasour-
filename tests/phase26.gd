extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _initialize():call_deferred("run")
func tick(p:Node,seconds:float):
	for i in int(seconds*10):
		p.simulate(.1)
		if i%10==0:p.refresh()
func stroke(p:Node,a:Vector2i,b:Vector2i,path:bool):
	p.construction_tap(p.construction.cell_world(a) if path else p.construction.vertex_world(a))
	p.construction_tap(p.construction.cell_world(b) if path else p.construction.vertex_world(b))
	p.apply_construction()
func run():
	root.size=Vector2i(820,400)
	var file:="user://pond-v1.cfg"
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(file):
		push_error("Phase 26 requires an isolated fresh XDG_DATA_HOME");quit(1);return
	var p:Node=load("res://Park.tscn").instantiate()
	root.add_child(p)
	p.set_process(false)
	var g:Node=p.guide
	var t:RefCounted=g.tutorial
	await process_frame
	await process_frame
	check(g.modal=="help" and t.status=="active" and t.step==0,"fresh launch onboarding")
	check(p.cash==760 and p.economy.grants==600 and t.subsidy,"one-time budget accounted")
	check(t.planned and t.origin==Vector2i(6,2),"validated starter plot")
	check(g.help_panel.get_global_rect().end.x<=820 and g.help_panel.get_global_rect().end.y<=400 and g.help_panel.size.y<300,"compact mobile lesson")
	g.manual_step(1)
	check(t.step==0 and g.review_step==0,"manual next cannot bypass evidence")
	g.practice()
	p.rotate_camera()
	check(t.step==0,"rotation alone insufficient")
	p.pan(Vector2(20,0));p.zoom(.9);p.fit_park()
	check(t.step==1,"all camera controls")
	await process_frame
	await process_frame
	g.update_guidance()
	var target:Button=g.find_button(p.ui,"近側食槽")
	check(g.outline.visible and g.outline.get_global_rect().intersects(target.get_global_rect()),"real active button highlighted")
	check(g.outline.mouse_filter==Control.MOUSE_FILTER_IGNORE and g.arrow.mouse_filter==Control.MOUSE_FILTER_IGNORE,"highlight never intercepts touch")
	check(g.outline.get_global_rect().end.x<=820 and g.outline.get_global_rect().end.y<=400,"highlight fits landscape")
	p.choose(0)
	check(t.step==1,"preview not construction")
	p.build()
	check(t.step==2,"real feeder")
	p.feed()
	check(t.step==2,"paid feed alone insufficient")
	tick(p,20)
	check(t.step==3 and t.starter_ate,"starter real consumption")
	p.select_animal(0)
	check(t.step==5,"inspect welfare advances to chapter 2")
	p.market.open()
	check(t.step==5,"market opening not evidence")
	p.market.close()
	p.research.open()
	check(t.contexts.has("research") and t.step==5,"research first-use prompts without advancing main")
	p.research.close()
	g.locate()
	await process_frame
	await process_frame
	check(g.locate_button.get_global_rect().end.x<=820 and g.locate_button.get_global_rect().end.y<=400,"location control fits 820x400")
	check(g.world_markers.get_child_count()==2 and g.world_markers.visible,"3D road endpoint markers")
	for marker:Node3D in g.world_markers.get_children():
		var screen:Vector2=p.camera.unproject_position(marker.global_position)
		check(screen.x>0 and screen.x<820 and screen.y>0 and screen.y<400,"located marker projected inside landscape")
		check(not p.ui_has_point(screen),"located marker not covered by HUD")
	p.enter_construction()
	p.construction_tap(p.construction.cell_world(Vector2i(0,0)))
	p.apply_construction()
	check(t.step==5 and p.construction.paths.is_empty(),"protected area rejected")
	p.cancel_construction()
	stroke(p,Vector2i(6,1),Vector2i(8,1),true)
	check(t.step==6 and t.road_ok(),"paid public road connection")
	p.select_build_mode("fence")
	var corners:Array=t.corners_at(t.origin)
	for j in 4:
		stroke(p,corners[j],corners[j+1],false)
		if j<3:check(t.step==6,"partial perimeter not accepted "+str(j))
	check(t.step==7 and t.fence_ok(),"closed safe 36m2 perimeter")
	p.select_build_mode("gate")
	p.construction_tap(p.construction.edge_center(Vector3i(6,2,0)))
	p.apply_construction()
	check(t.step==8 and t.gate_ok(),"connected keeper gate")
	p.exit_construction()
	p.enter_habitat()
	p.select_habitat(p.construction.cell_world(Vector2i(7,2)))
	p.toggle_facilities()
	p.place_facility("food")
	p.select_habitat(p.construction.cell_world(Vector2i(8,2)))
	p.place_facility("water")
	p.select_habitat(p.construction.cell_world(Vector2i(6,3)))
	p.place_facility("rest")
	check(t.step==9 and t.facility("food")!=null and t.facility("water")!=null,"all actual fixtures")
	p.toggle_facilities()
	p.feed_habitat("plant")
	check(t.step==9,"wrong diet does not advance")
	p.feed_habitat("meat")
	check(t.step==10 and t.stocked(),"meat and drinkable water")
	p.exit_habitat()
	p.habitat_art.open()
	for pair in [["tree",Vector2i(8,4)],["shelter",Vector2i(6,4)],["log",Vector2i(7,4)]]:
		p.habitat_art.tap(p.construction.cell_world(pair[1]))
		p.habitat_art.select_prop(pair[0])
		p.habitat_art.confirm_prop()
	check(t.step==4 and t.deco("tree") and t.deco("shelter") and t.deco("log"),"real suitability scenery")
	p.habitat_art.close()
	g.open_encyclopedia("fox");g.close_gallery()
	check(t.step==11,"fox encyclopedia reviewed before welcoming new animals")
	p.market.open();p.market.select_species("fox")
	check(not p.market.buy() and t.step==11,"wrong home purchase rejected")
	p.market.choose_home();p.market.tap(p.construction.cell_world(Vector2i(7,3)))
	check(p.market.buy() and t.target_valid() and t.step==12,"purchase actual new fox")
	p.market.close()
	p.enter_staff();p.hire_staff();p.build_staff_room("prep");p.build_staff_room("rest")
	check(t.step==12,"hire without assigned zone insufficient")
	p.select_staff_zone(p.construction.cell_world(Vector2i(7,3)))
	check(t.step==13 and t.keeper_ready(),"assigned keeper and stations")
	p.exit_staff()
	var uid:int=t.target_uid
	var balance:int=p.cash
	g.open_help();g.dismiss()
	check(t.status=="skipped" and g.step==-1 and p.cash==balance,"skip preserves park and cash")
	g.open_help();g.practice()
	check(t.status=="active" and t.step==13 and p.cash==balance,"resume no subsidy")
	p.persist()
	p.queue_free()
	await process_frame
	p=load("res://Park.tscn").instantiate()
	root.add_child(p);p.set_process(false)
	g=p.guide;t=g.tutorial
	check(t.step==13 and t.target_uid==uid and p.cash==balance and p.economy.grants==600,"midway reload stable identity and grant")
	var edge_file:="user://phase26-edge.cfg"
	var snapshot:=ConfigFile.new()
	snapshot.load(file)
	snapshot.save(edge_file)
	g.open_help();g.pause_tutorial()
	check(t.status=="paused" and g.step==-1 and p.cash==balance,"pause disables guidance without resetting park")
	g.open_help();g.practice()
	check(t.status=="active" and t.step==13,"resume paused guide")
	g.context("test","情境提示")
	check(t.contexts.has("test"),"first-use context stored")
	g.open_help();g.toggle_context();g.review_context()
	check(not t.contextual_enabled and t.contexts.values().has(g.lesson_text.text),"context can be disabled and reviewed")
	g.practice()
	# Normal simulation exclusively, no direct welfare, animal or guest mutations.
	# Keep starter animals fed manually while designated keeper services the new enclosure.
	for j in 70:
		if p.stock<=1 and p.cash>=12:p.feed()
		tick(p,10)
		if t.step>=16:break
		if j%10==0:print("TRACE ",j*10," step ",t.step," cash ",p.cash," evidence ",t.evidence," care ",t.care," seen ",t.seen," stable ",t.stable," scores ",p.welfare_scores(t.uid_index()))
	check(t.evidence.has("food"),"fox ate actual meat")
	check(t.evidence.has("water"),"fox drank actual water")
	check(t.evidence.has("rest"),"fox rested at facility")
	check(t.care and t.care_kind in ["feed","water","clean","repair"],"keeper completed real care job")
	check(t.seen,"visitor actually observed fox")
	check(t.stable>=30 and t.healthy(),"continuous healthy interval")
	check(t.step==16,"all physical milestones reached")
	p.show_book();p.cycle_report()
	check(t.ledger_viewed and t.status=="active","real account report reviewed")
	p.show_book()
	p.management.open();p.management.choose_tab(1);p.management.close()
	await process_frame
	check(t.status=="completed" and g.step==-1,"management review completes tutorial")
	check(p.economy.grants==600,"no replay grant")
	if g.modal=="help":g.practice()
	p.persist()
	p.queue_free()
	await process_frame
	p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false)
	g=p.guide;t=g.tutorial
	check(t.status=="completed" and g.step==-1,"completion survives reload")
	balance=p.cash
	var count:int=p.animals.size()
	g.open_help();g.restart();g.practice()
	check(t.status=="active" and t.step==0 and p.cash==balance and p.animals.size()==count and p.economy.grants==600,"replay only resets guide, no new grant")
	p.queue_free();await process_frame
	# Independent edge-case copy of the real midway save.
	p=load("res://Park.tscn").instantiate();p.save_path=edge_file;root.add_child(p);p.set_process(false)
	g=p.guide;t=g.tutorial
	var worker:Dictionary=p.staff.workers[0]
	var food:Vector2i=t.facility("food")
	var stock_before:int=p.habitat_meat[food]
	var money_before:int=p.cash
	p.habitat_meat[food]=1
	p.cash=0
	worker.node.position=p.construction.cell_world(food)
	worker.job={"kind":"feed","target":food,"starter":false,"diet":"meat"}
	p.staff.complete_job(worker)
	check(not t.care and p.habitat_meat[food]==1 and p.cash==0,"unfunded keeper job does not count as completed care")
	p.cash=money_before
	p.habitat_meat[food]=stock_before
	p.enter_habitat();p.select_habitat(p.construction.cell_world(t.facility("water")));p.toggle_facilities()
	var water:Vector2i=p.habitat_target
	p.remove_facility()
	check(t.step==8 and t.facility("water")==null,"removed fixture regresses to repair")
	p.place_facility("water")
	check(t.step>=11 and t.facility("water")==water,"rebuild fixture repairs progression")
	p.exit_habitat()
	p.market.open();p.market.sell_mode();p.market.sale_id=uid
	check(p.market.sell(),"normal sale removes guided animal")
	p.market.close();tick(p,.2)
	check(t.step==11 and t.target_uid==-1 and t.evidence.is_empty() and not t.care and not t.seen,"sold target clears evidence and returns to purchase")
	var actual_cash:int=p.cash
	p.cash=0
	p.market.open();p.market.select_species("fox");p.market.choose_home();p.market.tap(p.construction.cell_world(t.origin+Vector2i.ONE))
	check(not p.market.buy() and t.step==11 and p.cash==0 and p.economy.grants==600,"insufficient funds cannot bypass purchase or generate grant")
	p.market.close()
	check(g.hint().contains("資金不足"),"financial recovery message")
	p.cash=actual_cash
	p.market.open();p.market.select_species("fox");p.market.choose_home();p.market.tap(p.construction.cell_world(t.origin+Vector2i.ONE))
	check(p.market.buy() and t.target_uid!=uid and t.target_valid(),"normal replacement binds new stable ID")
	p.market.close()
	var new_uid:int=t.target_uid
	var ix:int=p.population.index_of(new_uid)
	p.population.archive(p.population.records[ix],"死亡")
	p.population.records.remove_at(ix);p.remove_individual(ix);tick(p,.2)
	check(t.step==11 and t.target_uid==-1,"death/removed individual cannot satisfy milestones")
	p.queue_free();await process_frame
	var old:=ConfigFile.new()
	old.set_value("park","cash",170)
	old.set_value("park","tutorial_step",4)
	old.save("user://phase26-old.cfg")
	p=load("res://Park.tscn").instantiate();p.save_path="user://phase26-old.cfg";root.add_child(p);p.set_process(false)
	g=p.guide;t=g.tutorial
	check(t.status=="not_started" and g.modal.is_empty() and p.cash==170,"legacy active seven-step save not forced into new guide")
	g.open_help();g.practice()
	check(t.status=="active" and p.cash==170 and p.economy.grants==0,"manual old-save start preserves funds")
	p.queue_free();await process_frame
	var script=load("res://Park.gd")
	script.session_sandbox=true
	p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false)
	g=p.guide;t=g.tutorial
	check(p.sandbox and p.cash==100000 and t.status=="not_started","sandbox no forced onboarding or subsidy")
	g.open_help();g.practice()
	check(p.cash==100000 and p.economy.grants==0 and t.status=="active","optional sandbox guide cannot issue operating grant")
	p.queue_free();await process_frame
	script.session_sandbox=false
	DirAccess.remove_absolute("user://phase26-old.cfg")
	DirAccess.remove_absolute("user://pond-sandbox-v1.cfg")
	DirAccess.remove_absolute(edge_file)
	DirAccess.remove_absolute(file)
	print("Phase 26 failures: ",failures)
	quit(failures)
