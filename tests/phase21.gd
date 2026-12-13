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
	root.size=Vector2i(820,400)
	var file:="user://phase21-test.cfg"
	DirAccess.remove_absolute(file)
	var p:=new_park(file)
	var s: Node=p.staff
	p.cash=10000
	for role in s.ROLES:
		check(s.hire(role),"hire "+role)
	check(s.workers.size()==4 and s.wage_spent==135,"distinct hire costs")
	check(s.workers.map(func(w):return w.role)==["keeper","vet","cleaner","mechanic"],"role identity")
	check(s.build("prep") and s.build("rest"),"staff rooms")
	var keeper: Dictionary=s.workers[0]
	var vet: Dictionary=s.workers[1]
	var cleaner: Dictionary=s.workers[2]
	var mechanic: Dictionary=s.workers[3]
	p.choose(0)
	p.build()
	p.stock=0
	p.hunger[0]=15.0
	s.waste[Vector2i(-2,0)]=4
	s.litter[Vector2i(-4,1)]=4
	check(p.crisis.build_clinic() and p.crisis.infect(0),"clinic and illness")
	var uid: int=p.population.records[0].id
	s.decide(keeper)
	s.decide(vet)
	s.decide(cleaner)
	check(keeper.job.kind=="feed" and keeper.job.priority>=100,"urgent keeper food")
	check(vet.job.kind=="vet" and vet.job.uid==uid,"vet receives actual disease")
	check(cleaner.job.kind=="clean" or cleaner.job.kind=="litter","cleaner receives sanitation")
	check(s.hire("vet"),"second vet")
	var vet2: Dictionary=s.workers[-1]
	s.decide(vet2)
	check(vet2.job.get("kind")!="vet","patient cannot be double booked")
	check(s.dismiss(1),"dismiss assigned vet")
	s.release(vet2)
	s.decide(vet2)
	check(vet2.job.get("kind")=="vet","dismissal releases patient")
	var clinic_spent: int=p.economy.crisis_spent
	check(p.crisis.sick[uid].treatment==0,"treatment cannot start at a distance")
	var visited:=false
	for j in 1800:
		s.step(1.0/30)
		if p.crisis.sick[uid].treatment>0: visited=true
		if visited and p.stock>=3 and s.waste.is_empty() and s.litter.is_empty(): break
	check(visited and p.economy.crisis_spent==clinic_spent+18,"vet reaches habitat and starts paid treatment")
	check(p.stock>=3 and p.ledger[3]>=12,"keeper delivers actual food")
	check(s.waste.is_empty() and s.litter.is_empty(),"cleaner removes both waste and road litter")
	p.crisis.step(18)
	check(not p.crisis.ill(0),"existing medical cure completes")
	var m: Node=p.market
	m.open()
	m.select_species("trex")
	check(m.quick_build() and m.buy(),"create gated habitat")
	m.close()
	var i: int=p.animals.size()-1
	var gate: Vector3i=p.crisis.gate_for(i)
	var zone: Vector2i=s.animal_cell(i)
	var water: Vector2i=p.find_facility(i,"water")
	p.crisis.gate_health[gate]=10.0
	s.condition[water]=10.0
	s.water_stock[water]=0.0
	mechanic.zone="starter"
	s.release(mechanic)
	check(s.job_candidates(mechanic).is_empty(),"mechanic respects assigned habitat")
	mechanic.zone=zone
	s.decide(mechanic)
	check(mechanic.job.get("kind")=="gate","dangerous gate prioritized over broken water")
	var expense: int=p.economy.crisis_spent
	for j in 2400:
		s.step(1.0/30)
		if p.crisis.condition(gate)==100 and s.condition[water]==100 and s.water_stock[water]==100: break
	check(p.crisis.condition(gate)==100 and p.economy.crisis_spent>=expense+24,"mechanic repairs existing crisis gate")
	check(s.condition[water]==100 and s.repairs_spent>=6,"mechanic repairs water facility with expense")
	check(s.water_stock[water]>0 and p.find_facility(i,"water")==water,"keeper replenishes water after repair")
	# Simulate road edit invalidation while mechanic is still outside the future job site.
	s.release(mechanic)
	mechanic.node.position=s.cell_world(s.SPAWN)
	p.crisis.gate_health[gate]=20.0
	s.decide(mechanic)
	check(mechanic.job.get("kind")=="gate","reachable gate reserved")
	var paths: Dictionary=p.construction.paths.duplicate()
	p.construction.paths.clear()
	s.reconcile()
	s.decide(mechanic)
	check(mechanic.job.is_empty() and mechanic.state=="blocked","disconnected route releases task without repair")
	check(p.crisis.condition(gate)==20,"unreachable gate receives no benefit")
	p.construction.paths=paths
	s.reconcile()
	s.decide(mechanic)
	check(mechanic.job.get("kind")=="gate","road restoration allows reassignment")
	p.crisis.gate_health[gate]=100.0
	s.release(mechanic)
	var bin:=Vector2i.ZERO
	for x in range(-9,12):
		for y in range(-5,8):
			var c:=Vector2i(x,y)
			if p.guests.valid_site(c) and not p.guests.facilities.has(c): bin=c; break
		if bin!=Vector2i.ZERO: break
	check(p.guests.build(bin,"bin"),"construct bin")
	var road: Vector2i=p.guests.access(bin)[0]
	s.litter.erase(road)
	for j in 4: s.deposit_litter(road)
	check(s.bin_load.get(bin)==4 and not s.litter.has(road),"bin captures nearby litter")
	cleaner.zone="public"
	s.release(cleaner)
	check(s.job_candidates(cleaner).all(func(j):return s.road(j.target)),"public zone excludes habitat tasks")
	for j in 1800:
		s.step(1.0/30)
		if not s.bin_load.has(bin): break
	check(not s.bin_load.has(bin),"cleaner physically empties bin")
	s.litter[road]=5
	check(s.public_cleanliness(road)==10,"litter reduces cleanliness")
	var guest: Dictionary=p.guests.spawn(false)
	guest.node.position=s.cell_world(road)
	guest.state="idle"
	guest.wait=20.0
	var satisfaction: float=guest.satisfaction
	p.guests.step(.5)
	check(guest.satisfaction<satisfaction,"dirty walkway affects actual guest satisfaction")
	for w in s.workers: w.pay=59.95
	var wage_before: int=s.wage_spent
	s.step(.1)
	check(s.wage_spent-wage_before==52,"role wages charged exactly")
	check(p.economy.total().get("wages",0)==s.wage_spent,"payroll included in real ledger")
	p.management.open()
	p.management.choose_tab(4)
	await process_frame
	await process_frame
	check(p.management.panel.get_rect().end.x<=820 and p.management.panel.get_rect().end.y<=400,"employee center fits mobile")
	check(p.management.listing.get_child_count()>10,"employee management has real controls")
	var fits:=true
	for control in p.management.listing.get_children():
		if control is Control and control.get_global_rect().end.x>820: fits=false
	check(fits,"employee rows fit mobile width")
	p.management.staff_action("priority",0)
	check(keeper.priority=="near","individual priority changes")
	p.management.staff_action("zone",0,"starter")
	check(keeper.zone=="starter","management assigns zone")
	p.management.staff_action("locate",0)
	check(not p.management.panel.visible and p.camera_control.center==keeper.node.position,"locate real employee")
	var keep_id: int=keeper.id
	p.persist()
	p.queue_free()
	await process_frame
	p=new_park(file)
	s=p.staff
	check(s.workers[0].id==keep_id and s.workers[0].role=="keeper" and s.workers[0].priority=="near" and s.workers[0].zone=="starter","new save retains role ID priority and zone")
	check(p.guests.facilities.get(bin)=="bin" and s.litter.get(road)==5,"bin and litter restored")
	var old:=new_park("user://phase21-legacy.cfg")
	old.staff.restore({"workers":[{"id":42,"energy":85.0,"pay":23.0,"debt":12,"zone":"starter"}],"wages":99})
	check(old.staff.workers[0].id==42 and old.staff.workers[0].role=="keeper" and old.staff.workers[0].debt==12 and old.staff.wage_spent==99,"legacy migration retains identity and debt")
	old.queue_free()
	p.queue_free()
	await process_frame
	print("Phase 21 failures: ",failures)
	quit(1 if failures else 0)
