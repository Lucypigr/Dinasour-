extends "res://tests/marine_suite.gd"
func run():
	if DisplayServer.get_name()=="headless":push_error("Requires rendered MultiMesh transforms, use Xvfb");quit(2);return
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	await fresh("user://swimmer-lod.cfg")
	var grove:Node=p.landscape
	grove.set_process(false)
	grove.set_tree_distance(false)
	var count:=0
	var old:Dictionary={}
	for key in grove.TREES:
		for row in grove.groups[key].entries:
			var multi:MultiMesh=row.group.multimesh
			old[multi]=multi.mesh
			count+=multi.instance_count
	grove.update_background(Vector3(17,3,13))
	var far_count:=0
	var still:=0
	var locations:=true
	var detail:=true
	for key in grove.TREES:
		for row in grove.groups[key].entries:
			var multi:MultiMesh=row.group.multimesh
			still+=multi.instance_count
			if multi.has_meta("full_tree"):far_count+=multi.instance_count
			for n in multi.instance_count:
				var t:Transform3D=row.list[n]
				if t.origin.distance_to(Vector3(17,3,13))<44. and multi.mesh!=old[multi]:detail=false
				if not multi.get_instance_transform(n).is_equal_approx(t):locations=false
	check(far_count>0 and far_count<count,"near and distant trees coexist")
	check(detail,"near trees retain geometry")
	check(count==still and locations,"no foliage instances removed or moved")
	grove.set_tree_distance(false)
	check(old.keys().all(func(mm):return mm.mesh==old[mm]),"manual restore from mixed distance")
	grove.update_background(Vector3(17,3,13))
	grove.set_tree_distance(true)
	check(old.keys().all(func(mm):return mm.has_meta("full_tree")),"overview covers each tree")
	grove.update_background(Vector3(0,3,-8))
	p.climate.prepare_leaves()
	grove.set_tree_distance(false)
	check(old.keys().all(func(mm):return not mm.has_meta("full_tree")),"season changes release proxies")
	print("TREES ",far_count,"/",count)
	var gate:=build_enclosure()
	setup_tank("whale_shark",gate)
	var water:=0
	var east:=0
	var north:=0
	var correct:=true
	for part in p.aquarium.root.get_children():
		if not part is MultiMeshInstance3D:continue
		var mm:MultiMesh=part.multimesh
		if not mm.mesh is QuadMesh:continue
		for i in mm.instance_count:
			var basis:=mm.get_instance_transform(i).basis
			var normal:=basis.x.cross(basis.y).normalized().abs()
			if normal.y>.999:
				water+=1
				correct=correct and is_equal_approx(basis.x.length(),2.) and is_equal_approx(basis.y.length(),2.)
			elif normal.x>.999:east+=1
			elif normal.z>.999:north+=1
			else:correct=false
	check(water==p.aquarium.tanks.size() and water>0 and correct,"continuous horizontal two-metre wave faces")
	check(north>0 and east>0,"both vertical glass orientations")
	p.queue_free()
	await process_frame
	quit(int(fails>0))
