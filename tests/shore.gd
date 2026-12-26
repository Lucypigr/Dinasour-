extends "res://tests/marine_suite.gd"
const Banks=preload("res://ParkShore.gd")

func has_bed()->bool:
	var terrain:Node=p.terrain_editor
	var pieces:Array=terrain.chunks.values()+[terrain.mesh_view]
	for part in pieces:
		if part.mesh==null:continue
		for i in part.mesh.get_surface_count():
			if part.mesh.surface_get_material(i)==terrain.materials.riverbed:return true
	return false

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	await fresh("user://shore-%s.cfg"%Time.get_ticks_usec(),false)
	p.cash=1000000
	var water:MeshInstance3D=p.get_node("PondWater")
	check(water.mesh.surface_get_material(0)==Banks.water("pond"),"starter pool shader")
	var item:=Node3D.new()
	p.add_child(item)
	p.habitat_art.model(item,"pond","forest")
	check(item.has_node("PondWater") and item.get_node("PondWater").mesh.get_aabb().size.x<1.65,"placeable pond fits one cell")
	Banks.weather(1.)
	check(Banks.water("pond").get_shader_parameter("rainfall")==1. and Banks.water("wetland").get_shader_parameter("rainfall")==1.,"rain reaches both water types")
	p.climate.reset_visual()
	check(Banks.water("pond").get_shader_parameter("rainfall")==0.,"rain clears")
	var c:=build_enclosure()
	var center:=Vector2i(9,5)
	check(p.wetland.edit(center,"shallow",true),"nine-cell pond")
	check(has_bed(),"wet basin uses sediment material")
	var edge:=center+Vector2i.RIGHT
	var bank:Vector3=p.construction.cell_world(edge)+Vector3.RIGHT*p.construction.CELL*.5
	for swimmer in p.wetland.WATERLINES:
		var wet:float=p.wetland.shore_height(edge,bank,-.5,1.,p.wetland.WATERLINES[swimmer])
		var dry:float=p.wetland.shore_height(edge+Vector2i.RIGHT,bank,-.5,1.,p.wetland.WATERLINES[swimmer])
		check(is_equal_approx(wet,dry) and wet>p.wetland.SURFACE,"crossing clears lip "+str(swimmer))
		var pool:Vector3=p.construction.cell_world(center)
		# A polar bear draws more than 0.5 m. Check free swimming in deep
		# water and retain the half-metre case for all body sizes.
		var immersion:float=p.wetland.WATERLINES[swimmer]
		var adult:float=p.wetland.shore_height(center,pool,-1.5,1.,immersion)
		var young:float=p.wetland.shore_height(center,pool,-1.5,.6,immersion)
		check(-1.5<adult and adult<young and young<p.wetland.SURFACE,"scaled waterline "+str(swimmer))
		check(is_equal_approx(p.wetland.shore_height(center,pool,-.5,1.,immersion),maxf(-.5,p.wetland.SURFACE-immersion)) and is_equal_approx(p.wetland.shore_height(center,pool,-.5,.6,immersion),maxf(-.5,p.wetland.SURFACE-.6*immersion)),"shallow immersion "+str(swimmer))
		check(is_equal_approx(p.wetland.shore_height(center,pool,-.1,1.,p.wetland.WATERLINES[swimmer]),-.1),"bottom clamp "+str(swimmer))
	var count:=0
	for part in p.wetland.prop_root.get_children():
		if part is MultiMeshInstance3D and part.name!="MarshCorner":count+=part.multimesh.instance_count
	check(p.wetland.prop_root.get_node("MarshCorner").multimesh.instance_count==4,"four convex bank corners")
	check(count==12,"only dry boundaries get shore profiles")
	var cash:int=p.cash
	check(p.wetland.place(center,"water_reeds") and p.cash==cash-9,"water reeds use original construction cost")
	var reeds:MeshInstance3D=p.wetland.prop_root.get_node("ReedBed")
	check(reeds.mesh.get_aabb().size.y>.8 and reeds.mesh.get_surface_count()==1,"shared reed bed spans water surface in one mesh")
	check(p.wetland.remove(center) and not p.wetland.prop_root.has_node("ReedBed"),"remove reed bed without stale mesh")
	p.construction.size_index=1
	p.terrain_editor.rebuild()
	check(has_bed(),"expanded map retains sediment")
	check(p.wetland.edit(center,"drain",true),"remove water")
	check(not has_bed(),"dry chunks do not retain sediment")
	check(p.wetland.prop_root.get_child_count()==0,"no leftover reeds after draining")
	await fresh("user://gallery-%s.cfg"%Time.get_ticks_usec(),false)
	p.cash=1000000
	c=build_enclosure()
	var a:Node=p.aquarium
	check(a.preset(c,"reef"),"reef preset")
	check(a.edit(Vector2i(8,2),"deepen"),"connect tank to edge")
	for z in range(2,14):
		check(a.tunnel_edit(Vector2i(8,z),"entrance" if z in [2,13] else "straight"),"construct tunnel "+str(z))
	check(a.root.get_node("Gallery_vault").multimesh.instance_count==12,"vault covers twelve connected tiles")
	check(a.root.get_node("Gallery_portal").multimesh.instance_count==2,"two open ends")
	var metadata:Dictionary=a.snapshot()
	var camera:Camera3D=p.camera
	var environment:Environment=camera.environment
	var transform:Transform3D=camera.global_transform
	var projection:int=camera.projection
	check(a.observe(Vector2i(8,8)) and camera.environment!=environment and camera.environment.fog_enabled,"local tunnel fog")
	check(a.observe(Vector2i(8,8)) and camera.environment==environment and camera.projection==projection and camera.global_transform.is_equal_approx(transform),"camera restored after observation")
	check(a.snapshot()==metadata,"no aquarium data mutation from observing")
	var visitor:Dictionary=p.guests.spawn(false)
	visitor.type=4
	p.guests.apply_style(visitor)
	visitor.node.position=p.construction.cell_world(Vector2i(8,8))+Vector3.UP*.22
	visitor.aquarium_tour={"path":[Vector2i(8,8),Vector2i(8,9)],"index":0,"seen":0.0}
	visitor.path=[]
	a.step_guest(visitor,.05)
	var body:MeshInstance3D=visitor.node.get_node("Body")
	var head:float=(body.global_transform*body.get_aabb()).end.y
	check(head<1.89 and is_equal_approx(visitor.node.position.y,.22),"head clears vault and navigation height is unchanged")
	p.queue_free()
	await process_frame
	quit(1 if fails else 0)
