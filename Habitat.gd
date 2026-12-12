extends Node3D

const SITES = [Vector3(2,0,1.65), Vector3(-4,0,-2.1)]
const VIEW = Vector3(2,0,4.1)
var camera := Camera3D.new()
var animals: Array[Node3D] = []
var heads: Array[Node3D] = []
var bowl := Node3D.new()
var meal: MeshInstance3D
var marker: MeshInstance3D
var materials := {}
var pool := Vector3(2.8,0,-1.7)

func shape(parent: Node3D, pos: Vector3, size: Vector3, color: String, round_shape := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if round_shape:
		var mesh := SphereMesh.new()
		mesh.radial_segments = 10
		mesh.rings = 5
		mesh.height = 1
		mesh.radius = 0.5
		node.mesh = mesh
	else:
		node.mesh = BoxMesh.new()
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		materials[color] = mat
	node.material_override = materials[color]
	parent.add_child(node)
	node.position = pos
	node.scale = size
	return node

func _ready():
	var light := DirectionalLight3D.new()
	add_child(light)
	light.rotation_degrees = Vector3(-55,-30,0)
	light.light_energy = 1.2
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("f7ecd1")
	world.environment.ambient_light_energy = 0.65
	add_child(world)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.8
	camera.position = Vector3(4,13,17)
	camera.look_at(Vector3(0,0,0.3))
	shape(self,Vector3(0,-0.48,0),Vector3(23,0.75,14),"8ca980")
	shape(self,Vector3(0,-0.07,0),Vector3(13,0.14,6.6),"b5c685")
	shape(self,pool,Vector3(3.5,0.14,2.1),"66b8bd",true)
	shape(self,Vector3(0,0,4.2),Vector3(16,0.1,1.3),"d6bc99")
	for z in [-3.3,3.3]:
		for x in range(-6,7,2):
			shape(self,Vector3(x,0.4,z),Vector3(0.13,0.8,0.13),"806749")
		shape(self,Vector3(0,0.45,z),Vector3(12,0.12,0.1),"9a805e")
	for x in [-6,6]:
		shape(self,Vector3(x,0.45,0),Vector3(0.1,0.12,6.7),"9a805e")
	for x in [-7.4,-6.2]:
		shape(self,Vector3(x,0.85,4.2),Vector3(0.18,1.7,0.18),"795738")
	shape(self,Vector3(-6.8,1.75,4.2),Vector3(1.65,0.34,0.6),"548779")
	for x in [-7,0,6]:
		shape(self,Vector3(x,0.75,-4.4),Vector3(0.28,1.5,0.28),"926f54")
		shape(self,Vector3(x,2,-4.4),Vector3(2.4,2.1,2.4),"58886c",true)
	marker = shape(self,VIEW+Vector3(0,0.06,-1.45),Vector3(2.6,0.03,3.5),"d7c580")
	marker.hide()
	add_child(bowl)
	shape(bowl,Vector3(0,0.17,0),Vector3(1,0.34,0.7),"985d3d")
	meal = shape(bowl,Vector3(0,0.38,0),Vector3(0.8,0.22,0.55),"71933f",true)
	bowl.hide()
	for i in 2:
		var body := Node3D.new()
		add_child(body)
		animals.append(body)
		var fur := "ae784b" if i == 0 else "906347"
		shape(body,Vector3(0,0.51,0),Vector3(1.25,0.72,0.75),fur,true)
		var head := Node3D.new()
		body.add_child(head)
		head.position = Vector3(0.48,0.68,0)
		heads.append(head)
		shape(head,Vector3(0.16,0,0),Vector3(0.64,0.56,0.55),fur,true)
		shape(head,Vector3(0.40,-0.07,0),Vector3(0.35,0.32,0.44),"806046",true)
		for side in [-1,1]:
			shape(head,Vector3(0,0.23,side*0.16),Vector3(0.14,0.17,0.1),fur,true)
			shape(head,Vector3(0.23,0.08,side*0.25),Vector3(0.07,0.07,0.05),"332e2a",true)
			for x in [-0.35,0.35]:
				shape(body,Vector3(x,0.20,side*0.2),Vector3(0.18,0.32,0.18),fur)
		body.position = Vector3(-2+i*2,0,0)

func visitor() -> Node3D:
	var person := Node3D.new()
	add_child(person)
	shape(person,Vector3(0,0.44,0),Vector3(0.33,0.75,0.34),"416f7a",true)
	shape(person,Vector3(0,0.95,0),Vector3.ONE*0.34,"c69772",true)
	return person

func focus_point(p: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(p)
	var origin := camera.project_ray_origin(p)
	return origin - ray * (origin.y / ray.y)
