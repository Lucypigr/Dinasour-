extends SceneTree
const Figures=preload("res://ParkPeople.gd")
const LOD=preload("res://ParkCrowdLOD.gd")
var failures:=0

func check(ok:bool,label:String):
	if not ok:failures+=1
	print("PASS " if ok else "FAIL ",label)

func _initialize():call_deferred("run")

func run():
	if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
	var p:Node=load("res://Park.tscn").instantiate()
	p.save_path="user://people-%s.cfg"%Time.get_ticks_usec()
	root.add_child(p)
	p.guide.dismiss()
	p.set_speed(0)
	var lod:=LOD.new()
	for t in 10:
		var person:Node3D
		if t<6:
			var g:Dictionary=p.guests.spawn(false)
			g.type=t
			g.id=t+1
			p.guests.apply_style(g)
			person=g.node
			check((t==4)==person.has_node("GuestCamera"),"camera assigned only to photographer "+str(t))
			p.guests.pose(g,0.,false)
			var y:float=person.get_node("Body").position.y
			for frame in 10:
				p.guests.pose(g,0.,false)
				p.guests.service_pose(g,"bench",true)
			check(is_equal_approx(person.get_node("Body").position.y,y-.334),"seated pose stable "+str(t))
		else:
			var w:Dictionary=p.staff.new_worker(100+t,p.staff.ROLES.keys()[t-6])
			person=w.node
			p.staff.workers.append(w)
			check(person.has_node("Tool"),"equipment retained "+str(t))
		var scale:float=person.scale.x
		check(is_equal_approx(scale,.72 if t==3 else 1.),"family scale "+str(t))
		var lo:=INF
		var hi:=-INF
		var slip:=0.
		var foot:Node3D=person.get_node("LegL/KneeL/FootL")
		var anchor:Vector3
		var origin:=person.position
		for i in 121:
			var progress:=float(i)/120.
			person.position=origin+Vector3.FORWARD*(progress*1.22*scale)
			Figures.step(person,progress*TAU,true)
			var sole:Vector3=foot.global_transform*(Vector3.DOWN*Figures.ANKLE)
			if i==0:anchor=sole
			if i<=60:slip=maxf(slip,sole.distance_to(anchor))
			lo=minf(lo,sole.y-origin.y)
			hi=maxf(hi,sole.y-origin.y)
		print("PROFILE ",t," scale ",scale," min ",lo," max ",hi," slip ",slip)
		check(slip<.001 and absf(lo-Figures.DECK)<.001 and hi-lo>.12*scale,"stationary planted foot, lift and deck height "+str(t))
		lod.set_far(person,str(t),true)
		var proxy:MeshInstance3D=person.get_node("CrowdLOD")
		var colors:PackedColorArray=proxy.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		var distinct:={}
		for color in colors:distinct[color]=true
		check(distinct.size()>=4 and proxy.mesh.get_surface_count()==1 and not foot.is_visible_in_tree(),"single painted proxy "+str(t))
		Figures.step(person,PI/2,true)
		var stride:Vector2=proxy.material_override.get_shader_parameter("stride")
		Figures.step(person,0.,false)
		check(stride.y>.1 and proxy.material_override.get_shader_parameter("stride")==Vector2.ZERO,"distant gait and stop "+str(t))
		lod.set_far(person,str(t),false)
		check(foot.is_visible_in_tree() and not proxy.visible,"articulation restored "+str(t))
	check(Figures.from_bake and Figures.library.size()==125,"loaded the complete baked wardrobe")
	var packed:=Figures.library
	Figures.library={}
	Figures.baking=true
	for t in 10:
		var avatar:=Node3D.new()
		Figures.dress(avatar,t)
		Figures.proxy(t)
		avatar.free()
	var changed:PackedStringArray=[]
	for key in Figures.library:
		var generated:Array=Figures.library[key].surface_get_arrays(0)
		if not packed.has(key):changed.append(key);continue
		var imported:Array=packed[key].surface_get_arrays(0)
		for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV2]:
			if generated[field]!=imported[field]:changed.append(key);break
	check(changed.is_empty(),"baked vertices, palettes, topology and limb channels match generator "+str(changed))
	Figures.library=packed
	Figures.baking=false
	root.size=Vector2i(844,390)
	p.set_view(false)
	p.camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	p.camera.keep_aspect=Camera3D.KEEP_HEIGHT
	p.camera.size=32.
	lod.update(p)
	check(lod.far_count==10,"small projected figures use distance meshes")
	p.camera.size=12.
	lod.update(p)
	check(lod.far_count==0,"close view restores all bodies")
	p.queue_free()
	await process_frame
	quit(1 if failures else 0)
