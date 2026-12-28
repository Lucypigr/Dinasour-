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
	var file: String="user://phase13-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=new_park(file)
	var c: Node=park.crisis
	check(not c.clinic and c.sick.is_empty() and not c.closed(),"safe initial park")
	c.open()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.crisis_button.get_global_rect().end.x<820 and park.buttons.get_parent().get_global_rect().end.x<=820,"crisis controls fit mobile landscape")
	park.cash=20
	check(not c.build_clinic() and park.cash==20,"unaffordable clinic rejected")
	park.cash=3000
	check(c.build_clinic() and c.clinic and park.economy.crisis_spent==80 and park.cash==2920,"clinic built and expense recorded")
	# Walls, canopy and trim are batched. Verify the visible structure and footprint directly.
	var frame:=c.building.get_node_or_null("Architecture_vet/CedarFrame") as MeshInstance3D
	check(frame!=null and frame.is_visible_in_tree() and frame.mesh!=null and frame.mesh.get_faces().size()>300 and frame.get_aabb().size.x>1.5 and frame.get_aabb().size.y>1.0 and frame.get_aabb().size.z>1.5,"visible full-sized veterinary building")
	check(c.building.find_children("*","MeshInstance3D",true,false).size()>=4 and c.building.find_children("*","Label3D",true,false).size()==1,"clinic floor, threshold, frame, furnishing and sign")
	park.welfare.individuals[0].health=25
	c.step(8)
	check(c.ill(0) and c.marks.has(park.population.records[0].id),"poor health causes visible illness")
	var health: float=park.welfare.individuals[0].health
	c.step(16)
	check(park.welfare.individuals[0].health<health and c.ill(1),"untreated illness harms health and spreads in enclosure")
	check(not park.population.eligible(0) and park.market.sale_value(0)==0,"sick animal cannot breed or sell")
	var before: int=park.cash
	check(c.treat(0) and park.cash==before-18 and not c.treat(0),"treatment paid once")
	var first_id: int=park.population.records[0].id
	var remaining: float=c.sick[first_id].treatment
	await process_frame
	check(c.medics.has(first_id) and c.sick[first_id].treatment==remaining,"paused treatment remains paused")
	c.step(5)
	park.persist()
	park.queue_free()
	await process_frame
	park=new_park(file)
	c=park.crisis
	check(c.clinic and c.medics.has(first_id) and c.sick[first_id].treatment==13 and c.ill(1),"clinic, disease and treatment restored")
	c.step(13)
	check(not c.ill(0) and c.treatments==1 and c.immunity.has(first_id),"completed treatment heals and grants immunity")
	check(not c.infect(0),"temporary immunity prevents reinfection")
	park.cash=0
	var debt: int=park.economy.upkeep_debt
	check(c.treat(1) and park.economy.upkeep_debt==debt+18,"emergency treatment allowed with debt")
	c.step(18)
	check(not c.ill(1),"second animal recovered")
	park.cash=3000
	var m: Node=park.market
	m.open()
	m.select_species("trex")
	check(m.quick_build() and m.buy(),"create occupied predator enclosure")
	m.close()
	var i: int=park.animals.size()-1
	var uid: int=park.population.records[i].id
	var gate: Vector3i=c.gate_for(i)
	var home: int=c.home_id(i)
	check(c.capable(i) and c.condition(gate)==100,"healthy predator allocated valid security gate")
	var g: Dictionary=park.guests.spawn(false)
	var guest_rating: float=park.guests.rating
	c.gate_health[gate]=4.0
	park.welfare.individuals[i].stress=70
	park.hunger[i]=15
	c.step(8)
	check(c.closed() and c.escaped(i) and c.condition(gate)==0,"stressed predator breaks weakened gate")
	check(park.habitats.region_at(park.construction.cell(park.animals[i].position))==-1 and c.home_id(i)==home and park.construction_view.open_gates.has(gate),"escaped dinosaur physically outside; home and open gate retained")
	check(g.leave and g.state=="exit" and park.guests.rating<guest_rating,"visitors evacuate and rating falls")
	before=park.cash
	var guests: int=park.visitors.size()
	check(park.guests.spawn().is_empty() and park.cash==before and park.visitors.size()==guests,"admission blocked during escape")
	check(not m.rejection("trex",home).is_empty() and m.sale_value(i)==0,"escaped animal still reserves home and cannot be sold")
	check(not c.capture(),"must repair before capture")
	check(not m.quick_build(),"construction cannot invalidate home in emergency")
	var old_pos: Vector3=park.animals[i].position
	c.move_escaped(i,0.5)
	check(park.animals[i].position.distance_to(old_pos)>0.05,"escaped animal roams outside")
	park.persist()
	park.queue_free()
	await process_frame
	park=new_park(file)
	c=park.crisis
	i=park.population.index_of(uid)
	check(c.closed() and c.escaped(i) and c.home_id(i)==home and park.construction_view.open_gates.has(gate),"escape, gate and home survive reload")
	check(park.habitats.region_at(park.construction.cell(park.animals[i].position))==-1,"reload does not teleport escaped animal into starter")
	park.cash=0
	debt=park.economy.upkeep_debt
	check(c.repair(gate) and c.escape.repaired and not park.construction_view.open_gates.has(gate),"repair closes gate with emergency credit")
	check(c.capture() and is_instance_valid(c.rescue_unit) and park.economy.upkeep_debt==debt+59,"dispatch visible rescue vehicle and charge debt")
	check(not c.capture(),"duplicate capture refused")
	c.step(4)
	park.persist()
	park.queue_free()
	await process_frame
	park=new_park(file)
	c=park.crisis
	check(c.closed() and c.escape.capture==6 and is_instance_valid(c.rescue_unit),"in-progress rescue restored")
	var departure:Vector3=park.animals[park.population.index_of(uid)].position
	for tick in 60:
		park.simulate(.1)
		if tick==34:
			check(c.closed() and park.construction_view.open_gates.has(gate) and park.animals[park.population.index_of(uid)].position.distance_to(departure)>.3,"escorted return passes through supervised gate")
	i=park.population.index_of(uid)
	check(not c.closed() and c.rescues==1 and c.home_id(i)==home and park.habitats.usable(park.habitats.region_at(park.construction.cell(park.animals[i].position))),"capture returns animal to home and reopens park")
	check(not park.guests.spawn().is_empty(),"tickets resume after capture")
	park.hunger[i]=90
	park.welfare.individuals[i].stress=0
	c.storm_time=239.0
	var light: float=park.sun.light_energy
	var prior_condition: float=c.condition(gate)
	c.step(1)
	check(c.storm_left>0 and c.condition(gate)==maxf(0,prior_condition-30) and park.sun.light_energy<light,"storm darkens scene and weakens gates")
	c.step(20)
	check(c.storm_left==0 and is_equal_approx(park.sun.light_energy,light),"storm ends and daylight restored")
	park.cash=100
	check(c.repair(gate) and c.condition(gate)==100 and park.economy.daily().get("crisis",0)>0,"preventive maintenance and crisis account")
	c.open()
	await process_frame
	check(park.banner.text.contains("正常營運"),"crisis UI displays resolved state")
	park.queue_free()
	await process_frame
	print("Phase 13 crisis failures: ",failures)
	quit(failures)
