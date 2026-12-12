extends SceneTree

var failures := 0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:
		failures += 1

func _initialize():
	call_deferred("run")

func run():
	var w := preload("res://ParkWelfare.gd").new()
	check(w.spatial(16,2) == 25 and w.spatial(100,2) == 100,"space score reflects area and occupancy")
	check(w.social(1) < w.social(2),"social score reflects companionship")
	w.advance(0,10,80,100,100,false,false)
	check(w.individuals[0].water < 88 and w.individuals[0].energy < 90,"needs decline in simulated time")
	check(w.individuals[1].water == 88,"independent needs per animal")
	w.advance(0,10,80,100,100,true,true)
	check(w.individuals[0].water == 100 and w.individuals[0].energy == 100,"recovery capped at 100")
	w.advance(0,10,0,10,35,false,false)
	check(w.individuals[0].health < 100 and w.individuals[0].stress > 8,"low welfare harms health and increases stress")
	w.advance(0,30,100,100,100,true,true)
	check(w.individuals[0].health == 100,"good care restores health")
	check(w.overall([0.0,100.0,100.0,100.0,100.0,100.0,100.0]) <= 45,"critical needs cannot be averaged away")
	w.restore({"individuals":[{"health":-9,"water":150},{"energy":"bad"}],"facilities":{"bad":"water",Vector2i(2,3):"bad"}})
	check(w.individuals[0].health == 0 and w.individuals[0].water == 100 and w.individuals[1].energy == 90 and w.facilities.is_empty(),"malformed saved welfare safely handled")
	var file := "user://phase04-test.cfg"
	DirAccess.remove_absolute(file)
	var legacy := ConfigFile.new()
	legacy.set_value("park","cash",1000)
	legacy.set_value("park","hunger",[72.0,72.0])
	legacy.save(file)
	var park: Node = load("res://Park.tscn").instantiate()
	park.save_path = file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	check(park.cash == 1000 and park.hunger[0] == 72 and park.welfare.individuals[0].water == 88,"legacy save receives default welfare")
	park.select_animal(0)
	root.size = Vector2i(820,400)
	await process_frame
	await process_frame
	var panel: Rect2 = park.welfare_panel.get_global_rect()
	print("Welfare panel rect ",panel," bottom HUD ",park.ui.get_child(1).get_global_rect())
	check(park.welfare_panel.visible and park.welfare_bars.size() == 7,"individual panel has seven live scores")
	check(panel.position.x >= 0 and panel.end.x <= 820 and panel.end.y <= park.ui.get_child(1).get_global_rect().position.y,"panel fits mobile landscape HUD")
	park.welfare_next.pressed.emit()
	check(park.selected == 1,"individual panel switches animal")
	var before: float = park.welfare.individuals[0].water
	park.clock.advance(0.1,park.simulate)
	check(park.welfare.individuals[0].water == before,"pause freezes welfare")
	park.welfare.individuals[0].water = 30.0
	for i in 360:
		park.step_animal(0,1.0/30)
	check(park.welfare.individuals[0].water >= 85,"original pond restores hydration")
	park.hunger[0] = 90
	park.welfare.individuals[0].energy = 20
	for i in 600:
		park.step_animal(0,1.0/30)
	check(park.welfare.individuals[0].energy >= 85,"original resting bed restores energy")
	# Build a 2x2 enclosure using real construction commits.
	park.enter_construction()
	var a := Vector2i(6,2)
	var b := Vector2i(8,4)
	var corners := [a,Vector2i(8,2),b,Vector2i(6,4),a]
	for i in 4:
		park.build_plan = park.construction.fence_preview(corners[i],corners[i+1])
		park.apply_construction()
	park.build_plan = park.construction.path_preview(Vector2i(6,1),Vector2i(6,1))
	park.apply_construction()
	var gate := Vector3i(6,2,0)
	park.build_plan = park.construction.gate_preview(park.construction.edge_center(gate))
	park.apply_construction()
	park.exit_construction()
	park.enter_habitat()
	park.choose_habitat_animal(0)
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	check(park.habitat_needs(0) == Vector2(50,35),"small isolated habitat lowers space and social scores")
	park.welfare.individuals[0].water = 10.0
	park.hunger[0] = 90.0
	park.welfare.individuals[0].energy = 90.0
	for i in 60:
		park.step_animal(0,1.0/30)
	check(park.welfare.individuals[0].water < 10,"no water recovery without a facility")
	park.toggle_facilities()
	var balance: int = park.cash
	park.place_facility("water")
	check(park.cash == balance and park.welfare.facilities.is_empty(),"gate entry cannot be obstructed")
	var water_cell := Vector2i(7,3)
	var rest_cell := Vector2i(6,3)
	park.select_habitat(park.construction.cell_world(water_cell))
	park.cash = 23
	park.place_facility("water")
	check(park.cash == 23 and park.welfare.facilities.is_empty(),"unaffordable facility is rejected")
	park.cash = balance
	park.place_facility("water")
	check(park.cash == balance-24 and park.welfare.facilities.get(water_cell) == "water","water facility purchased")
	park.place_facility("rest")
	check(park.cash == balance-24 and park.welfare.facilities.get(water_cell) == "water","duplicate facility cannot charge")
	park.select_habitat(park.construction.cell_world(rest_cell))
	park.place_facility("rest")
	check(park.cash == balance-44 and park.welfare.facilities.get(rest_cell) == "rest","rest facility purchased")
	check(park.construction_view.water_group.multimesh.instance_count == 1 and park.construction_view.rest_group.multimesh.instance_count == 1,"visible water and bed geometry created")
	park.toggle_facilities()
	park.exit_habitat()
	park.hunger[0] = 90.0
	var stayed := true
	for i in 600:
		park.step_animal(0,1.0/30)
		if park.habitats.region_at(park.construction.cell(park.animals[0].position)) < 0:
			stayed = false
	check(park.welfare.individuals[0].water >= 85 and stayed,"relocated animal routes to water within enclosure")
	park.welfare.individuals[0].energy = 20
	park.hunger[0] = 90
	for i in 600:
		park.step_animal(0,1.0/30)
	check(park.welfare.individuals[0].energy >= 85,"relocated animal uses rest facility")
	park.enter_habitat()
	park.choose_habitat_animal(1)
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	check(park.habitat_needs(0) == Vector2(25,100) and park.habitat_needs(1) == Vector2(25,100),"sharing increases social and reduces per-animal space")
	park.toggle_facilities()
	park.select_habitat(park.construction.cell_world(water_cell))
	park.remove_facility()
	check(not park.welfare.facilities.has(water_cell) and park.construction_view.water_group.multimesh.instance_count == 0,"facility removal updates simulation and visuals")
	park.exit_habitat()
	park.welfare.individuals[0].water = 20
	park.welfare.individuals[0].energy = 20
	park.hunger[0] = 90
	for i in 600:
		park.step_animal(0,1.0/30)
	check(park.welfare.individuals[0].energy >= 85 and park.welfare.individuals[0].water < 20,"missing water does not block rest")
	park.select_animal(0)
	park.hunger[0] = 0
	park.welfare.individuals[0].energy = 0
	park.welfare.individuals[0].health = 10
	park.welfare.individuals[0].stress = 99
	park.refresh()
	await process_frame
	await process_frame
	check(park.park_alert.text.begins_with("福利警告") and park.welfare_warning.text.contains("缺水槽"),"weak welfare and missing facility warning")
	check(park.welfare_panel.get_global_rect().end.y <= park.ui.get_child(1).get_global_rect().position.y,"long warning fits mobile panel")
	park.welfare.individuals[0].health = 53
	park.persist()
	park.queue_free()
	await process_frame
	var loaded: Node = load("res://Park.tscn").instantiate()
	loaded.save_path = file
	root.add_child(loaded)
	loaded.set_process(false)
	check(loaded.welfare.individuals[0].health == 53 and loaded.welfare.facilities.get(rest_cell) == "rest","welfare and facilities persisted")
	check(loaded.relocated == [true,true] and loaded.construction_view.rest_group.multimesh.instance_count == 1,"reload restores assignments and visual facility")
	loaded.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 04: %d failures" % failures)
	quit(0 if failures == 0 else 1)
