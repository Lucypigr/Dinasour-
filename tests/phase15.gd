extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	var file:="user://phase15-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	park.arrival=10000
	var sim: Node=park.guests
	park.cash=1000
	var before: int=park.cash
	check(sim.build(sim.VIEW,"platform"),"starter viewing deck builds")
	check(park.cash==before-sim.PLATFORM_COST and park.ledger[2]==sim.PLATFORM_COST,"viewing deck paid exactly once")
	check(not sim.build(sim.VIEW,"platform") and not sim.build(sim.START,"platform"),"duplicate and non-viewing road blocked")
	check(not sim.build(Vector2i(20,20),"platform"),"disconnected deck blocked")
	check(sim.route(sim.START,sim.VIEW).size()==8+park.construction.entrance_cells.size(),"deck preserves public road")
	check(sim.views.any(func(v):return v.cell==sim.VIEW and v.platform),"view metadata marks improved deck")
	check(sim.platform_labels.has(sim.VIEW) and is_instance_valid(sim.platform_labels[sim.VIEW]),"visible platform and sign generated")
	var g: Dictionary=sim.spawn(false)
	g.node.position=park.construction.cell_world(sim.VIEW)
	g.view_key="starter"
	g.destination=sim.VIEW
	for a in park.animals:
		a.position=g.node.position+Vector3(0,0,-5.3)
	check(sim.visible(g),"platform extends viewing range")
	check(sim.remove(sim.VIEW) and not sim.visible(g),"remove restores normal viewing range")
	check(sim.build(sim.VIEW,"platform"),"can rebuild deck")
	var shop:=Vector2i(-5,2)
	check(sim.build(shop,"food"),"food kiosk built")
	check(sim.service_labels.has(shop),"kiosk has visible sign")
	check(park.economy.upkeep_rate()==5,"platform and kiosk accrue cost")
	var g2: Dictionary=sim.spawn(false)
	var g3: Dictionary=sim.spawn(false)
	var dest:=Vector2i(-5,1)
	for visitor in [g,g2,g3]:
		visitor.node.position=park.construction.cell_world(dest)
		visitor.state="service"
		visitor.path=[]
		visitor.target=shop
		visitor.destination=dest
		visitor.needs=[10.0,100.0,100.0,100.0]
		visitor.budget=20
		visitor.wait=0.0
	sim.rebuild_queues()
	check(sim.queue_count(shop)==3 and sim.queue_total()==2,"one counter with two waiting guests")
	for i in 20: sim.step(.1)
	check(sim.shop_income==6 and g.budget==14 and g2.budget==20 and g3.budget==20,"FIFO: only first guest served after two seconds")
	check(g2.wait==0.0 and g2.queue_wait>0.0,"waiting does not advance service")
	for i in 20: sim.step(.1)
	check(sim.shop_income==12 and g2.budget==14 and g3.budget==20,"next guest served in order")
	check(sim.remove(shop) and g3.state=="choose" and g3.path.is_empty(),"demolition releases waiting guests")
	check(sim.queue_count(shop)==0,"removed shop clears queue")
	park.enter_guests()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.buttons.get_parent().get_global_rect().end.x<=820,"eight guest tools fit mobile width")
	park.guest_facility_selected=sim.VIEW
	check(park.guest_details().contains("觀景台"),"deck details displayed")
	park.persist()
	var cash: int=park.cash
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	sim=park.guests
	check(sim.platforms.has(sim.VIEW) and sim.views.any(func(v):return v.platform),"deck saved and restored")
	check(park.cash==cash and sim.shop_income==12,"save restores economy without double charging")
	check(sim.platform_labels.has(sim.VIEW),"deck geometry restored")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 15: %d failures" % failures)
	quit(0 if failures==0 else 1)
