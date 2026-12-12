extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")

func healthy(park: Node):
	for i in park.animals.size():
		park.hunger[i]=100.0
		park.welfare.individuals[i]={"water":100.0,"energy":100.0,"health":100.0,"stress":0.0}
		park.population.records[i].cooldown=0.0

func aligned(park: Node) -> bool:
	var n: int=park.animals.size()
	return [park.players,park.hunger,park.eating,park.actions,park.relocated,park.brains,park.welfare.individuals,park.population.records].all(func(a): return a.size()==n)

func run():
	var file:="user://phase09-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var pop: RefCounted=park.population
	check(aligned(park) and pop.records.size()==2,"founder records and all runtime arrays aligned")
	check(pop.records[0].sex=="F" and pop.records[1].sex=="M" and pop.stage(pop.records[0])=="成年","founder sex and adult stage")
	check(not pop.conceive(0,1),"poor welfare or cooldown prevents breeding")
	healthy(park)
	park.animals[0].position=Vector3(-1,0,0)
	park.animals[1].position=Vector3(0,0,0)
	check(pop.compatible(0,1) and pop.room(0),"healthy unrelated opposite-sex adults share adequate enclosure")
	var age: float=pop.records[0].age
	park.clock.advance(1.0,park.simulate)
	check(pop.records[0].age==age,"pause prevents aging")
	for i in 24:
		pop.step(0.5)
		if not pop.records[0].pregnancy.is_empty():
			break
	check(not pop.records[0].pregnancy.is_empty(),"courtship leads to pregnancy")
	check(pop.records[0].pregnancy.child.parents==[1,2] and pop.pending_count()==3,"child stable identity and parents reserved")
	var child: Dictionary=pop.records[0].pregnancy.child
	var child_id: int=child.id
	check(child.genes.values().all(func(v):return v>=0.0 and v<=1.0),"bounded hereditary traits")
	check(not pop.conceive(0,1),"pregnant animal cannot conceive twice")
	park.select_animal(0)
	check(park.banner.text.contains("懷孕") and park.banner.text.contains("遺傳"),"inspect reproductive state and genes")
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.welfare_panel.get_global_rect().end.x<=820 and park.ui.get_child(0).get_global_rect().end.y<park.ui.get_child(1).get_global_rect().position.y,"mobile inspector layout")
	park.persist()
	var wait: float=pop.records[0].pregnancy.remaining
	var saved_cash: int=park.cash
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	pop=park.population
	check(aligned(park) and pop.records[0].pregnancy.child.id==child_id and is_equal_approx(pop.records[0].pregnancy.remaining,wait),"pregnancy and child identity restored")
	check(park.cash==saved_cash and pop.births==0,"reload does not duplicate births or charge cash")
	park.set_speed(0)
	pop.step(wait+0.01)
	check(pop.births==1 and park.animals.size()==3 and aligned(park),"live birth creates a third real animal")
	var index: int=pop.index_of(child_id)
	check(index>=0 and pop.stage(pop.records[index])=="幼年" and park.animals[index].scale.x<0.7,"newborn scaled and classified")
	check(park.players[index].has_animation("walk") and park.players[index].speed_scale==0,"juvenile uses real animations and obeys pause")
	check(park.safe_step(index,park.animals[index].position,park.animals[index].position),"birth within safe enclosure")
	check(pop.related(pop.records[0],pop.records[index]) and pop.related(pop.records[1],pop.records[index]),"parent-child kinship")
	check(not pop.room(0),"pending fourth animal exceeds starter breeding capacity")
	park.enter_habitat()
	park.choose_habitat_animal(1)
	park.cycle_habitat_animal(1)
	check(park.habitat_animal==index,"habitat selector cycles through new animal")
	park.exit_habitat()
	pop.records[index].age=2.0
	pop.apply_traits(index)
	check(pop.stage(pop.records[index])=="成年" and park.animals[index].scale.x>0.8,"juvenile grows to adult")
	healthy(park)
	pop.records[index].sex="M"
	check(not pop.compatible(0,index),"close relatives cannot breed")
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	pop=park.population
	index=pop.index_of(child_id)
	check(park.animals.size()==3 and aligned(park) and index==2 and pop.records[index].parents==[1,2],"three living animals and lineage restore intact")
	# Death while a different animal is selected and followed must remap indices.
	park.select_animal(index)
	park.set_view(true)
	pop.records[0].age=20.0
	pop.step(0.05)
	check(pop.deaths==1 and aligned(park) and pop.index_of(child_id)==1,"death removes individual and keeps identity")
	check(park.selected==1 and park.subject==1 and park.watching,"selected and followed animal remapped")
	check(park.brains.all(func(b):return b.companion<park.animals.size()),"no stale companion index")
	check(park.guests.views.all(func(v):return v.animals.all(func(i):return i<park.animals.size())),"guest viewing index refreshed")
	pop.records[0].age=20.0
	pop.records[1].age=20.0
	pop.step(0.05)
	check(aligned(park) and park.animals.is_empty() and not park.watching and park.selected<0,"empty park remains safe after deaths")
	park.enter_habitat()
	park.select_starter()
	park.transfer_animal()
	park.exit_habitat()
	park.set_view(true)
	park.simulate(0.1)
	check(not park.watching and park.animals.is_empty(),"empty park simulates and handles controls")
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	pop=park.population
	check(park.animals.is_empty() and aligned(park) and pop.deaths==3 and pop.births==1,"empty park and lifecycle history survive reload")
	park.cash=100
	park.recover_population()
	check(park.animals.size()==1 and aligned(park) and park.cash==55 and park.economy.acquisitions==45,"empty park recovery with accounted acquisition")
	check(pop.records[0].id>child_id,"recovery never reuses dead IDs")
	park.recover_population()
	check(park.animals.size()==2 and pop.records[0].sex!=pop.records[1].sex and park.cash==10,"recovery can restore breeding pair")
	park.queue_free()
	await process_frame
	# Validate the oviparous rule independently using the existing model as a test stand-in.
	DirAccess.remove_absolute(file)
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	pop=park.population
	pop.profiles["capybara"].mode="egg"
	park.cash=1000
	park.enter_construction()
	var a:=Vector2i(7,2)
	var corners: Array[Vector2i]=[a,Vector2i(13,2),Vector2i(13,6),Vector2i(7,6),a]
	park.build_plan=park.construction.path_preview(Vector2i(6,1),Vector2i(7,1))
	park.apply_construction()
	for i in 4:
		park.build_plan=park.construction.fence_preview(corners[i],corners[i+1])
		park.apply_construction()
	var gate:=Vector3i(7,2,0)
	park.build_plan=park.construction.gate_preview(park.construction.edge_center(gate))
	park.apply_construction()
	park.exit_construction()
	park.enter_habitat()
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	park.choose_habitat_animal(1)
	park.transfer_animal()
	park.exit_habitat()
	check(park.relocated==[true,true] and pop.room(0),"large expanded enclosure supports reproduction")
	healthy(park)
	check(pop.conceive(0,1),"generic egg-laying profile can conceive")
	pop.step(pop.profiles.capybara.gestation+0.1)
	check(pop.eggs.size()==1 and pop.egg_nodes.size()==1 and park.animals.size()==2,"egg deposited as visible separate object")
	check(pop.eggs[0].relocated and park.habitats.usable(park.habitats.region_at(park.construction.cell(pop.eggs[0].position))),"egg stays in relocated enclosure")
	# Move parents out; the egg itself must protect its enclosure.
	park.enter_habitat()
	park.select_starter()
	park.choose_habitat_animal(0)
	park.transfer_animal()
	park.choose_habitat_animal(1)
	park.transfer_animal()
	park.exit_habitat()
	park.enter_construction()
	park.build_plan=park.construction.demolition_preview(park.construction.edge_center(gate))
	park.apply_construction()
	check(park.construction.gates.has(gate),"egg alone protects habitat gate")
	park.exit_construction()
	var egg_id: int=pop.eggs[0].child.id
	var incubation: float=pop.eggs[0].remaining
	park.persist()
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	pop=park.population
	check(pop.eggs.size()==1 and pop.egg_nodes.has(egg_id) and is_equal_approx(pop.eggs[0].remaining,incubation),"egg timer and mesh restored")
	pop.step(incubation+0.1)
	check(pop.eggs.is_empty() and pop.egg_nodes.is_empty() and pop.births==1 and pop.index_of(egg_id)==2 and aligned(park),"egg hatches once into independent animal")
	check(park.relocated[2] and park.habitats.usable(park.habitats.region_at(park.construction.cell(park.animals[2].position))),"hatched animal belongs to egg enclosure even after parents moved")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 09: %d failures"%failures)
	quit(0 if failures==0 else 1)
