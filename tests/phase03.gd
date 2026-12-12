extends SceneTree

var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool,label: String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok:
		failures += 1

func rectangle(model: RefCounted,a: Vector2i,b: Vector2i):
	var vertices := [a,Vector2i(b.x,a.y),b,Vector2i(a.x,b.y),a]
	for i in 4:
		var plan: Dictionary = model.fence_preview(vertices[i],vertices[i+1])
		check(model.commit(plan,10000),"rectangle fence side")

func build_game(park: Node,plan: Dictionary):
	park.build_plan = plan
	park.apply_construction()

func run():
	var model := preload("res://ParkConstruction.gd").new()
	var map := preload("res://ParkHabitatMap.gd").new(model)
	var a := Vector2i(6,2)
	var b := Vector2i(8,4)
	var gate := Vector3i(6,2,0)
	check(model.commit(model.fence_preview(a,Vector2i(8,2)),100),"open fence build")
	map.rebuild()
	check(map.regions.is_empty(),"open fence is not a habitat")
	for pair in [[Vector2i(8,2),b],[b,Vector2i(6,4)],[Vector2i(6,4),a]]:
		check(model.commit(model.fence_preview(pair[0],pair[1]),100),"finish enclosure edge")
	map.rebuild()
	var id := map.region_at(a)
	check(map.regions.size() == 1 and id >= 0 and map.regions[id].area == 16,"closed rectangle area 16 square meters")
	check(not map.usable(id),"closed habitat needs a gate")
	var plan := model.gate_preview(model.edge_center(gate))
	check(plan.valid and plan.price == 8,"gate preview cost")
	check(not model.commit(plan,7) and model.gates.is_empty(),"insufficient gate funds rejected")
	check(model.commit(plan,8) and model.fences.has(gate) and model.gates.has(gate),"gate remains animal barrier")
	map.rebuild()
	check(not map.usable(id),"gate without outside path is unusable")
	check(model.commit(model.path_preview(Vector2i(6,1),Vector2i(6,1)),4),"outside path")
	map.rebuild()
	id = map.region_at(a)
	check(map.usable(id),"connected gate makes habitat usable")
	check(not map.neighbors(a).has(Vector2i(6,1)),"closed gate blocks animal movement")
	check(map.route(a,Vector2i(7,3)).size() == 3,"inside route uses cardinal steps")
	check(map.route(a,Vector2i(6,1)).is_empty(),"route cannot escape habitat")
	rectangle(model,Vector2i(10,2),Vector2i(12,4))
	map.rebuild()
	check(map.regions.size() == 2 and map.region_at(Vector2i(10,2)) != id,"two independent enclosures")
	var restored_model := preload("res://ParkConstruction.gd").new()
	restored_model.restore(model.snapshot())
	check(restored_model.gates.has(gate) and restored_model.fences.size() == 16,"gate saved with fences")
	var remove := model.demolition_preview(model.edge_center(gate))
	check(model.commit(remove,0) and not model.gates.has(gate),"demolish also removes gate")
	map.rebuild()
	check(map.regions.size() == 1 and map.region_at(a) == -1,"opening perimeter removes region")

	var save := "user://phase03-test.cfg"
	DirAccess.remove_absolute(save)
	var park: Node = load("res://Park.tscn").instantiate()
	park.save_path = save
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	park.enter_construction()
	var old_cash: int = park.cash
	var corners := [a,Vector2i(8,2),b,Vector2i(6,4),a]
	for i in 4:
		build_game(park,park.construction.fence_preview(corners[i],corners[i+1]))
	build_game(park,park.construction.path_preview(Vector2i(6,1),Vector2i(6,1)))
	park.select_build_mode("gate")
	park.construction_tap(park.construction.edge_center(gate))
	check(park.build_plan.valid and park.build_plan.price == 8,"game gate selection")
	park.apply_construction()
	check(park.cash == old_cash-60 and park.ledger[2] == 60,"construction and gate costs counted")
	check(park.construction_view.gate_group.multimesh.instance_count == 1,"visible gate geometry")
	park.exit_construction()
	park.enter_habitat()
	root.size = Vector2i(820,400)
	await process_frame
	await process_frame
	var bottom: Control = park.ui.get_child(1)
	check(bottom.get_global_rect().end.x <= 820,"habitat HUD fits 820x400")
	park.camera_control.center = park.construction.cell_world(a)
	park.camera_control.apply_overview()
	park.tap(park.camera.unproject_position(park.construction.cell_world(a)))
	check(park.destination_valid() and park.construction_view.habitat_group.multimesh.instance_count == 4,"tap selects and highlights habitat")
	park.transfer_animal()
	check(park.relocated[0] and not park.relocated[1] and park.habitats.region_at(park.construction.cell(park.animals[0].position)) >= 0,"transfer one individual")
	check(park.animals[1].position.x < 6,"other animal stays in original habitat")
	park.feed_habitat()
	check(park.cash == old_cash-72 and park.habitat_food.get(a,0) == 3 and park.ledger[3] == 12,"local food purchase")
	park.hunger[0] = 20.0
	var stayed_inside := true
	var original_region: int = park.destination_id()
	for j in 300:
		park.step_animal(0,1.0/30.0)
		if park.habitats.region_at(park.construction.cell(park.animals[0].position)) != original_region:
			stayed_inside = false
	check(stayed_inside,"animal movement stays inside enclosure")
	check(park.hunger[0] > 20 and park.habitat_food.get(a,0) < 3,"relocated animal eats local food")
	check(park.stock == 0,"new habitat does not consume original feed")
	park.exit_habitat()
	park.enter_construction()
	park.select_build_mode("remove")
	var current_cash: int = park.cash
	build_game(park,park.construction.demolition_preview(park.construction.edge_center(gate)))
	check(park.construction.gates.has(gate) and park.cash == current_cash and park.relocated[0],"occupied habitat cannot lose gate")
	build_game(park,park.construction.demolition_preview(park.construction.cell_world(Vector2i(6,1))))
	check(park.construction.paths.has(Vector2i(6,1)),"occupied habitat cannot lose access road")
	var saved_stock: int = park.habitat_food.get(a,0)
	park.persist()
	park.queue_free()
	await process_frame
	var loaded: Node = load("res://Park.tscn").instantiate()
	loaded.save_path = save
	root.add_child(loaded)
	loaded.set_process(false)
	check(loaded.relocated[0] and loaded.habitats.usable(loaded.habitats.region_at(loaded.construction.cell(loaded.animals[0].position))),"reload preserves assignment")
	check(loaded.habitat_food.get(a,0) == saved_stock and loaded.construction.gates.has(gate),"reload preserves food and gate")
	loaded.enter_habitat()
	loaded.select_starter()
	loaded.transfer_animal()
	check(not loaded.relocated[0] and loaded.animals[0].position.x < 6,"return animal to original habitat")
	loaded.exit_habitat()
	loaded.enter_construction()
	build_game(loaded,loaded.construction.demolition_preview(loaded.construction.edge_center(gate)))
	check(not loaded.construction.gates.has(gate) and loaded.habitats.regions.is_empty(),"empty habitat may be demolished")
	loaded.queue_free()
	await process_frame
	DirAccess.remove_absolute(save)
	print("Phase 03: %d failures" % failures)
	quit(0 if failures == 0 else 1)
