extends RefCounted
# Original lightweight articulated meshes for four species not covered by the licensed packs.
var mats := {}
var skin_color: String=""
var skin_pattern:=0
func part(parent: Node3D, p: Vector3, s: Vector3, color: String, angle:=0.0) -> MeshInstance3D:
	var n:=MeshInstance3D.new()
	var mesh:=SphereMesh.new()
	mesh.radial_segments=16
	mesh.rings=8
	n.mesh=mesh
	if not mats.has(color):
		if color==skin_color:
			var m:=ShaderMaterial.new()
			m.shader=preload("res://art/skin.gdshader")
			m.set_shader_parameter("base",Color(color))
			m.set_shader_parameter("pattern",skin_pattern)
			mats[color]=m
		else:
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
	if species=="brachiosaurus":
		return preload("res://art/species/brachiosaurus.glb").instantiate()
	var root:=Node3D.new()
	var color: String={"elephant":"8c9297","tiger":"d58835","brachiosaurus":"74936e","spinosaurus":"7e8b69"}[species]
	skin_color=color
	skin_pattern=1 if species=="tiger" else 2 if species=="elephant" else 3
	var biped:=species=="spinosaurus"
	var tall:=species=="brachiosaurus"
	var elephant:=species=="elephant"
	var tiger:=species=="tiger"
	var y:=1.05 if tiger else 1.6 if elephant else 2.0
	var torso:=joint(root,"Torso",Vector3(0,y,0))
	part(torso,Vector3.ZERO,Vector3(2.1,1.12,0.95),color)
	part(torso,Vector3(.56,-.03,0),Vector3(.97,1.05,.89),color)
	part(torso,Vector3(-.64,-.09,0),Vector3(.93,.92,.91),color)
	part(torso,Vector3(.05,-.35,0),Vector3(1.35,.47,.73),"b6a47e" if species!="elephant" else color)
	var head:=joint(torso,"Head",Vector3(0.88,0.25,0))
	if tall:
		part(head,Vector3(0.33,1.06,0),Vector3(0.46,2.55,0.47),color,-0.25)
		part(head,Vector3(0.65,2.16,0),Vector3(0.83,0.43,0.43),color)
		part(head,Vector3(.91,2.08,0),Vector3(.44,.22,.37),"ccb895")
		for z in [-1,1]:
			part(head,Vector3(.98,2.27,z*.14),Vector3(.055,.04,.035),"38392a")
	elif biped:
		part(head,Vector3(0.35,0.35,0),Vector3(0.58,1.0,0.46),color,-0.62)
		part(head,Vector3(0.96,0.68,0),Vector3(1.35,0.38,0.42),color)
		part(head,Vector3(0.96,0.49,0),Vector3(1.25,0.13,0.38),"b7ac83")
		for i in 7:
			part(head,Vector3(0.42+i*0.15,0.55,0.18),Vector3(0.08,0.13,0.06),"e6dec3")
		for z in [-1,1]:
			part(torso,Vector3(.65,-.32,z*.42),Vector3(.46,.16,.14),color,-.55)
			part(torso,Vector3(.91,-.53,z*.44),Vector3(.32,.12,.13),"c0b18b",.23)
		for i in 8:
			part(torso,Vector3(-1.0+i*0.25,0.35+sin(i*PI/8)*0.54,0),Vector3(0.4,0.95+sin(i*PI/8)*0.4,0.13),"b26c47")
	else:
		part(head,Vector3(0.25,0,0),Vector3(0.88,0.82,0.74),color)
		if elephant:
			for z in [-1,1]:
				part(head,Vector3(-0.04,0,z*0.5),Vector3(0.55,1.01,0.24),"777e83")
				part(head,Vector3(0.68,-0.28,z*0.25),Vector3(0.72,0.13,0.13),"eee0b4",0.25)
			var trunk:=joint(head,"Trunk",Vector3(.58,-.15,0))
			for i in 7:
				part(trunk,Vector3(.075*i+.015*i*i,-i*.15,0),Vector3(.35-i*.025,.42-i*.015,.32-i*.024),color,.22+.10*i)
			part(trunk,Vector3(1.12,-.91,0),Vector3(.16,.16,.18),"737b7e")
		else:
			for z in [-1,1]:
				part(head,Vector3(0.1,0.38,z*0.26),Vector3(0.25,0.26,0.18),color)
				part(head,Vector3(0.55,-0.15,z*0.15),Vector3(0.38,0.3,0.3),"e9d8b7")
			part(head,Vector3(.70,-.04,0),Vector3(.25,.16,.24),"49382c")
			for z in [-1,1]:
				part(head,Vector3(.16,.44,z*.26),Vector3(.15,.12,.12),"cfa480")
	for z in [-1,1]:
		var eye:=Vector3(0.54,0.12,z*0.32)
		if tall: eye=Vector3(0.88,2.2,z*0.2)
		if biped: eye=Vector3(0.67,0.8,z*0.21)
		part(head,eye,Vector3(.11,.1,.072),"e5b65e")
		part(head,eye+Vector3(.02,0,z*.025),Vector3(.06,.065,.04),"252921")
	var legs: Array[Node3D]=[]
	for x in ([-0.3] if biped else [-0.72,0.72]):
		for z in [-1,1]:
			var leg:=joint(torso,"Leg%d"%legs.size(),Vector3(x,-0.22,z*0.34))
			legs.append(leg)
			part(leg,Vector3(0,-(y-0.22)*0.48,0),Vector3(0.43 if elephant or biped else 0.25,y-0.22,0.38 if elephant else 0.27),color)
			part(leg,Vector3(0.12,-y+0.35,0),Vector3(0.43,0.23,0.34),color)
			for toe in [-1,0,1]:
				part(leg,Vector3(.30,-y+.34,toe*.10),Vector3(.12,.09,.08),"b7ac91" if not tiger else "6e563b")
	var tail:=joint(torso,"Tail",Vector3(-1.0,0,0))
	for i in range(4 if elephant else 8):
		part(tail,Vector3(-0.19-i*0.19,-i*0.04,0),Vector3(0.48-i*0.025,0.29-i*0.019,0.29-i*0.02),"302d27" if tiger and i%2==1 else color)
	var player:=AnimationPlayer.new()
	player.name="AnimationPlayer"
	root.add_child(player)
	var lib:=AnimationLibrary.new()
	player.add_animation_library("",lib)
	for clip in ["idle","walk","eat","run","drink","rest","alert","social","forage"]:
		var anim:=Animation.new()
		anim.length=0.8 if clip=="run" else 2.0 if clip=="rest" else 1.2
		anim.loop_mode=Animation.LOOP_LINEAR
		var duration:=anim.length
		var walking: bool=clip in ["walk","run"]
		for i in legs.size():
			var track:=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(track,NodePath("Torso/%s:rotation:z"%legs[i].name))
			var swing: float=(.46 if clip=="run" else .31) * (1.0 if (i==0 or i==3) else -1.0)
			for k in 5: anim.track_insert_key(track,k*duration/4,swing*cos(k*PI/2) if walking else 0.0)
		var track:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(track,NodePath("Torso/Head:rotation:z"))
		var dip: float={"eat":-.25,"drink":-.42,"rest":-.12,"forage":-.22,"alert":.12,"social":-.04}.get(clip,0.0)
		for k in 5: anim.track_insert_key(track,k*duration/4,dip+sin(k*PI/2)*(.06 if clip in ["eat","drink","forage"] else .025))
		var turn:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(turn,NodePath("Torso/Head:rotation:y"))
		var yaw: float={"alert":.32,"social":.24,"forage":.15}.get(clip,.02)
		for k in 5: anim.track_insert_key(turn,k*duration/4,yaw*sin(k*PI/2))
		var bob:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(bob,NodePath("Torso:position:y"))
		for k in 5: anim.track_insert_key(bob,k*duration/4,y+sin(k*PI/2)*(.07 if clip=="run" else .035 if walking else .015))
		if elephant:
			var trunk_track:=anim.add_track(Animation.TYPE_VALUE)
			anim.track_set_path(trunk_track,NodePath("Torso/Head/Trunk:rotation:z"))
			for k in 5: anim.track_insert_key(trunk_track,k*duration/4,sin(k*PI/2)*.16+(.37 if clip in ["eat","drink","forage"] else 0.0))
		var tail_track:=anim.add_track(Animation.TYPE_VALUE)
		anim.track_set_path(tail_track,NodePath("Torso/Tail:rotation:y"))
		for k in 5: anim.track_insert_key(tail_track,k*duration/4,(.22 if clip=="run" else .10)*cos(k*PI/2))
		lib.add_animation(clip,anim)
	return root
