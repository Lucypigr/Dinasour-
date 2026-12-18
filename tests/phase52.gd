extends SceneTree
## Phase 28.1 is presentation/progress only. Phase26 retains the full real
## 17-step playthrough with paid fox, care and visitor events.
const T=preload("res://ParkTutorial.gd")
const A=preload("res://ParkAcademy.gd")
var failures:=0
var p:Node
var g:Node
var a:Node
var t:RefCounted
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func frames():
	await process_frame
	await process_frame
func fresh(path:String):
	if is_instance_valid(p):p.queue_free();await process_frame
	p=load("res://Park.tscn").instantiate()
	p.save_path=path
	root.add_child(p)
	p.set_process(false)
	g=p.guide;a=g.academy;t=g.tutorial
	await frames()
func close_surfaces():
	match g.modal:
		"help":g.close_help()
		"academy":a.close()
		"management":p.management.close()
		"finance":p.finance.close()
		"gallery":g.close_gallery()
		"build_tools":p.builder.close()
	if p.ux.active_mode():p.ux.open_category("")
func begin(key:String):
	close_surfaces()
	g.open_academy(key)
	check(g.modal=="academy" and a.current==key,"academy opens course "+key)
	a.practice(key)
	check(t.course_manual and t.course_active==key and t.course_status(key)!="not_started","practice navigates without evidence "+key)
	check(a.primary()==key,"one explicitly selected lesson "+key)
func completed(key:String):
	check(t.course_status(key)=="completed" and t.course_evidence.has(key) and t.course_active!=key,"real learning event "+key)
func bounded(rect:Rect2,extent:Vector2i)->bool:
	return rect.position.x>=-1 and rect.position.y>=-1 and rect.end.x<=extent.x+1 and rect.end.y<=extent.y+1

func run():
	root.size=Vector2i(932,430)
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists("user://pond-v1.cfg"):quit(1);return
	await fresh("user://pond-v1.cfg")
	check(T.ORDER.size()==17 and T.ORDER==[0,1,2,3,5,6,7,8,9,10,4,11,12,13,14,15,16],"five chapters preserve all 17 evidence IDs but order story")
	check(T.CHAPTERS.size()==5 and t.chapter_index(0)==0 and t.chapter_index(5)==1 and t.chapter_index(8)==2 and t.chapter_index(4)==3 and t.chapter_index(15)==4,"story chapter map")
	check(g.modal=="help" and p.economy.grants==600,"fresh story and single grant")
	g.manual_step(1)
	check(t.step==0 and g.review_step==0,"review cannot skip micro action")
	g.practice()
	p.pan(Vector2(10,0));p.zoom(.95)
	check(t.step==0 and t.micro_progress(0).contains("2/4") and g.hint().contains("旋轉"),"camera live micro progress")
	p.rotate_camera();p.fit_park()
	check(t.step==1 and t.chapter(1)==T.CHAPTERS[0],"camera real actions advance")
	check(g.hint().contains("選近側") and g.assistant_row.visible,"assistant live action")
	p.staff_mode=true
	check(g.live_text("員工工作量 3")=="員工工作量 3" and g.assistant_section.text.begins_with("下一步"),"unrelated operating tool retains own data")
	g.update_guidance()
	check(not g.world_markers.visible and not g.outline.visible,"unrelated tool not obscured by lesson")
	p.staff_mode=false
	p.refresh()
	p.choose(0)
	check(g.hint().contains("確認建造") and t.step==1,"preview leads to one confirmation")
	p.build();p.feed()
	check(t.step==2 and g.hint().contains("等待"),"paid supply does not fake feeding")
	for i in 200:p.simulate(.1)
	p.refresh()
	check(t.step==3,"actual feeding finishes micro step")
	p.select_animal(0)
	check(t.step==5 and t.chapter_seen.has(0),"chapter 1 complete, chapter 2 begins")
	for extent in [Vector2i(390,844),Vector2i(932,430),Vector2i(820,400)]:
		root.size=extent
		await frames()
		g.locate();await frames()
		check(bounded(g.assistant_row.get_global_rect(),extent),"assistant bounded "+str(extent))
		check(g.outline.mouse_filter==Control.MOUSE_FILTER_IGNORE and g.arrow.mouse_filter==Control.MOUSE_FILTER_IGNORE,"no touch interception "+str(extent))
		for marker:Node3D in g.world_markers.get_children():
			var pos:Vector2=p.camera.unproject_position(marker.global_position)
			check(Rect2(Vector2.ZERO,Vector2(extent)).has_point(pos) and not p.ui_has_point(pos),"located endpoint exposed "+str(extent))
		g.open_assistant_detail();await frames()
		check(bounded(g.help_panel.get_global_rect(),extent),"detail dialog bounded "+str(extent))
		g.open_academy();await frames()
		check(bounded(a.panel.get_global_rect(),extent),"academy bounded "+str(extent))
		a.close()
	check(t.step==5,"UI navigation and resize cannot advance road")
	root.size=Vector2i(932,430)
	await frames()
	# Real training review: never grant or mutate the park by navigating.
	var money:int=p.cash
	var animals:int=p.animals.size()
	var topo:Dictionary=p.construction.snapshot()
	g.open_academy()
	check(a.lesson_index.get_child_count()==A.COURSES.size() and A.COURSES.size()==20 and A.COURSES.has("climate") and A.COURSES.has("free_build"),"all original 18 and free-build optional courses visible")
	a.search.text="展示箱";a.search.text_changed.emit(a.search.text);await frames()
	check(a.lesson_index.get_child_count()>=1 and a.lesson_index.get_child_count()<A.COURSES.size(),"search filters real course list")
	a.search.text="";a.group.select(4);a.rebuild()
	check(a.lesson_index.get_child_count()==6,"category filter specialized venues")
	a.close()
	await frames()
	begin("staff")
	check(p.management.tab==4 and t.course_status("staff")=="in_progress","staff tab navigation alone not completion")
	p.management.choose_tab(4);completed("staff")
	begin("logistics")
	p.management.select_logistics_zone(1,p.management.logistics_zones());completed("logistics")
	begin("welfare");p.select_animal(0);completed("welfare")
	begin("vet")
	check(p.crisis.active and t.course_status("vet")=="in_progress","opening clinic not automatic success")
	p.crisis.cycle(1);completed("vet")
	begin("crowd");p.management.choose_tab(2);completed("crowd")
	begin("finance");p.finance.choose_tab(1);completed("finance")
	begin("research");p.research.select_species("trex");completed("research")
	begin("birth");p.management.choose_breed_species("fox");completed("birth")
	begin("conservation");p.management.choose_conservation("fox");completed("conservation")
	begin("dinosaur");g.select_dino("trex");completed("dinosaur")
	begin("aviary");p.habitat_art.tap(p.construction.cell_world(Vector2i(6,2)));completed("aviary")
	begin("arboreal");p.habitat_art.select_prop("climb_trunk");completed("arboreal")
	begin("wetland");p.habitat_art.tap(p.construction.cell_world(Vector2i(6,2)));completed("wetland")
	begin("aquarium");p.habitat_art.tap(p.construction.cell_world(Vector2i(6,2)));completed("aquarium")
	begin("rainforest");p.habitat_art.tap(p.construction.cell_world(Vector2i(6,2)));completed("rainforest")
	begin("exhibit");p.market.select_species("green_iguana");completed("exhibit")
	begin("advanced")
	p.builder.search.text="不可能項目xyz";p.builder.search.text_changed.emit(p.builder.search.text);check(t.course_status("advanced")=="in_progress","no-results search is not learning evidence")
	p.builder.search.text="圍欄";p.builder.search.text_changed.emit(p.builder.search.text);completed("advanced")
	close_surfaces()
	check(t.courses.size()==17 and t.courses.values().all(func(v):return v=="completed"),"all learning goals completed by real screens")
	check(p.cash==money and p.animals.size()==animals and p.construction.snapshot()==topo and p.economy.grants==600,"optional courses never spend or generate resources")
	check(t.step==5,"optional courses never complete unrelated story evidence")
	# Replay retains history and never rewards.
	begin("staff")
	check(t.course_status("staff")=="completed","replay preserves prior completion")
	p.management.choose_tab(4);completed("staff")
	close_surfaces()
	# Existing known contexts must not ping again, even with auto teaching enabled.
	a.trigger("staff");check(a.notice_key!="staff","completed topic is not repeated")
	# Paused/skipped preserves primary evidence; old v2 saves lack academy fields.
	g.open_help();g.pause_tutorial();check(t.status=="paused","main pause with separate learning history")
	t.contextual_enabled=false
	begin("research");p.research.select_species("stegosaurus");completed("research")
	close_surfaces()
	check(not t.contextual_enabled and t.status=="paused","manual lesson available with automatic reminders off")
	var progress:Dictionary=t.courses.duplicate()
	p.persist()
	await fresh("user://pond-v1.cfg")
	check(t.courses==progress and t.course_evidence.size()==17 and not t.contextual_enabled and t.status=="paused","per-park progress persisted")
	check(p.cash==money and p.economy.grants==600,"reload preserves cash and grant")
	var old:Dictionary=t.snapshot()
	for key in ["courses","course_active","course_manual","course_notices","course_evidence","chapter_seen"]:old.erase(key)
	old.status="completed";old.step=-1
	t.restore(old)
	check(t.status=="completed" and t.courses.is_empty() and t.subsidy,"legacy v2 completed story migrates without fabricated course evidence")
	var path:="user://course-other.cfg"
	await fresh(path)
	check(t.courses.is_empty() and t.course_evidence.is_empty() and t.status=="not_started","independent park has no course history")
	check(p.economy.grants==0,"manual study cannot grant starting subsidy")
	# Emergency arbitration from actual illness, while routine prompts never
	# displace a manually selected active lesson.
	t.start(false)
	t.contextual_enabled=true
	begin("finance")
	close_surfaces()
	check(p.crisis.infect(0),"actual disease event for urgent guidance")
	p.refresh()
	check(a.primary()=="vet" and a.notice_key=="vet","emergency overrides routine guide")
	var notices:Dictionary=t.course_notices.duplicate()
	p.refresh();p.refresh()
	check(t.course_notices==notices,"repeated refresh cannot repeat emergency prompt")
	t.contextual_enabled=false;a.notice_key=""
	p.refresh()
	check(a.primary()=="finance","manual help survives disabled automatic reminders")
	p.queue_free();await process_frame
	print("PHASE52 FAILURES ",failures)
	quit(failures)
