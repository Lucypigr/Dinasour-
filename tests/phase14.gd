extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func new_park(file: String) -> Node:
	var p: Node=load("res://Park.tscn").instantiate()
	p.save_path=file
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func run():
	var f: String="user://phase14-test.cfg"
	DirAccess.remove_absolute(f)
	var p: Node=new_park(f)
	var a: Node=p.habitat_art
	check(a.items.is_empty() and a.get_child_count()>4,"original starter landscape added without artificial facilities")
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(p.audio_button.get_global_rect().end.x<820 and p.art_button.get_global_rect().end.x<820,"toolbar fits mobile landscape")
	p.toggle_audio()
	check(p.audio_park.enabled and p.audio_park.player.stream.data.size()==352800 and p.audio_park.player.playing,"original synthesized sound loop works")
	p.toggle_audio()
	check(not p.audio_park.enabled and not p.audio_park.player.playing,"audio can be muted")
	p.cash=3000
	var m: Node=p.market
	m.open()
	m.select_species("triceratops")
	check(m.quick_build() and m.buy(),"build herbivore habitat")
	m.close()
	var i: int=p.animals.size()-1
	var id: int=p.crisis.home_id(i)
	var free: Array=[]
	for cell in p.habitats.regions[id].cells:
		if a.free_cell(cell): free.append(cell)
	check(free.size()>=7,"enclosure has available scenic tiles")
	a.open()
	a.tap(p.construction.cell_world(free[0]))
	check(a.target==free[0] and p.art_button.disabled,"tap chooses habitat cell")
	var before: int=p.cash
	check(a.paint("jungle",free[0]) and p.cash==before-28 and a.groups.jungle.multimesh.instance_count==p.habitats.regions[id].cells.size(),"paint entire jungle habitat and render tiles")
	check(not a.paint("jungle",free[0]),"duplicate terrain cannot charge")
	check(a.paint("desert",free[0]) and a.groups.jungle.multimesh.instance_count==0 and a.groups.desert.multimesh.instance_count>0,"replace terrain without overlapping layers")
	check(a.paint("alpine",free[0]) and a.groups.alpine.multimesh.instance_count>0,"alpine surface")
	check(a.paint("grass",free[0]) and a.terrain.is_empty(),"restore grass surface")
	check(a.paint("jungle",free[0]),"repaint for persistence")
	check(not a.place("tree",p.habitats.regions[id].entries[0]),"cannot block entrance")
	check(not a.place("rock",p.welfare.facilities.keys()[0]),"cannot overlap water/rest")
	before=p.cash
	check(a.place("feeder",free[0]) and p.cash==before-25 and a.nodes.has(free[0]),"herbivore enrichment creates actual model")
	check(not a.place("pond",free[0]),"cannot overlap scenery")
	check(a.place("log",free[1]) and a.place("ball",free[2]) and a.place("tree",free[3]) and a.place("rock",free[4]) and a.place("pond",free[5]) and a.place("shelter",free[6]),"all seven props have geometry")
	# The pond batches rocks and plants into its bank. Inspect rendered surfaces,
	# including the adjacent shelter that the old child count never inspected.
	check(a.nodes.size()==7,"all placed models retained")
	var edge:=a.nodes[free[5]].get_node_or_null("PondEdge") as MeshInstance3D
	var water:=a.nodes[free[5]].get_node_or_null("PondWater") as MeshInstance3D
	var roof:=a.nodes[free[6]].get_node_or_null("structure_roof") as MeshInstance3D
	check(edge!=null and edge.mesh!=null and edge.mesh.get_faces().size()>80*4*6 and edge.get_aabb().size.y>.12 and edge.get_active_material(0).shader==preload("res://art/bank.gdshader"),"planted pond bank extends above basin")
	check(water!=null and water.mesh!=null and water.mesh.get_faces().size()>=80*3 and water.get_active_material(0).shader==preload("res://art/pond.gdshader"),"pond water surface and shader")
	check(roof!=null and roof.mesh!=null and roof.mesh.get_faces().size()>0 and roof.is_visible_in_tree(),"shelter roof visual geometry")
	check(a.compatible("feeder",i) and not a.compatible("log",i),"herbivore uses species-appropriate enrichment")
	p.animals[i].position=p.cell_slot(i,free[0])
	p.hunger[i]=90
	var w: Dictionary=p.welfare.individuals[i]
	w.water=95; w.energy=95; w.stress=50
	p.brains[i].reset()
	p.decide_animal(i)
	check(p.brains[i].intent=="enrich" and p.brains[i].resource==free[0],"animal AI selects closest suitable enrichment")
	p.brains[i].waypoints.clear()
	var stress: float=w.stress
	check(p.behavior_tick(i,1)=="enrich" and w.stress<stress,"enrichment reduces stress without granting food")
	p.behavior_tick(i,3.1)
	check(a.uses==1 and p.brains[i].enrichment_cooldown>0,"interaction completes and enters cooldown")
	p.hunger[i]=10
	p.brains[i].reset()
	p.decide_animal(i)
	check(p.brains[i].intent=="food","basic need takes priority over play")
	check(a.remove(free[2]) and not a.items.has(free[2]),"remove scenery")
	a.close()
	p.persist()
	p.queue_free()
	await process_frame
	p=new_park(f)
	a=p.habitat_art
	check(a.items.size()==6 and a.terrain.size()>0 and a.uses==1 and a.nodes.size()==6,"terrain, props and interactions restored")
	check(not p.audio_park.enabled,"audio requires user interaction on reload")
	for species in ["elephant","tiger","brachiosaurus","spinosaurus"]:
		var model: Node3D=p.create_animal_visual(p,1.0,species)
		var player: AnimationPlayer=model.get_meta("animation_player")
		var clips: bool=player.has_animation("idle") and player.has_animation("walk") and player.has_animation("eat")
		var shader:=false
		for mesh in model.find_children("*","MeshInstance3D",true,false):
			if mesh.material_override is ShaderMaterial: shader=true
		var meshes:=model.find_children("*","MeshInstance3D",true,false)
		var native_rig:bool=not model.find_children("*","Skeleton3D",true,false).is_empty() and model.get_meta("motion_sources").idle=="native" and (meshes.size()>1 or (species=="brachiosaurus" and meshes.size()==1 and meshes[0].skin!=null))
		check(clips and ((shader and meshes.size()>20) or native_rig),"upgraded model and animations "+species)
		model.queue_free()
	p.queue_free()
	await process_frame
	print("Phase 14 art failures: ",failures)
	quit(failures)
