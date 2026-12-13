extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1

func _initialize():
	call_deferred("run")

func run():
	var file:="user://phase06-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var staff: Node=park.staff
	check(staff.workers.is_empty() and not staff.prep_built and staff.wage_spent==0,"legacy park has no automatic expenses")
	park.enter_staff()
	park.cash=5
	park.hire_staff()
	check(staff.workers.is_empty() and park.cash==5,"insufficient hire funds")
	park.cash=1000
	park.hire_staff()
	check(staff.workers.size()==1 and park.cash==970 and staff.wage_spent==30,"hire creates visible paid employee")
	park.build_staff_room("prep")
	park.build_staff_room("rest")
	check(staff.prep_built and staff.rest_built and park.cash==895 and park.ledger[2]==75,"staff rooms built with cost accounting")
	check(staff.geometry_root.find_children("*","MeshInstance3D",true,false).size()>=8,"both staff buildings have 3D geometry")
	park.build_staff_room("prep")
	check(park.cash==895,"duplicate room not charged")
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.ui.get_child(1).get_global_rect().end.x<=820,"staff HUD fits mobile landscape")
	park.assign_staff("starter")
	check(staff.workers[0].zone=="starter","assign original enclosure")
	park.exit_staff()
	park.choose(0)
	park.build()
	var w: Dictionary=staff.workers[0]
	var route: Array=staff.route(staff.PREP,Vector2i(1,0))
	check(route.has(Vector2i(-3,1)) and route.has(staff.STARTER_GATE),"staff route uses original designated gate")
	check(not staff.allowed(Vector2i(-2,1),Vector2i(-2,0)),"other starter fence blocks staff")
	var saw_prep:=false
	var saw_gate:=false
	var starting_cash: int=park.cash
	for i in 1500:
		staff.step(1.0/30)
		saw_prep=saw_prep or w.state=="prep"
		saw_gate=saw_gate or staff.starter_open
		if park.stock>=3:
			break
	check(saw_prep and saw_gate and park.stock==3,"keeper prepares food and enters starter gate before delivery")
	check(park.cash==starting_cash-12 and park.ledger[3]==12,"one food delivery charges once")
	staff.waste_clock=23.99
	staff.step(0.1)
	check(not staff.waste.is_empty() and staff.waste_group.multimesh.instance_count>0,"animals produce visible waste")
	check(staff.cleanliness(0)<100,"waste lowers enclosure cleanliness")
	for i in 1200:
		staff.step(1.0/30)
		if staff.waste.is_empty():
			break
	check(staff.waste.is_empty() and staff.cleanliness(0)==100,"keeper cleans waste through task system")
	w.energy=20
	staff.release(w)
	var rested:=false
	for i in 1200:
		staff.step(1.0/30)
		rested=rested or w.state=="rest"
		if w.energy>=95:
			break
	check(rested and w.energy>=95,"tired worker travels to rest room and recovers")
	w.pay=59.9
	var wage_before: int=staff.wage_spent
	park.cash=0
	staff.step(0.2)
	check(w.debt==12 and w.state=="unpaid" and park.cash==0,"unpaid employee stops without negative cash")
	check(not staff.dismiss(0),"dismissal cannot evade wages")
	park.cash=1000
	staff.step(0.1)
	check(w.debt==0 and staff.wage_spent==wage_before+12 and park.cash==988,"outstanding wage settled once")
	# Build dynamic enclosure with deliberately disconnected exterior path.
	park.enter_construction()
	var a:=Vector2i(8,2)
	var b:=Vector2i(10,4)
	var corners: Array[Vector2i]=[a,Vector2i(10,2),b,Vector2i(8,4),a]
	for i in 4:
		park.build_plan=park.construction.fence_preview(corners[i],corners[i+1])
		park.apply_construction()
	park.build_plan=park.construction.path_preview(Vector2i(8,1),Vector2i(8,1))
	park.apply_construction()
	var gate:=Vector3i(8,2,0)
	park.build_plan=park.construction.gate_preview(park.construction.edge_center(gate))
	park.apply_construction()
	park.exit_construction()
	check(staff.route(staff.SPAWN,a).is_empty(),"isolated access road does not allow teleporting")
	park.enter_habitat()
	park.choose_habitat_animal(0)
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	park.toggle_facilities()
	var water_cell:=Vector2i(9,3)
	park.select_habitat(park.construction.cell_world(water_cell))
	park.place_facility("water")
	park.exit_habitat()
	park.enter_staff()
	park.select_staff_zone(park.construction.cell_world(a))
	check(w.zone==a,"tap assigns dynamic enclosure")
	park.exit_staff()
	for i in 300: staff.step(1.0/30)
	check(park.habitat_food.is_empty() and w.state=="blocked","unreachable enclosure cannot be supplied and shows blocked state")
	park.enter_construction()
	park.build_plan=park.construction.path_preview(Vector2i(6,1),Vector2i(8,1))
	park.apply_construction()
	park.exit_construction()
	check(not staff.route(staff.SPAWN,a).is_empty(),"connected road enables staff access")
	check(staff.allowed(Vector2i(8,1),a) and not park.safe_step(0,park.construction.cell_world(a),park.construction.cell_world(Vector2i(8,1))),"gate access is staff-only")
	var saw_dynamic_gate:=false
	var all_steps_safe:=true
	var prev: Vector2i=park.construction.cell(w.node.position)
	for i in 2400:
		staff.step(1.0/30)
		saw_dynamic_gate=saw_dynamic_gate or staff.open_gates.has(gate)
		var c: Vector2i=park.construction.cell(w.node.position)
		if c!=prev and not staff.allowed(prev,c):
			all_steps_safe=false
		prev=c
		if park.habitat_food.get(a,0)>=3:
			break
	check(park.habitat_food.get(a,0)==3 and saw_dynamic_gate and all_steps_safe,"keeper walks connected paths, opens gate and refills new enclosure")
	# Protect employee exit road from demolition while inside.
	park.enter_construction()
	park.build_plan=park.construction.demolition_preview(park.construction.cell_world(Vector2i(7,1)))
	park.apply_construction()
	check(park.construction.paths.has(Vector2i(7,1)),"occupied work region cannot be stranded by demolition")
	park.exit_construction()
	staff.condition[water_cell]=10.0
	check(not staff.serviceable(water_cell) and park.find_facility(0,"water")==null,"broken water facility is not usable")
	park.welfare.individuals[0].water=30.0
	park.select_animal(0)
	check(park.welfare_warning.text.contains("水槽故障"),"broken facility reported separately from missing one")
	park.selected=-1
	staff.waste.clear()
	staff.draw_waste()
	var repairs_before: int=staff.repairs_spent
	for i in 900:
		staff.step(1.0/30)
		if staff.condition[water_cell]>=99:
			break
	check(staff.condition[water_cell]==100 and staff.repairs_spent==repairs_before+6 and park.find_facility(0,"water")==water_cell,"keeper repairs broken facility and charges maintenance")
	staff.wear(water_cell,10.0)
	check(staff.condition[water_cell]<100,"facility usage induces wear")
	# Competing staff reserve jobs and do not duplicate food delivery.
	park.enter_staff()
	park.hire_staff()
	park.assign_staff(a)
	park.exit_staff()
	park.habitat_food[a]=0
	staff.release(w)
	staff.release(staff.workers[1])
	staff.decide(w)
	staff.decide(staff.workers[1])
	var reservations:=0
	for worker in staff.workers:
		if worker.job.get("kind","")=="feed" and worker.job.get("target",null)==a:
			reservations+=1
	check(reservations==1,"two keepers do not reserve same feed task")
	var pause_energy: float=w.energy
	park.clock.advance(0.1,park.simulate)
	check(w.energy==pause_energy,"pause freezes worker simulation")
	staff.waste[a]=2
	staff.draw_waste()
	var saved_wages: int=staff.wage_spent
	var saved_condition: float=staff.condition[water_cell]
	park.persist()
	park.queue_free()
	await process_frame
	var loaded: Node=load("res://Park.tscn").instantiate()
	loaded.save_path=file
	root.add_child(loaded)
	loaded.set_process(false)
	check(loaded.staff.workers.size()==2 and loaded.staff.prep_built and loaded.staff.rest_built,"reload restores workers and buildings")
	check(loaded.staff.workers[0].zone==a and loaded.staff.wage_spent==saved_wages and loaded.staff.workers[0].job.is_empty(),"reload restores zone and payroll, replans tasks")
	check(loaded.staff.waste[a]==2 and loaded.staff.condition[water_cell]==saved_condition,"reload restores waste and wear")
	loaded.staff.workers[0].debt=0
	check(loaded.staff.dismiss(0) and loaded.staff.workers.size()==1,"dismissal removes employee")
	# Compare the welfare response with identical needs and different cleanliness.
	var clean_welfare:=preload("res://ParkWelfare.gd").new(2)
	for i in 100:
		clean_welfare.advance(0,0.1,90,100,100,false,false,false,100)
		clean_welfare.advance(1,0.1,90,100,100,false,false,false,0)
	check(clean_welfare.individuals[1].health<clean_welfare.individuals[0].health and clean_welfare.individuals[1].stress>clean_welfare.individuals[0].stress,"dirty enclosure harms health and comfort")
	var bad:=preload("res://ParkStaff.gd").new(loaded)
	loaded.add_child(bad)
	bad.restore({"workers":[null,{"id":2,"energy":"bad","zone":Vector2i(99,99),"pos":Vector3(1000,0,1000)}],"condition":42,"waste":"bad","wages":"bad"})
	check(bad.workers.size()==1 and bad.workers[0].energy==100 and bad.workers[0].node.position==bad.cell_world(bad.SPAWN),"malformed optional staff save handled safely")
	bad.queue_free()
	loaded.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 06: %d failures"%failures)
	quit(0 if failures==0 else 1)
