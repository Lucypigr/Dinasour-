extends SceneTree
const KIT=preload("res://ParkEnclosure.gd")
const C=preload("res://ParkBuildCatalog.gd")
var failures:=0

func check(value:bool,label:String):
	print("PASS " if value else "FAIL ",label)
	if not value:failures+=1

func _initialize():call_deferred("run")

func settle():
	for i in 6:await process_frame

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://enclosure-%s.cfg"%Time.get_ticks_usec()
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	var d:RefCounted=p.construction
	var v:Node=p.construction_view
	for style in C.FENCES:
		var mesh:=KIT.mesh(style)
		check(mesh==KIT.mesh(style) and mesh.get_surface_count()==(2 if style in ["mesh","glass"] else 1),"shared mesh and transparent layer "+style)
		check(absf(mesh.get_aabb().end.y-C.FENCES[style][2])<.05,"cap within 5 cm of post "+style)
	var edge:=Vector3i(7,5,0)
	var next:=Vector3i(8,5,0)
	var parts:Dictionary=v.modules([edge,next],{"styles":{edge:"wall",next:"glass"}})
	check(parts.post[0].size()==1 and parts.jamb[0].size()==2 and is_equal_approx(parts.jamb[0][0].basis.y.y,2.2),"adjacent glass shares tall wall jamb")
	for e in [edge,Vector3i(7,5,1)]:
		var closed:Transform3D=v.gate_pose(e,false)
		var opened:Transform3D=v.gate_pose(e,true)
		var pivot:=Vector3.LEFT*.875
		check((closed*pivot).is_equal_approx(opened*pivot) and closed.basis.x.is_zero_approx()==false and is_zero_approx(closed.basis.x.dot(opened.basis.x)),"fixed hinge "+str(e))
	var ux:Node=p.ux
	ux.open_category("build")
	ux.tab_buttons.fence.pressed.emit()
	for extent in [Vector2i(320,640),Vector2i(390,844),Vector2i(430,932),Vector2i(844,390)]:
		root.size=extent
		for level in 3:
			ux.set_scale(level)
			await settle()
			var area:=Rect2(Vector2.ZERO,Vector2(extent))
			var fits:=true
			for tab in ux.tab_buttons.values():
				if not tab.is_visible_in_tree() or not area.encloses(tab.get_global_rect()) or tab.size.y<44:fits=false
			check(fits,"accessible modes %s scale %d"%[extent,level])
			if level==0 and extent.x>=390:
				var count:=0
				for b in p.buttons.get_children():
					if b.has_meta("building_material") and b.visible and ux.scroll.get_global_rect().encloses(b.get_global_rect()):count+=1
				check(count==6,"six visible fence choices "+str(extent))
	ux.set_scale(0)
	root.size=Vector2i(390,844)
	for b in p.buttons.get_children():
		if b.get_meta("building_material","")=="mesh":b.pressed.emit();break
	var start:=Vector2i(7,5)
	var cash:int=p.cash
	p.construction_tap(d.vertex_world(start))
	p.construction_tap(d.vertex_world(start+Vector2i(4,0)))
	await settle()
	check(not p.confirm_build.disabled and not ux.build_tabs.visible and p.build_plan.price==48 and cash==p.cash,"pending four spans with no charge")
	for b in p.buttons.get_children():
		if b.visible:check(ux.scroll.get_global_rect().encloses(b.get_global_rect()),"placement control "+b.text)
	var ghost:MultiMeshInstance3D=v.ghost_edges.mesh
	var paint:Material=ghost.material_override
	check(ghost.multimesh.instance_count==4 and paint.albedo_color.g>paint.albedo_color.r,"valid plan previews selected mesh")
	v.preview(p.build_plan,Vector3.ZERO,true,false)
	check(paint.albedo_color.r>paint.albedo_color.g,"unaffordable plan changes warning")
	p.confirm_build.pressed.emit()
	await settle()
	check(p.cash==cash-48 and ghost.multimesh.instance_count==0 and ux.build_tabs.visible,"single debit and preview cleared")
	var saved:Dictionary=d.snapshot()
	d.restore(saved)
	v.rebuild()
	check(d.fence_styles[edge]=="mesh" and v.formal_count(KIT.SOURCES.mesh)==4,"restore actual spans")
	ux.reveal("新建")
	check(ux.build_more,"tutorial reveals replacement control")
	ux.tab_buttons.fence.pressed.emit()
	check(not ux.build_more and p.build_style=="mesh","return to active tab preserves selection")
	var cell:=Vector2i(13,14)
	d.paths[cell]=true
	d.paths[cell+Vector2i.LEFT]=true
	d.paths[cell+Vector2i.DOWN]=true
	d.path_styles[cell]="staff"
	d.path_styles[cell+Vector2i.LEFT]="staff"
	check(v.path_mask(cell,true)==14 and v.path_mask(cell,false)==6,"staff stripe at public junction only")
	d.path_styles[cell+Vector2i.DOWN]="staff"
	check(v.path_mask(cell,true)==6,"staff stripe follows corner")
	ux.tab_buttons.more.pressed.emit()
	await settle()
	for b in p.buttons.get_children():
		if b.text.begins_with("交通運輸") and b.is_visible_in_tree():b.pressed.emit();break
	check(p.transport.active and p.transport.panel.visible,"transport opens from specialist tools")
	p.queue_free()
	await process_frame
	quit(1 if failures else 0)
