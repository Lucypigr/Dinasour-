extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func make_park(file: String) -> Node:
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func run():
	root.size=Vector2i(820,400)
	var file:="user://phase17-terrain.cfg"
	if OS.get_environment("XDG_DATA_HOME").is_empty() or FileAccess.file_exists(file):
		push_error("Phase 17 requires isolated fresh data directory")
		quit(1)
		return
	var p:=make_park(file)
	p.cash=3000
	var d: RefCounted=p.construction
	var t: Node=p.terrain_editor
	var c:=Vector2i(17,17)
	var pos: Vector3=d.cell_world(c)
	check(d.elevations.is_empty() and p.ground.visible and d.height_at(pos)==0,"legacy flat terrain")
	var cash: int=p.cash
	check(t.sculpt(c,"raise") and p.cash==cash-4 and p.ledger[2]==4,"raise atomic charge")
	check(is_equal_approx(d.height_at(pos),.5) and not p.ground.visible and t.mesh_view.mesh!=null,"height and actual replacement mesh")
	var mesh: ArrayMesh=t.mesh_view.mesh
	check(mesh.get_surface_count()==1 and mesh.surface_get_array_len(0)<28000 and mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL][0].y>.9,"indexed bounded ground mesh with upward normals")
	check(is_equal_approx(d.height_at(d.vertex_world(c)-Vector3(1,0,1)),0.0),"triangular interpolation exact")
	check(not d.path_preview(c,c).valid and not d.commit({"kind":"path","items":[c],"valid":true,"price":4},p.cash),"road preview and commit reject slope")
	check(not d.fence_preview(c,c+Vector2i.RIGHT).valid,"fence rejects altered terrain")
	check(t.sculpt(c,"raise") and d.height_at(pos)==1.0,"second elevation")
	cash=p.cash
	check(not t.sculpt(c,"raise") and p.cash==cash,"steep cliff denied with no charge")
	check(t.sculpt(c,"raise",true) and d.height_at(pos)==1.5,"wide brush permits higher gradual terrain")
	check(d.valid_slope(d.elevations),"all neighbor slopes bounded")
	check(not t.sculpt(Vector2i.ZERO,"lower"),"starter area protected")
	check(not t.sculpt(Vector2i(-26,-26),"lower",false) or d.level(Vector2i(-26,-26))==0,"outer boundary remains flat")
	var flat:=Vector2i(21,21)
	check(d.commit(d.path_preview(flat,flat),p.cash),"flat road allowed")
	check(not t.sculpt(flat,"lower") and d.flat_cell(flat),"existing road protected")
	var edge:=Vector3i(22,19,0)
	check(d.commit(d.fence_preview(Vector2i(22,19),Vector2i(23,19)),p.cash),"flat fence allowed")
	check(not t.sculpt(Vector2i(22,19),"raise") and d.fences.has(edge),"existing fence protected")
	var valley:=Vector2i(-17,17)
	check(t.sculpt(valley,"lower") and d.height_at(d.cell_world(valley))==-.5,"valley below original ground")
	p.habitat_art.open()
	p.habitat_art.category=3
	p.habitat_art.tap(d.cell_world(c))
	check(t.marker.visible and p.habitat_art.details().contains("1.5"),"terrain brush selection and height display")
	await process_frame
	await process_frame
	check(p.buttons.get_parent().get_global_rect().end.x<=820,"terrain mobile width")
	p.camera_control.center=pos
	p.camera_control.apply_overview()
	var screen: Vector2=p.camera.unproject_position(d.grounded(pos))
	var picked: Vector3=p.camera_control.project_ground(screen)
	check(picked.distance_to(d.grounded(pos))<.02,"screen picking matches raised terrain")
	p.habitat_art.close()
	check(not t.marker.visible,"brush clears on close")
	# Animal movement follows interpolated ground height.
	p.animals[0].position=d.grounded(pos)
	p.relocated[0]=true
	p.brains[0].speed=1.2
	# Habitat logic normally restricts movement; direct grounding is also applied after edits.
	check(p.animals[0].position.y==d.height_at(pos),"animal ground sample matches mesh")
	p.animals[0].position=p.starter_birth_slot(0)
	p.relocated[0]=false
	var outdoor:=Vector2i(-18,10)
	check(p.habitat_art.place("tree",outdoor) and p.habitat_art.nodes.has(outdoor),"garden decoration allowed outside habitats")
	check(not p.habitat_art.place("ball",outdoor+Vector2i.RIGHT),"enrichment remains habitat-only")
	check(not t.sculpt(outdoor,"raise"),"occupied garden plot protected")
	p.build_mode="path"
	p.build_anchored=false
	p.construction_tap(d.cell_world(outdoor))
	check(not p.build_plan.valid,"road preview cannot overlap outdoor decoration")
	p.exit_construction()
	p.market.open()
	p.market.select_species("triceratops")
	check(p.market.quick_build() and p.market.buy(),"existing quick build and animal purchase work with terrain")
	p.market.close()
	var animal_index: int=p.animals.size()-1
	var region_id: int=p.habitats.region_at(d.cell(p.animals[animal_index].position))
	var interior: Variant=null
	for candidate in p.habitats.regions[region_id].cells:
		if t.plan(candidate,"raise").size()==4:
			interior=candidate
			break
	check(interior!=null,"sculptable interior in real enclosure")
	if interior!=null:
		check(t.sculpt(interior,"raise") and p.habitat_art.paint("desert",interior),"raised habitat retains painted biome")
		check(t.mesh_view.mesh.get_surface_count()==2,"biome material follows sloped terrain")
		check(p.habitat_art.biome_fit(animal_index)==40.0,"species has measurable terrain preference")
		check(p.habitat_art.paint("jungle",interior) and p.habitat_art.biome_fit(animal_index)==100.0,"appropriate biome improves suitability")
		var start: Vector3=d.grounded(d.cell_world(interior)-Vector3(.6,0,0))
		p.animals[animal_index].position=start
		p.brains[animal_index].speed=1.2
		var dest: Vector3=d.cell_world(interior)+Vector3(.6,0,0)
		p.move_animal(animal_index,dest,.2)
		var actual: Vector3=p.animals[animal_index].position
		check(actual.x>start.x and is_equal_approx(actual.y,d.height_at(actual)),"animal walks along terrain surface in enclosure")
		check(not p.habitat_art.place("rock",interior),"sloped cell rejects scenery")
		var w: RefCounted=load("res://ParkWelfare.gd").new(2)
		w.individuals[0].stress=0.0
		w.individuals[1].stress=0.0
		w.advance(0,1,100,100,100,true,true,false,100,40)
		w.advance(1,1,100,100,100,true,true,false,100,100)
		check(w.individuals[0].stress>w.individuals[1].stress,"biome preference affects comfort gradually")
	var saved: Dictionary=d.elevations.duplicate()
	p.persist()
	p.queue_free()
	await process_frame
	p=make_park(file)
	d=p.construction
	t=p.terrain_editor
	check(d.elevations==saved and not p.ground.visible and t.mesh_view.mesh!=null,"saved terrain and mesh restored")
	check(d.paths.has(flat) and d.fences.has(edge),"structures preserved during terrain restore")
	check(p.habitat_art.items.has(outdoor) and p.habitat_art.nodes.has(outdoor),"outdoor decoration restored")
	check(t.sculpt(valley,"flat") and d.height_at(d.cell_world(valley))==0,"flatten restores valley")
	var copy: RefCounted=load("res://ParkConstruction.gd").new()
	copy.restore({"paths":[],"fences":[],"gates":[]})
	check(copy.elevations.is_empty(),"old save defaults flat")
	copy.restore({"elevations":{Vector2i.ZERO:4,Vector2i(12,12):999}})
	check(copy.elevations.is_empty(),"malformed/protected saved heights discarded")
	p.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 17 terrain: %d failures"%failures)
	quit(failures)
