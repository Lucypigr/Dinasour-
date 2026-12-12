extends RefCounted
# Original lightweight articulated meshes for four species not covered by the licensed packs.
var mats := {}
func part(parent: Node3D, p: Vector3, s: Vector3, color: String, angle:=0.0) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radial_segments=12
	mesh.rings=6
	n.mesh=mesh
	if not mats.has(color):
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(color)
		m.roughness=0.92
		mats[color]=m
	n.material_override=mats[color]
	parent.add_child(n)
	n.position=p
	n.scale=s
	n.rotation.z=angle
	return n
func joint(parent: Node3D,n: String,p: Vector3) -> Node3D:
	var j:=Node3D.new()
	j.name=n
	parent.add_child(j)
	j.position=p
	return j
func build(species: String) -> Node3D:
	var root:=Node3D.new()
	var color: String={"elephant":"8c9297","tiger":"d58835","brachiosaurus":"74936e","spinosaurus":"7e8b69"}[species]
	var biped:=species=="spinosaurus"
	var tall:=species=="brachiosaurus"
	var elephant:=species=="elephant"
	var tiger:=species=="tiger"
	var y:=1.05 if tiger else 1.6 if elephant else 2.0
	var torso:=joint(root,"Torso",Vector3(0,y,0))
	part(torso,Vector3.ZERO,Vector3(2.1,1.12,0.95),color)
	var head:=joint(torso,"Head",Vector3(0.88,0.25,0))
	if tall:
		part(head,Vector3(0.33,1.06,0),Vector3(0.46,2.55,0.47),color,-0.25)
		part(head,Vector3(0.65,2.16,0),Vector3(0.83,0.43,0.43),color)
	elif biped:
		part(head,Vector3(0.35,0.35,0),Vector3(0.58,1.0,0.46),color,-0.62)
		part(head,Vector3(0.96,0.68,0),Vector3(1.35,0.38,0.42),color)
		part(head,Vector3(0.96,0.49,0),Vector3(1.25,0.13,0.38),"b7ac83")
		for i in 7:
			part(head,Vector3(0.42+i*0.15,0.55,0.18),Vector3(0.08,0.13,0.06),"e6dec3")
		for i in 8:
			part(torso,Vector3(-1.0+i*0.25,0.35+sin(i*PI/8)*0.54,0),Vector3(0.4,0.95+sin(i*PI/8)*0.4,0.13),"b26c47")
	else:
		part(head,Vector3(0.25,0,0),Vector3(0.88,0.82,0.74),color)
		if elephant:
			for z in [-1,1]:
				part(head,Vector3(-0.04,0,z*0.5),Vector3(0.55,1.01,0.24),"777e83")
				part(head,Vector3(0.68,-0.28,z*0.25),Vector3(0.72,0.13,0.13),"eee0b4",0.25)
			for i in 6:
				part(head,Vector3(0.56+0.09*i,-0.2-i*0.17,0),Vector3(0.32-i*0.022,0.39,0.31-i*0.02),color,0.2)
		else:
			for z in [-1,1]:
				part(head,Vector3(0.1,0.38,z*0.26),Vector3(0.25,0.26,0.18),color)
				part(head,Vector3(0.55,-0.15,z*0.15),Vector3(0.38,0.3,0.3),"e9d8b7")
			for i in 5:
				for z in [-1,1]:
					part(torso,Vector3(-0.75+i*0.34,0.08,z*0.43),Vector3(0.13,0.72,0.09),"302d27",0.24)
	for z in [-1,1]:
		var eye:=Vector3(0.54,0.12,z*0.32)
		if tall: eye=Vector3(0.88,2.2,z*0.2)
		if biped: eye=Vector3(0.67,0.8,z*0.21)
		part(head,eye,Vector3(0.09,0.09,0.06),"262c28")
	var legs: Array[Node3D]=[]
	for x in ([-0.3] if biped else [-0.72,0.72]):
		for z in [-1,1]:
			var leg:=joint(torso,"Leg%d"%legs.size(),Vector3(x,-0.22,z*0.34))
			legs.append(leg)
			part(leg,Vector3(0,-(y-0.22)*0.48,0),Vector3(0.43 if elephant or biped else 0.25,y-0.22,0.38 if elephant else 0.27),color)
			part(leg,Vector3(0.12,-y+0.35,0),Vector3(0.43,0.23,0.34),color)
	var tail:=joint(torso,"Tail",Vector3(-1.0,0,0))
	for i in range(4 if elephant else 8):
		part(tail,Vector3(-0.19-i*0.19,-i*0.04,0),Vector3(0.48-i*0.025,0.29-i*0.019,0.29-i*0.02),"302d27" if tiger and i%2==1 else color)
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	root.add_child(player)
	var lib:=AnimationLibrary.new()
	player.add_animation_library("",lib)
	for clip in ["idle","walk","eat"]:
		var anim:=Animation.new()
		anim.length=1.2
		anim.loop_mode=Animation.LOOP_LINEAR
		for i in legs.size():
			if clip!="walk": continue
			var track:=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Torso/%s:rotation:z"%legs[i].name))
			var swing:=0.31 if i%2==0 else -0.31
			for k in 3: anim.track_insert_key(track,k*0.6,swing if k%2==0 else -swing)
		var track:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track,NodePath("Torso/Head:rotation:z"))
		for k in 3: anim.track_insert_key(track,k*0.6,-0.18 if clip=="eat" else 0.025*sin(k*PI/2))
		var tail_track:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tail_track,NodePath("Torso/Tail:rotation:y"))
		for k in 3: anim.track_insert_key(tail_track,k*0.6,0.12 if k%2==0 else -0.12)
		lib.add_animation(clip,anim)
	return root
