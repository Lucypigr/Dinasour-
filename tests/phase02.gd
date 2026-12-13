extends SceneTree

var failures := 0

func _initialize():
	call_deferred("run")

func check(ok: bool, title: String):
	print(("PASS " if ok else "FAIL ") + title)
	if not ok:
		failures += 1

func run():
	var model := preload("res://ParkConstruction.gd").new()
	var a := Vector2i(6,1) # immediately east of the original path
	var b := Vector2i(8,1)
	check(model.cell(model.cell_world(a)) == a and model.vertex(model.vertex_world(b)) == b,"grid round trip")
	var bill: Dictionary = model.path_preview(a,b)
	check(bill.valid and bill.price == 12 and bill.items.size() == 3,"road preview and exact price")
	check(model.paths.is_empty(),"preview has no side effects")
	check(not model.commit(bill,11) and model.paths.is_empty(),"insufficient funds rejected atomically")
	check(model.commit(bill,12) and model.paths.size() == 3,"confirm road")
	check(not model.commit(bill,100) and model.paths.size() == 3,"stale preview rejected")
	check(not model.path_preview(a,b).valid,"duplicate path cannot be purchased")
	var extension: Dictionary = model.path_preview(b,Vector2i(9,2))
	check(extension.valid and extension.price == 8,"extension charges new tiles only")
	check(not model.path_preview(Vector2i(0,0),a).valid,"starter habitat protected")
	check(not model.path_preview(Vector2i(0,-4),Vector2i(1,-4)).valid,"existing forest protected")
	check(not model.path_preview(Vector2i(25,1),Vector2i(26,1)).valid,"out of bounds rejected")
	check(not model.path_preview(Vector2i(-26,-26),Vector2i(25,25)).valid,"stroke limit")
	var f1 := Vector2i(6,2)
	var f2 := Vector2i(8,2)
	var fence: Dictionary = model.fence_preview(f1,f2)
	check(fence.valid and fence.price == 12,"fence preview and pricing")
	check(model.commit(fence,12) and model.fences.size() == 2,"fence alongside road")
	check(not model.fence_preview(Vector2i(7,1),Vector2i(7,2)).valid,"fence cannot sever road")
	check(not model.path_preview(Vector2i(6,1),Vector2i(6,2)).valid,"road cannot cross fence")
	var remove: Dictionary = model.demolition_preview(model.edge_center(Vector3i(6,2,0)))
	check(remove.valid and remove.kind == "remove_fence","select shared fence edge")
	check(model.commit(remove,0) and model.fences.size() == 1,"demolish without refund")
	check(not model.commit(remove,0),"stale demolition rejected")
	var copy := preload("res://ParkConstruction.gd").new()
	copy.restore(model.snapshot())
	check(copy.paths.size() == 3 and copy.fences.size() == 1,"construction data round trip")
	copy.restore({"paths":[Vector2i(100,1),Vector2i.ZERO,"bad"],"fences":[Vector3i(100,0,0),Vector3i(10,10,3)]})
	check(copy.paths.is_empty() and copy.fences.is_empty(),"invalid saved data ignored")

	var path := "user://phase02-test.cfg"
	DirAccess.remove_absolute(path)
	var park: Node = load("res://Park.tscn").instantiate()
	park.save_path = path
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	park.enter_construction()
	root.size = Vector2i(820,400)
	await process_frame
	await process_frame
	var bottom: Control = park.ui.get_child(1)
	check(bottom.get_global_rect().end.x <= 820 and bottom.get_global_rect().position.y > 200,"construction HUD fits mobile landscape")
	check(park.build_mode == "path" and park.construction_view.grid.visible and not park.watching,"construction enters overhead with grid")
	var original: int = park.cash
	park.camera_control.center = Vector3(15,0,4.2)
	park.camera_control.apply_overview()
	park.tap(park.camera.unproject_position(model.cell_world(a)))
	park.tap(park.camera.unproject_position(model.cell_world(b)))
	check(park.cash == original and park.construction.paths.is_empty() and park.build_plan.price == 12,"game preview does not charge")
	park.cancel_construction()
	check(park.build_plan.is_empty() and park.cash == original,"cancel does not charge")
	park.construction_tap(model.cell_world(a))
	park.construction_tap(model.cell_world(b))
	park.apply_construction()
	check(park.cash == original-12 and park.ledger[2] == 12 and park.construction.paths.size() == 3,"confirm updates cash ledger and model")
	park.apply_construction()
	check(park.cash == original-12,"double confirm cannot charge")
	check(park.construction_view.groups.path.multimesh.instance_count == 3+park.construction.entrance_cells.size(),"road geometry instantiated")
	park.select_build_mode("fence")
	park.construction_tap(model.vertex_world(f1))
	park.construction_tap(model.vertex_world(f2))
	park.apply_construction()
	check(park.cash == original-24 and park.construction_view.groups.rail.multimesh.instance_count == 4,"fence geometry and payment")
	park.select_build_mode("remove")
	park.construction_tap(model.edge_center(Vector3i(6,2,0)))
	park.apply_construction()
	check(park.cash == original-24 and park.construction.fences.size() == 1,"demolition no refund")
	park.exit_construction()
	check(not park.construction_view.grid.visible and park.build_mode.is_empty(),"exit restores management mode")
	park.queue_free()
	await process_frame
	var restored: Node = load("res://Park.tscn").instantiate()
	restored.save_path = path
	root.add_child(restored)
	restored.set_process(false)
	check(restored.cash == original-24 and restored.construction.paths.size() == 3 and restored.construction.fences.size() == 1,"save and reload park construction")
	check(restored.animals.size() == 2 and restored.construction_view.groups.path.multimesh.instance_count == 3+restored.construction.entrance_cells.size(),"reload creates model geometry and retains animals")
	restored.queue_free()
	await process_frame
	DirAccess.remove_absolute(path)
	print("Phase 02: %d failures" % failures)
	quit(0 if failures == 0 else 1)
