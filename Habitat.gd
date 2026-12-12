extends Node3D

const PARK_BOUNDS := Rect2(-55, -55, 110, 110)
const SITES = [Vector3(2,0,1.65), Vector3(-4,0,-2.1)]
const VIEW = Vector3(2,0,4.1)
var camera := Camera3D.new()
var animals: Array[Node3D] = []
var players: Array[AnimationPlayer] = []
var bowl := Node3D.new()
var meal: MeshInstance3D
var marker: MeshInstance3D
var materials := {}
var pool := Vector3(2.8,0,-1.7)
var starter_gate := Node3D.new()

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
	light.light_energy = 0.92
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("f7ecd1")
	world.environment.ambient_light_energy = 0.54
	add_child(world)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.8
	camera.position = Vector3(4,13,17)
	camera.look_at(Vector3(0,0,0.3))
	var ground := shape(self,Vector3(0,-0.1,0),Vector3(130,0.2,130),"758c55")
	var turf := ShaderMaterial.new()
	turf.shader = preload("res://art/meadow.gdshader")
	ground.material_override = turf
	var water := shape(self,pool,Vector3(4.0,0.09,2.13),"549889",true)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://art/pond.gdshader")
	water.material_override = surface
	add_child(preload("res://Marsh.gd").new())
	shape(self,Vector3(0,0.012,4.2),Vector3(24,0.035,1.55),"b99e7c")
	for z in [-3.3,3.3]:
		for x in range(-6,7,2):
			shape(self,Vector3(x,0.4,z),Vector3(0.13,0.8,0.13),"806749")
		shape(self,Vector3(1 if z>0 else 0,0.45,z),Vector3(10 if z>0 else 12,0.12,0.1),"9a805e")
	add_child(starter_gate)
	starter_gate.position = Vector3(-6,0,3.3)
	shape(starter_gate,Vector3(1,0.47,0),Vector3(1.9,0.65,0.13),"d9ae62")
	for x in [-6,6]:
		shape(self,Vector3(x,0.45,0),Vector3(0.1,0.12,6.7),"9a805e")
	for x in [-7.4,-6.2]:
		shape(self,Vector3(x,0.85,4.2),Vector3(0.18,1.7,0.18),"795738")
	shape(self,Vector3(-6.8,1.75,4.2),Vector3(1.65,0.34,0.6),"548779")
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for t in 19:
		var x := rng.randf_range(-14,14)
		var z := rng.randf_range(-13,-5)
		var h := rng.randf_range(1.7,3.1)
		shape(self,Vector3(x,h*.5,z),Vector3(.22,h,.21),"796750")
		for limb in 4:
			var dx := rng.randf_range(-1.05,1.05)
			var dz := rng.randf_range(-.75,.75)
			shape(self,Vector3(x+dx*.5,h*.87,z+dz*.5),Vector3(.12,h*.58,.13),"796750").rotation.z = -dx*.75
			shape(self,Vector3(x+dx,h+rng.randf_range(-.1,.8),z+dz),Vector3(2.2,1.6,1.9),["637b51","526d4a","819061","6d8054"][limb],true)
	for i in 24:
		var angle := rng.randf_range(0,TAU)
		var pos := pool+Vector3(2.12*cos(angle),.035,1.15*sin(angle))
		if pos.x<2.0 and pos.z>pool.z:
			continue
		var k := rng.randf_range(.15,.37)
		shape(self,pos,Vector3(k*1.6,k*.8,k),"908675",true).rotation.y = angle
	marker = shape(self,VIEW+Vector3(0,0.06,-1.45),Vector3(2.6,0.03,3.5),"d7c580")
	marker.hide()
	add_child(bowl)
	shape(bowl,Vector3(0,0.17,0),Vector3(1,0.34,0.7),"985d3d")
	meal = shape(bowl,Vector3(0,0.38,0),Vector3(0.8,0.22,0.55),"71933f",true)
	bowl.hide()
	for i in 2:
		spawn_body(Vector3(-2+i*2,0,0),1.0 if i==0 else 0.88)

func spawn_body(pos: Vector3, shade: float,species: String="capybara") -> Node3D:
	var body := Node3D.new()
	add_child(body)
	animals.append(body)
	var model: Node3D
	var original:=species in ["elephant","tiger","brachiosaurus","spinosaurus"]
	if original:
		model=preload("res://ParkAnimalModels.gd").new().build(species)
	elif species=="capybara":
		model=preload("res://art/capybara.glb").instantiate()
	else:
		model=load("res://art/species/%s.glb"%species).instantiate()
	body.add_child(model)
	if not original:
		model.rotation.y=PI/2
	if species=="capybara":
		model.scale=Vector3.ONE*1.5
		var coat:=ShaderMaterial.new()
		coat.shader=preload("res://art/coat.gdshader")
		coat.set_shader_parameter("shade",shade)
		for piece in model.find_children("*","MeshInstance3D",true,false):
			piece.material_override=coat
	else:
		var bounds:=AABB()
		var first:=true
		for piece: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			var box: AABB=(body.global_transform.affine_inverse()*piece.global_transform)*piece.get_aabb()
			bounds=box if first else bounds.merge(box)
			first=false
		var factor: float=preload("res://ParkSpecies.gd").DATA[species].length/maxf(bounds.size.x,bounds.size.z)
		model.scale=Vector3.ONE*factor
		model.position.y=-bounds.position.y*factor
		body.set_meta("focus_height",bounds.size.y*factor*0.45)
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	players.append(player)
	var clips:=player.get_animation_list()
	if not player.has_animation_library(""):
		player.add_animation_library("",AnimationLibrary.new())
	var lib:=player.get_animation_library("")
	for clip in ["idle","walk","eat"]:
		if not player.has_animation(clip):
			var source: String=clips[0]
			for candidate in clips:
				var lower:=candidate.to_lower()
				if lower.ends_with(clip) or (clip=="eat" and lower.contains("eating")):
					source=candidate
					break
				if clip=="eat" and lower.ends_with("idle"):
					source=candidate
			lib.add_animation(clip,player.get_animation(source).duplicate())
		player.get_animation(clip).loop_mode=Animation.LOOP_LINEAR
	player.play("idle")
	var length: float=preload("res://ParkSpecies.gd").DATA[species].length
	shape(body,Vector3(0,.018,0),Vector3(length,.018,length*0.54),"756b4d",true)
	body.position=pos
	return body

func set_starter_gate(open: bool):
	starter_gate.rotation.y = -PI/2 if open else 0.0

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
