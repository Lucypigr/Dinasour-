extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path="user://phase11-test.cfg"
	DirAccess.remove_absolute(park.save_path)
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var landscape: Node
	for n in park.get_children():
		if n.get_script()==preload("res://ParkLandscape.gd"): landscape=n
	check(is_instance_valid(landscape) and landscape.groups.size()>6 and landscape.groups.size()<50,"landscape uses bounded draw batches")
	var num:=0
	for group in landscape.groups.values():
		for entry in group.entries:num+=entry.group.multimesh.instance_count
	check(num>250,"woodland and entry are populated")
	var old: bool=park.sun.shadow_enabled
	park.toggle_shadows()
	check(park.sun.shadow_enabled!=old and park.shadow_button.text.contains("陰影"),"mobile shadow switch")
	park.toggle_shadows()
	park.fit_park()
	check(not park.watching and park.camera_control.overview_size>=14,"fit camera starter park")
	var m: Node=park.market
	var cash: int=park.cash
	var animals: int=park.animals.size()
	m.open()
	for key in m.SPECIES:
		m.select_species(key)
		check(m.preview_key==key and is_instance_valid(m.preview_model) and m.preview_model.get_parent()==m.preview_root and m.preview_model.get_meta("animation_player").has_animation("idle"),"actual preview "+key)
	check(park.cash==cash and park.animals.size()==animals and park.players.size()==animals,"preview never creates animal records or transactions")
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(m.panel.get_global_rect().end.x<=820 and m.panel.get_global_rect().end.y<=294 and m.preview_view.size.x>=190,"landscape market and preview fit")
	park.cash=1000
	m.select_species("trex")
	check(m.quick_build(),"quick build enclosure")
	check(park.construction_view.landscape_tiles.multimesh.instance_count>0 and park.construction_view.formal_count("platformer/fence-low-straight")>0 and park.construction_view.formal_count("surface:pavers")>0,"enclosure landscape and fence geometry visible")
	check(m.buy(),"buy animal in decorated habitat")
	m.close()
	park.fit_park()
	check(park.camera_control.center.x>park.construction.cell_world(park.entrance.start).x and park.camera_control.overview_size>16,"fit camera includes expansion")
	check(park.construction_view.landscape_tiles.multimesh.instance_count==park.habitats.regions[0].cells.size(),"decor uses only enclosure cells")
	var snapshot: Dictionary=park.construction.snapshot()
	park.construction_view.rebuild()
	check(park.construction.snapshot()==snapshot,"decor refresh does not alter gameplay topology")
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path="user://phase11-test.cfg"
	root.add_child(park)
	park.set_process(false)
	check(park.animals.size()==3 and park.construction_view.landscape_tiles.multimesh.instance_count>0,"decor and animals restored from save")
	print("Phase 11 visual failures: ",failures)
	park.queue_free()
	await process_frame
	quit(failures)
