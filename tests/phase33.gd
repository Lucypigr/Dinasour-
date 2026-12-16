extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print("PASS " if ok else "FAIL ",label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func new_park(path:String)->Node:
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path=path
	root.add_child(p)
	p.set_process(false)
	p.set_speed(0)
	return p
func run():
	var file:="user://phase33-new.cfg"
	DirAccess.remove_absolute(file)
	var p:=new_park(file)
	var d:RefCounted=p.construction
	var entry:RefCounted=p.entrance
	check(entry.start.x==d.MIN and p.guests.START==entry.start,"actual boundary entrance")
	check(entry.route_cells.size()==21 and p.guests.route(entry.start,entry.LEGACY).size()==21,"unbroken civic route")
	check(d.paths.is_empty() and p.cash==160,"civic route does not consume player capacity or funds")
	for c in entry.route_cells:
		check(p.guests.road(c) and p.staff.road(c),"guest and staff traverse "+str(c))
		if c!=entry.LEGACY:
			check(d.protected_path(c) and not d.demolition_preview(d.cell_world(c)).valid,"protected civic road "+str(c))
	check(not d.fence_preview(Vector2i(-25,1),Vector2i(-25,2)).valid,"cannot fence across civic route")
	check(not p.habitat_art.decor_cell(Vector2i(-27,1)) and not p.guests.valid_site(Vector2i(-27,1)),"outside props cannot be selected for build")
	check(p.landscape.groups.size()>=30 and p.landscape.asset_count>350 and p.landscape.tree_count>200,"licensed assets actually instanced")
	check(p.landscape.find_children("*","CollisionObject3D",true,false).is_empty(),"decor never creates collision or navigation")
	var before:Dictionary=d.snapshot()
	var n:int=p.landscape.asset_count
	check(p.landscape.mesh_triangles>0 and d.snapshot()==before,"world mesh leaves gameplay grid unchanged")
	p.cash=1000
	p.arrival=10000
	var g:Dictionary=p.guests.spawn()
	check(g.node.position.x<d.vertex_world(entry.start).x,"paid visitor arrives outside actual gate")
	for i in 60:p.guests.step(.1)
	check(g.node.position.x>d.vertex_world(entry.start).x,"visitor actually crosses gate")
	g.leave=true
	p.guests.goal(g,entry.start,"exit")
	var departed:int=p.guests.departed
	for i in 400:
		p.guests.step(.1)
		if p.guests.departed>departed:break
	check(p.guests.departed==departed+1,"visitor actually leaves through gate")
	var adjacent:=Vector2i(-24,2)
	check(p.guests.build(adjacent,"drink"),"entrance-side building permitted")
	p.staff.litter[Vector2i(-24,1)]=4
	p.persist()
	var account:int=p.cash
	p.queue_free()
	await process_frame
	p=new_park(file)
	check(p.entrance.route_cells.size()==21 and p.cash==account,"new save reconstructs protected route without charge")
	check(p.guests.facilities.get(adjacent)=="drink" and p.staff.litter.get(Vector2i(-24,1))==4,"entrance-side service and staff state restored")
	check(p.landscape.asset_count==n,"world deterministic count on reload")
	p.queue_free()
	await process_frame
	# Old save with intact IDs and obstructed straight route must detour.
	var old:="user://phase33-legacy.cfg"
	var cfg:=ConfigFile.new()
	var oldmodel:=preload("res://ParkConstruction.gd").new()
	oldmodel.paths[Vector2i(-20,1)]=true
	oldmodel.path_styles[Vector2i(-20,1)]="staff"
	oldmodel.paths[Vector2i(6,1)]=true
	cfg.set_value("park","construction",oldmodel.snapshot())
	cfg.set_value("park","cash",722)
	cfg.save(old)
	p=new_park(old)
	check(p.entrance.start==p.entrance.EDGE and not p.entrance.route_cells.has(Vector2i(-20,1)) and p.entrance.route_cells.size()>21,"old park safely detours around staff-only path")
	check(p.construction.paths.has(Vector2i(-20,1)) and p.construction.path_styles[Vector2i(-20,1)]=="staff" and p.construction.paths.has(Vector2i(6,1)) and p.cash==722,"no demolition or charge for old route")
	p.queue_free()
	await process_frame
	# Impossible migration: fixed boundary cell belongs to player (staff-only path).
	oldmodel.paths[Vector2i(-26,1)]=true
	oldmodel.path_styles[Vector2i(-26,1)]="staff"
	cfg.set_value("park","construction",oldmodel.snapshot())
	cfg.save(old)
	p=new_park(old)
	check(p.entrance.start==p.entrance.LEGACY and p.guests.START==p.entrance.LEGACY and p.construction.paths.has(Vector2i(-26,1)),"blocked legacy entrance falls back non-destructively")
	p.construction.paths.erase(Vector2i(-26,1))
	p.construction.path_styles.erase(Vector2i(-26,1))
	p.retry_entrance()
	check(p.entrance.start==p.entrance.EDGE and p.cash==722,"optional safe retry after blockage removed")
	for extent in [Vector2i(390,844),Vector2i(844,390)]:
		root.size=extent
		await process_frame
		await process_frame
		p.ux.open_category("build")
		await process_frame
		check(p.ui.get_child(1).get_global_rect().end.x<=extent.x,"responsive build UI "+str(extent))
		p.exit_construction()
	check(preload("res://ParkSpecies.gd").DATA.size()==60+preload("res://ParkSpecies.gd").PHASE243.size()+preload("res://ParkSpecies.gd").PHASE244.size()+preload("res://ParkSpecies.gd").PHASE245.size()+preload("res://ParkSpecies.gd").REPTILES_11.size() and p.staff.MAX_WORKERS==12,"no animal or staff capacity expansion")
	check(p.ui.theme.has_stylebox("fill","ProgressBar") and is_instance_valid(p.minimap),"shared theme and functional minimap")
	p.queue_free()
	await process_frame
	quit(failures)
