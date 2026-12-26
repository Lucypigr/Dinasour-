extends SceneTree
## Catch missing vertex colors, clipped mobile HUD and exploded transit batches.
const Slots = preload("res://ParkSaveSlots.gd")
var failures := 0

func _initialize():
	call_deferred("run")

func check(condition: bool, message: String):
	if not condition:
		failures += 1
	print("PASS " if condition else "FAIL ",message)

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():
		quit(2)
		return
	var id := Slots.import_slot(FileAccess.get_file_as_string("res://docs/phase33/demo.pond"))
	check(not id.is_empty(),"import Phase 33 demo")
	if id.is_empty():
		quit(1)
		return
	var park = load("res://Park.tscn").instantiate()
	park.save_path = Slots.path(id)
	root.add_child(park)
	park.guide.dismiss()
	park.set_speed(0)
	var starter = park.get_node_or_null("StarterBedding")
	check(starter!=null and starter.mesh is ArrayMesh and starter.mesh==park.construction_view.rest_group.multimesh.mesh,"starter and buildable beds share woven surface")
	var t = park.transport
	check(t.routes.size()==4 and t.visual.size()==4,"restore all four services")
	check(t.geometry.get_child_count()==t.routes.size()+t.visual.size(),"one stationary batch per route")
	for vehicle in t.visual.values():
		var m = vehicle.get_child(0)
		check(vehicle.get_child_count()==1 and m.mesh.get_surface_count()==1 and m.mesh.get_aabb().has_volume(),"one nonempty mesh per vehicle")
	for size in [Vector2i(844,390),Vector2i(390,844)]:
		root.size = size
		for i in 6:
			await process_frame
		var visible_height:float = park.ux.bottom.get_global_rect().position.y-park.ui.get_child(0).get_global_rect().end.y
		check(visible_height>size.y*.45,"clear idle viewport "+str(size))
		check(park.ux.scroll.get_global_rect().position.x>=park.ux.cat_scroll.get_global_rect().end.x,"supplies beside categories "+str(size))
	for size in [Vector2i(390,844),Vector2i(320,640),Vector2i(430,932)]:
		root.size=size
		for scale in 3:
			park.ux.set_scale(scale)
			for i in 8:
				await process_frame
			var bounds:Rect2=park.ux.cat_scroll.get_global_rect()
			var fits:bool=bounds.end.x<=size.x and park.ux.scroll.get_global_rect().end.x<=size.x
			for item in park.ux.category_buttons.values():
				fits= fits and bounds.encloses(item.get_global_rect()) and item.size.y>=44
			check(fits,"all categories visible "+str(size)+" scale "+str(scale))
	park.ux.set_scale(0)
	root.size=Vector2i(390,844)
	for i in 8:
		await process_frame
	var initial_x:float=park.ux.category_buttons.manage.get_global_rect().get_center().x
	for menu in ["animal","manage"]:
		park.ux.open_category(menu)
		for i in 8:
			await process_frame
		var target:Rect2=park.ux.category_buttons.manage.get_global_rect()
		check(absf(target.get_center().x-initial_x)<2,"stable category column "+menu)
		var catalog:Rect2=park.ux.scroll.get_global_rect()
		var count:=0
		var enclosed:=catalog.end.x<=root.size.x and catalog.end.y<=root.size.y
		for item in park.buttons.get_children():
			if item.visible:
				count+=1
				enclosed=enclosed and catalog.encloses(item.get_global_rect())
		check(enclosed and count>=4,"visible subcategory "+menu+" "+str(count))
	park.ux.category_back.pressed.emit()
	for i in 6:
		await process_frame
	check(park.ux.category=="" and not park.ux.category_back.visible,"return to supplies")
	var stage:=Node3D.new()
	root.add_child(stage)
	for key in preload("res://ParkSpecies.gd").DATA:
		var body:Node3D=park.create_animal_visual(stage,1,key)
		var colored:=false
		var missing:=false
		for piece:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
			if not piece.mesh is ArrayMesh:
				continue
			for n in piece.mesh.get_surface_count():
				if not (piece.mesh.surface_get_format(n)&Mesh.ARRAY_FORMAT_COLOR):
					continue
				colored=true
				var mat:=piece.get_active_material(n) as StandardMaterial3D
				if mat and not mat.vertex_color_use_as_albedo:
					missing=true
		if colored or key in ["lion","zebra","green_iguana"]:
			check(colored and not missing,"coat "+key)
		body.free()
	quit(1 if failures else 0)
