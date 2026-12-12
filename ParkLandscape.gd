extends Node3D
## Scenic geometry is strictly decorative. The grid, costs and navigation remain unchanged.
var park: Node
var batches: Dictionary={}
var counts: Dictionary={}
var rng:=RandomNumberGenerator.new()

func _init(p: Node):
	park=p

func _ready():
	rng.seed=46017
	# Dense woodland only inside the protected northern band. Open land remains buildable.
	for i in 52:
		var p:=Vector3(rng.randf_range(-17.0,17.0),0,rng.randf_range(-15.0,-5.2))
		tree(p,rng.randf_range(0.76,1.3),i%3)
	for i in 48:
		var p:=Vector3(rng.randf_range(-17.0,17.0),0,rng.randf_range(-15.0,-5.3))
		bush(p,rng.randf_range(0.55,1.0))
	# Protected woodland and distant scenery outside the construction grid.
	for i in 56:
		var angle:=float(i)/56.0*TAU
		var p:=Vector3(cos(angle)*rng.randf_range(56.0,61.0),0,sin(angle)*rng.randf_range(56.0,61.0))
		if absf(p.x)<53 and absf(p.z)<53: continue
		tree(p,rng.randf_range(1.1,1.85),i%3)
	# Small planting beds at the starter enclosure corners, away from the path.
	for p in [Vector3(-5.5,0,-2.65),Vector3(5.45,0,-2.7),Vector3(-5.3,0,2.5),Vector3(5.4,0,2.55)]:
		bush(p,0.55)
		for j in 3:
			detail("rock",p+Vector3(rng.randf_range(-.45,.45),.12,rng.randf_range(-.35,.35)),Vector3(.36,.24,.31),"a49b84")
	# Walkway furnishing: remain outside its public navigation centreline.
	for x in [-10.5,-3.5,3.5,10.5]:
		var p:=Vector3(x,0,5.0)
		detail("box",p+Vector3.UP*.08,Vector3(.64,.16,.46),"a49b84")
		detail("cyl",p+Vector3.UP*.8,Vector3(.11,1.6,.11),"34483e")
		detail("box",p+Vector3(0,1.61,0),Vector3(.35,.22,.31),"f2dfae")
		detail("box",p+Vector3(0,1.76,0),Vector3(.44,.10,.42),"34483e")
	# Entry arch, oriented over the beginning of the pedestrian route.
	for z in [3.22,5.18]:
		detail("box",Vector3(-11.25,1.05,z),Vector3(.29,2.1,.32),"a98b67")
		detail("box",Vector3(-11.25,.22,z),Vector3(.48,.44,.5),"83796b")
	detail("box",Vector3(-11.25,2.12,4.2),Vector3(.36,.27,2.29),"795b40")
	detail("box",Vector3(-11.25,2.43,4.2),Vector3(.42,.44,1.82),"2e6252")
	detail("box",Vector3(-11.25,2.69,4.2),Vector3(.62,.10,2.18),"d6b889")
	for key in batches:
		var group: MultiMeshInstance3D=batches[key]
		var transforms: Array=counts[key]
		group.multimesh.instance_count=transforms.size()
		for i in transforms.size():
			group.multimesh.set_instance_transform(i,transforms[i])

func detail(kind: String,p: Vector3,s: Vector3,color: String,angle:=0.0):
	var key:=kind+color
	if not batches.has(key):
		var mesh: PrimitiveMesh
		match kind:
			"cone":
				var cone:=CylinderMesh.new()
				cone.top_radius=0.0
				cone.bottom_radius=0.5
				cone.height=1.0
				cone.radial_segments=7
				mesh=cone
			"cyl":
				var cylinder:=CylinderMesh.new()
				cylinder.top_radius=0.34
				cylinder.bottom_radius=0.5
				cylinder.height=1.0
				cylinder.radial_segments=7
				mesh=cylinder
			"rock":
				var rock:=SphereMesh.new()
				rock.radial_segments=7
				rock.rings=3
				rock.height=1.0
				rock.radius=0.5
				mesh=rock
			_:
				mesh=BoxMesh.new()
		var mat:=StandardMaterial3D.new()
		mat.albedo_color=Color(color)
		mat.roughness=1.0
		mesh.material=mat
		var group:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=mesh
		group.multimesh=multi
		add_child(group)
		batches[key]=group
		counts[key]=[]
	var basis:=Basis(Vector3.UP,angle).scaled(s)
	counts[key].append(Transform3D(basis,p))

func tree(p: Vector3,k: float,kind: int):
	var trunk:=2.4*k
	detail("cyl",p+Vector3.UP*trunk*.5,Vector3(.31*k,trunk,.31*k),"79644b")
	if kind==0:
		for j in 3:
			detail("cone",p+Vector3.UP*(1.6+j*.77)*k,Vector3(2.7-j*.55,2.4-j*.12,2.7-j*.55)*k,["365e45","4e7550","6f8c55"][j],rng.randf_range(0,TAU))
	else:
		var colors:=["3b6547","52784c","759451"] if kind==1 else ["4d6744","72834a","a0a05a"]
		for j in 5:
			var angle:=j*TAU/5
			var center:=p+Vector3(cos(angle)*.58,2.45+rng.randf_range(-.25,.35),sin(angle)*.58)*k
			detail("rock",center,Vector3(1.85,1.75,1.74)*k,colors[j%3],angle)
		detail("rock",p+Vector3.UP*3.08*k,Vector3(1.8,1.5,1.7)*k,colors[2])

func bush(p: Vector3,k: float):
	for j in 3:
		detail("rock",p+Vector3((j-1)*.35,.28,0)*k,Vector3(.82,.65,.73)*k,["4c7042","7f9854","5c7f48"][j])
