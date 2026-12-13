extends SceneTree
var failures:=0
func check(ok: bool,label: String):
	print("PASS " if ok else "FAIL ",label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func run():
	var file:="user://phase07-test.cfg"
	DirAccess.remove_absolute(file)
	var park: Node=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	park.set_speed(0)
	var sim: Node=park.guests
	check(sim.reachable.size()==12+park.construction.entrance_cells.size(),"starter public road connected")
	check(sim.route(sim.START,sim.VIEW).size()==8+park.construction.entrance_cells.size(),"road path ordered")
	check(sim.route(sim.START,park.staff.STARTER_GATE).is_empty(),"guests cannot enter staff gate")
	park.cash=1000
	var initial: int=park.cash
	check(sim.valid_site(Vector2i(-5,2)),"starter promenade has service building space")
	var locations: Array=[]
	# Build services beyond protected border, adjacent to a road extension.
	for x in range(6,10):
		park.construction.paths[Vector2i(x,1)]=true
	sim.rebuild_network()
	locations=[Vector2i(6,2),Vector2i(7,2),Vector2i(8,2),Vector2i(9,2)]
	for i in 4:
		check(sim.build(locations[i],sim.NEEDS[i]),"service built "+sim.NEEDS[i])
	check(park.cash==initial-125 and park.ledger[2]==125,"all construction charges accounted")
	check(sim.geometry.find_children("*","MeshInstance3D",true,false).size()>=12,"visible service geometry")
	check(not sim.build(locations[0],"drink"),"duplicate blocked")
	check(not sim.build(Vector2i(7,1),"toilet"),"road cannot be occupied")
	check(not sim.build(Vector2i(20,20),"food"),"disconnected facility blocked")
	check(sim.reachable.size()==16+park.construction.entrance_cells.size(),"connected expansion")
	park.construction.paths[Vector2i(20,20)]=true
	sim.rebuild_network()
	check(not sim.reachable.has(Vector2i(20,20)),"isolated road excluded")
	var g: Dictionary=sim.spawn()
	check(park.ledger[0]==4,"admission exactly once")
	g.needs=[90.0,90.0,90.0,90.0]
	park.animals[0].position=Vector3(3,0,1)
	park.arrival=10000
	var visited:=false
	for i in 1000:
		sim.step(0.05)
		if g.visited.has("starter"):
			visited=true
			break
	check(visited and g.paid and park.ledger[1]==9,"guest walks and observes animal then donates")
	var before: int=park.cash
	g.needs=[20.0,100.0,100.0,100.0]
	g.state="choose"
	var old_budget: int=g.budget
	for i in 1600:
		sim.step(0.05)
		if sim.shop_income>0:
			break
	check(sim.shop_income==6 and g.budget==old_budget-6 and park.cash==before+4,"food purchase after reaching service, net of stock cost")
	check(g.needs[0]>60,"purchase restores food need")
	check(not sim.consume(g),"cannot duplicate service after recovery")
	g.needs=[100.0,10.0,100.0,100.0]
	g.budget=0
	g.state="choose"
	sim.choose(g)
	check(g.state!="service","insufficient budget skips paid service")
	sim.occupancy[sim.VIEW]=6
	check(sim.speed(sim.VIEW)<sim.speed(sim.START),"crowding reduces travel speed")
	park.construction.paths.erase(Vector2i(6,1))
	check(not sim.can_rebuild(),"disconnection rejected")
	park.construction.paths[Vector2i(6,1)]=true
	sim.rebuild_network()
	check(sim.can_rebuild(),"restored access accepted")
	park.enter_construction()
	park.build_plan=park.construction.demolition_preview(park.construction.cell_world(Vector2i(6,1)))
	var construction_cash: int=park.cash
	park.apply_construction()
	check(park.construction.paths.has(Vector2i(6,1)) and park.cash==construction_cash and sim.reachable.has(Vector2i(9,1)),"actual demolition rolls back network and money")
	park.exit_construction()
	# New enclosure on the eastern side: observe without passing the gate.
	park.enter_construction()
	var a:=Vector2i(10,2)
	var corners: Array[Vector2i]=[a,Vector2i(12,2),Vector2i(12,4),Vector2i(10,4),a]
	park.build_plan=park.construction.path_preview(Vector2i(10,1),Vector2i(11,1))
	park.apply_construction()
	for i in 4:
		park.build_plan=park.construction.fence_preview(corners[i],corners[i+1])
		park.apply_construction()
	var gate:=Vector3i(10,2,0)
	park.build_plan=park.construction.gate_preview(park.construction.edge_center(gate))
	park.apply_construction()
	park.exit_construction()
	park.enter_habitat()
	park.select_habitat(park.construction.cell_world(a))
	park.transfer_animal()
	park.exit_habitat()
	sim.refresh_views()
	check(park.relocated[0] and sim.views.any(func(v): return v.key!="starter" and v.cell==Vector2i(10,1)),"new occupied enclosure adds viewing location")
	check(sim.route(sim.START,a).is_empty(),"new animal gate not a guest route")
	check(sim.route(sim.START,Vector2i(10,1)).size()>8,"guest route extends to expanded enclosure")

	park.enter_guests()
	root.size=Vector2i(820,400)
	await process_frame
	await process_frame
	check(park.ui.get_child(1).get_global_rect().end.x<=820,"guest HUD fits mobile")
	check(park.guest_details().contains("商店"),"guest summary visible")
	park.guest_selected=g.id
	check(park.guest_details().contains("預算"),"individual needs inspected")
	park.persist()
	var saved: int=park.cash
	var id: int=g.id
	park.queue_free()
	await process_frame
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	sim=park.guests
	check(sim.facilities.size()==4 and sim.shop_income==6,"facilities and sales restored")
	check(park.cash==saved and park.ledger[0]==4 and park.ledger[1]==9,"restore never charges admission or donation")
	check(park.visitors.size()==1 and park.visitors[0].id==id and park.visitors[0].paid,"visitor identity and payment restored")
	check(park.visitors[0].budget==0,"visitor budget restored")
	park.queue_free()
	await process_frame
	var old:=ConfigFile.new()
	old.set_value("park","cash",200)
	old.set_value("park","guests",[[Vector3(-7,0,4.1),4.0,2.0,true,false]])
	old.save(file)
	park=load("res://Park.tscn").instantiate()
	park.save_path=file
	root.add_child(park)
	park.set_process(false)
	check(park.visitors.size()==1 and park.visitors[0].paid and park.cash==200,"legacy guest migrated without new charge")
	park.queue_free()
	await process_frame
	DirAccess.remove_absolute(file)
	print("Phase 07: %d failures" % failures)
	quit(0 if failures==0 else 1)
