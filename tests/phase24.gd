extends SceneTree
const C=preload("res://ParkBuildCatalog.gd")
var failures:=0
func check(ok:bool,label:String):
	print(("PASS " if ok else "FAIL ")+label)
	if not ok: failures+=1
func _initialize():
	call_deferred("run")
func new_park()->Node:
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://phase24-test.cfg"
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func run():
	root.size=Vector2i(820,400)
	DirAccess.remove_absolute("user://phase24-test.cfg")
	var p:=new_park()
	p.cash=50000
	var m:RefCounted=p.construction
	var themes:=C.THEMES.keys()
	var styles:=C.FENCES.keys()
	var roads:=C.ROADS.keys()
	for i in range(1,styles.size()):
		var a:=Vector2i(10+i*2,10)
		var b:=a+Vector2i.RIGHT
		var plan:Dictionary=m.fence_preview(a,b,styles[i],themes[i%3])
		check(plan.valid and plan.price==C.FENCES[styles[i]][1] and m.commit(plan,p.cash),"fence "+styles[i])
		check(m.security(plan.items[0])==C.FENCES[styles[i]][3],"security "+styles[i])
	for i in range(1,roads.size()):
		var c:=Vector2i(10+i,15)
		var plan:Dictionary=m.path_preview(c,c,roads[i],themes[i%3])
		check(m.commit(plan,p.cash),"road "+roads[i])
		check(m.public_path(c)==(roads[i]!="staff"),"public permissions "+roads[i])
	var c:=Vector2i(11,15)
	var plan:Dictionary=m.path_preview(c,c,"concrete","modern",true)
	check(plan.valid and m.commit(plan,p.cash) and m.path_styles[c]=="concrete","replace path")
	check(not m.commit(plan,p.cash),"repeat upgrade rejected")
	var edge:=Vector3i(12,10,0)
	plan=m.fence_preview(Vector2i(12,10),Vector2i(13,10),"steel","prehistoric",true)
	check(m.commit(plan,p.cash) and m.security(edge)==100,"upgrade fence")
	var copy:=preload("res://ParkConstruction.gd").new()
	copy.restore(m.snapshot())
	check(copy.path_styles==m.path_styles and copy.fence_styles==m.fence_styles and copy.fence_themes==m.fence_themes,"materials saved")
	copy.restore({"fences":[edge]})
	check(copy.security(edge)==100,"legacy fence safe")
	p.construction_view.rebuild()
	check(p.construction_view.formal_count("surface:pavers")>0 and p.construction_view.formal_count("surface:boardwalk")>0 and p.construction_view.formal_count("survival/fence-fortified")>0 and p.construction_view.formal_count("building/column-wide")>0,"real batched styled geometry")
	# Representative three enclosures using all three themes with independent entrances.
	for i in 3:
		var a:=Vector2i(7+i*6,2)
		var b:=a+Vector2i(5,5)
		var vertices=[a,Vector2i(b.x,a.y),b,Vector2i(a.x,b.y),a]
		for j in 4: check(m.commit(m.fence_preview(vertices[j],vertices[j+1],["wood","glass","steel"][i],themes[i]),p.cash),"theme enclosure "+str(i)+"/"+str(j))
		var gate:=Vector3i(a.x,a.y,0)
		check(m.commit(m.gate_preview(m.edge_center(gate)),p.cash),"gate "+str(i))
		check(m.commit(m.path_preview(a-Vector2i.DOWN,a-Vector2i.DOWN,"boardwalk",themes[i]),p.cash),"gate road "+str(i))
	p.habitats.rebuild()
	p.guests.rebuild_network()
	var art:Node=p.habitat_art
	var park_cells:Array=[]
	for region in p.habitats.regions:
		if region.cells.size()>=25:
			for tile in region.cells:
				if not region.entries.has(tile): park_cells.append(tile)
	check(park_cells.size()>=C.PROPS.size(),"three theme park capacity")
	var idx:=0
	for kind in C.PROPS:
		art.theme=themes[idx%3]
		art.rotation_step=idx%4
		var tile:Vector2i=park_cells[idx]
		check(art.place(kind,tile) and art.nodes[tile].get_child_count()>0,"place modeled "+kind)
		idx+=1
	check(art.items.size()>=40,"40+ real assets")
	var old:Vector2i=park_cells[0]
	var dest:Vector2i=park_cells[idx]
	var balance:int=p.cash
	check(art.move_prop(old,dest) and p.cash==balance and not art.items.has(old),"move without charge")
	check(not art.move_prop(dest,park_cells[1]) and p.cash==balance,"occupied destination rejected")
	check(art.remove(dest) and p.cash>balance and p.cash-balance<=C.PROPS.ball[1],"bounded refund")
	check(not art.remove(dest),"double refund rejected")
	check(p.staff.build("maintenance") and p.staff.build("cleaning"),"specialist stations")
	check(not p.staff.build("maintenance"),"no repeated station purchase")
	check(p.economy.upkeep_rate()>4,"maintenance included")
	check(p.staff.road(Vector2i(15,15)) and not p.guests.road(Vector2i(15,15)),"staff-only route")
	# Real road-side visitor service.
	var site:=Vector2i(-7,2)
	if not p.guests.valid_site(site):
		for x in range(-15,15):
			for z in range(-15,15):
				if p.guests.valid_site(Vector2i(x,z)): site=Vector2i(x,z)
	check(p.guests.valid_site(site),"public site available")
	if p.guests.valid_site(site):
		check(p.guests.build(site,"restaurant") and p.guests.SERVICE_CAPACITY.restaurant==4,"restaurant capacity")
		check(p.guests.service_kind("restaurant")=="food","restaurant uses actual food service")
	p.construction_view.rebuild()
	art.open()
	art.category=4
	art.tap(m.cell_world(park_cells[idx]))
	art.select_prop("oak")
	check(is_instance_valid(art.ghost),"real ghost preview")
	balance=p.cash
	art.cancel_prop()
	check(p.cash==balance and not art.items.has(park_cells[idx]),"cancel no debit")
	art.close()
	p.persist()
	# Verify real ecology factors from placed models; an ornamental pond is not a drink source.
	var home:Vector2i=park_cells[0]
	p.relocated[0]=true
	p.animals[0].position=m.cell_world(home)
	p.ecology.invalidate()
	var report:Dictionary=p.ecology.report(0)
	check(report.parts["植被"]>0 and report.parts["水景"]>=0,"scenery reflected in ecology report")
	check(report.parts["水槽"]==0 and p.find_facility(0,"water")==null,"ornamental ponds not drinking sources")
	var id:int=p.habitats.region_at(home)
	var free:Vector2i=park_cells[idx+1]
	# select a free tile from the occupied animal's home by removing a prop
	for tile in p.habitats.regions[id].cells:
		if not p.habitats.regions[id].entries.has(tile):
			free=tile
			if art.items.has(tile): art.remove(tile)
			break
	p.habitat_mode=true
	p.facility_mode=true
	p.habitat_starter=false
	p.habitat_target=free
	p.place_facility("large_water")
	check(p.welfare.facilities.get(free)=="water" and p.welfare.water_capacity(free)==200,"large water integrates real welfare")
	p.staff.use_water(free,10)
	check(p.staff.water_stock.get(free)>190 and p.staff.water_stock.get(free)<200,"large water consumes stock")
	p.ecology.invalidate()
	check(p.ecology.report(0).parts["水槽"]==100,"real large water improves ecology")
	p.habitat_mode=false
	p.facility_mode=false
	p.enter_construction()
	await process_frame
	await process_frame
	var scroll:ScrollContainer=p.buttons.get_parent()
	check(scroll.get_global_rect().end.x<=820 and scroll.get_global_rect().end.y<=400,"mobile construction toolbar fits viewport")
	p.exit_construction()
	p.relocated[0]=false
	p.animals[0].position=p.starter_birth_slot(0)
	p.persist()
	var count:int=art.items.size()
	p.queue_free()
	await process_frame
	p=new_park()
	check(p.habitat_art.items.size()==count and p.staff.maintenance_built and p.staff.cleaning_built,"scenery and stations reload")
	check(p.construction.fence_styles.has(edge),"style reload")
	check(p.habitat_art.themes.size()==count and p.habitat_art.rotations.size()==count,"theme and rotations reload")
	p.queue_free()
	await process_frame
	print("Phase 24 failures: ",failures)
	quit(failures)
