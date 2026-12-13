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
	var file: String="user://phase12-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=new_park(file)
	var r: Node=park.research
	var m: Node=park.market
	check(not r.unlocked("spinosaurus") and r.unlocked("trex"),"new game locks rare species without blocking base")
	m.open()
	m.select_species("spinosaurus")
	var cash: int=park.cash
	check(not m.buy() and park.cash==cash,"locked purchase refused without payment")
	m.close()
	r.open()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(r.panel.get_global_rect().end.x<=820 and r.panel.get_global_rect().end.y<=294,"research panel fits phone landscape")
	check(not r.start("expedition","spinosaurus"),"research requires lab")
	park.cash=10
	check(not r.build("lab") and not r.lab_built,"unaffordable building rejected")
	park.cash=3000
	check(r.build("lab") and r.lab_built and r.buildings.get_child_count()>0 and park.economy.research_spent==90,"lab visible and charged")
	check(r.build("hatchery") and r.hatchery_built,"hatchery built")
	check(not r.hatch("spinosaurus","F",null),"hatch requires DNA and home")
	check(r.start("expedition","spinosaurus"),"start fossil expedition")
	check(not r.start("expedition","trex"),"single research slot")
	var remain: float=r.job.remaining
	await process_frame
	check(r.job.remaining==remain,"paused research unchanged")
	r.step(18)
	check(r.fossils.spinosaurus==2 and r.job.is_empty(),"expedition returns fossils")
	check(r.start("analysis","spinosaurus"),"consume fossil for analysis")
	r.step(12)
	check(r.genome("spinosaurus")==35 and r.fossils.spinosaurus==1,"DNA increment")
	r.start("analysis","spinosaurus")
	r.step(12)
	r.start("expedition","spinosaurus")
	r.step(18)
	r.start("analysis","spinosaurus")
	r.step(5)
	park.persist()
	park.queue_free()
	await process_frame
	park=new_park(file)
	r=park.research
	m=park.market
	check(r.lab_built and r.hatchery_built and r.genome("spinosaurus")==70 and r.job.remaining==7 and r.fossils.spinosaurus==1,"research and timer restored")
	r.step(7)
	check(r.genome("spinosaurus")==100 and r.unlocked("spinosaurus"),"100 percent DNA unlocks market")
	m.open()
	m.select_species("spinosaurus")
	check(m.quick_build(),"build compatible dinosaur enclosure")
	var cell: Vector2i=m.target
	m.close()
	r.open()
	r.select_species("spinosaurus")
	r.choose_home()
	r.tap(park.construction.cell_world(cell))
	check(r.destination()>=0 and r.panel.visible,"tap selects incubator home")
	var before: int=park.population.pending_count()
	cash=park.cash
	check(r.hatch("spinosaurus","F",cell) and park.population.pending_count()==before+1 and park.cash==cash-r.hatch_cost("spinosaurus"),"hatch reserves population and charges")
	check(not r.hatch("spinosaurus","M",cell),"capacity rejects second large dinosaur")
	check(not park.population.eggs.is_empty() and park.population.egg_nodes.has(park.population.eggs[0].child.id),"visible egg in habitat")
	park.persist()
	park.queue_free()
	await process_frame
	park=new_park(file)
	r=park.research
	check(park.population.eggs.size()==1,"egg survives reload")
	park.population.step(66.0)
	check(park.population.eggs.is_empty() and park.population.records[-1].species=="spinosaurus" and park.population.records[-1].age==0 and park.relocated[-1],"egg hatches as juvenile in correct habitat")
	check(not r.release(park.animals.size()-1),"no prehistoric release")
	check(not r.release(0),"no founder release")
	r.reputation=50
	check(not r.start("modern","tiger"),"modern research requires reputation")
	r.reputation=60
	check(r.start("modern","tiger"),"modern research available")
	r.step(30)
	check(r.unlocked("tiger"),"modern species unlocked")
	var a: Dictionary=park.population.records[0]
	a.parents=[100,101]
	a.age=2
	park.hunger[0]=100
	var w: Dictionary=park.welfare.individuals[0]
	w.water=100; w.energy=100; w.health=100; w.stress=0
	var n: int=park.animals.size()
	check(r.release(0) and r.conservation==5 and park.animals.size()==n-1,"healthy park-bred adult release")
	check(park.economy.daily().get("research",0)>0,"research expense in daily ledger")
	r.close()
	await process_frame
	check(park.buttons.get_parent().get_global_rect().end.x<=820,"main toolbar fits phone width")
	park.queue_free()
	await process_frame
	var legacy:=ConfigFile.new()
	legacy.set_value("park","cash",222)
	legacy.save(file)
	park=new_park(file)
	check(park.research.unlocked("spinosaurus") and park.cash==222,"legacy save market access preserved")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute("user://pond-v1.cfg")
	DirAccess.remove_absolute("user://pond-sandbox-v1.cfg")
	park=new_park("user://pond-v1.cfg")
	park.cash=123
	park.persist()
	park.session_sandbox=true
	park.queue_free()
	await process_frame
	park=new_park("user://pond-v1.cfg")
	check(park.sandbox and park.cash==100000 and park.research.unlocked("spinosaurus") and park.research.genome("spinosaurus")==100,"sandbox unlocks all with separate balance")
	park.cash=9999
	park.persist()
	park.session_sandbox=false
	park.queue_free()
	await process_frame
	park=new_park("user://pond-v1.cfg")
	check(not park.sandbox and park.cash==123,"normal park save isolated")
	park.queue_free()
	await process_frame
	print("Phase 12 research failures: ",failures)
	quit(failures)
