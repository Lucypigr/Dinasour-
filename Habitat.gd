extends Node3D

const PARK_BOUNDS := Rect2(-55, -55, 110, 110)
const SITES = [Vector3(2,0,1.65), Vector3(-4,0,-2.1)]
const VIEW = Vector3(2,0,4.1)
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var animals: Array[Node3D] = []
var players: Array[AnimationPlayer] = []
var bowl := Node3D.new()
var meal: MeshInstance3D
var marker: MeshInstance3D
var materials := {}
var sphere_mesh: SphereMesh
var box_mesh: BoxMesh
var pool := Vector3(2.8,0,-1.7)
var starter_gate := Node3D.new()

func shape(parent: Node3D, pos: Vector3, size: Vector3, color: String, round_shape := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	if round_shape:
		if sphere_mesh==null:
			sphere_mesh=SphereMesh.new()
			sphere_mesh.radial_segments=10
			sphere_mesh.rings=5
			sphere_mesh.height=1
			sphere_mesh.radius=0.5
		node.mesh=sphere_mesh
	else:
		if box_mesh==null:
			box_mesh=BoxMesh.new()
		node.mesh=box_mesh
	if not materials.has(color):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(color)
		materials[color] = mat
	node.material_override = materials[color]
	parent.add_child(node)
	node.position = pos
	node.scale = size
	return node

var ground: MeshInstance3D

func _ready():
	var light := sun
	add_child(light)
	light.rotation_degrees = Vector3(-55,-30,0)
	light.light_energy = .76
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 40.0
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("f7ecd1")
	world.environment.ambient_light_energy = 0.47
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("b2c8bb")
	world.environment.fog_enabled=true
	world.environment.fog_light_color=Color("b7c8ba")
	world.environment.fog_density=.003
	add_child(world)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 11.8
	camera.position = Vector3(4,13,17)
	camera.look_at(Vector3(0,0,0.3))
	ground = shape(self,Vector3(0,-0.1,0),Vector3(260,0.2,260),"758c55")
	var turf := ShaderMaterial.new()
	turf.shader = preload("res://art/meadow.gdshader")
	turf.set_shader_parameter("grass_tex",preload("res://art/formal/terrain/grass.jpg"))
	turf.set_shader_parameter("mud_tex",preload("res://art/formal/terrain/mud.jpg"))
	ground.material_override = turf
	var water := shape(self,pool,Vector3(4.0,0.09,2.13),"549889",true)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://art/pond.gdshader")
	water.material_override = surface
	add_child(preload("res://Marsh.gd").new())
	var formal=preload("res://ParkFormalArt.gd")
	var trail:=shape(self,Vector3(0,.041,4.2),Vector3(24,.065,1.9),"d6c09c")
	trail.material_override=formal.terrain_material("pavers")
	for z in [-3.3,3.3]:
		for x in range(-5,6,2):
			if z>0 and x==-5:continue
			formal.add(self,"nature/fence_simpleHigh",Vector3(x,0,z),Vector3(2.02,1.0,.2))
	add_child(starter_gate)
	starter_gate.position = Vector3(-6,0,3.3)
	formal.add(starter_gate,"nature/fence_gate",Vector3(1,.14,0),Vector3(1.9,.65,.13))
	for x in [-6,6]:
		for z in [-2.2,0,2.2]:
			formal.add(self,"nature/fence_simpleHigh",Vector3(x,0,z),Vector3(2.2,1.0,.2),PI/2)
	formal.add(self,"survival/structure-roof",Vector3(-6.8,0,4.2),Vector3(1.65,1.95,.85))
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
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
	var body := create_animal_visual(self,shade,species)
	animals.append(body)
	players.append(body.get_meta("animation_player"))
	body.position=pos
	return body

func create_animal_visual(parent: Node3D,shade: float,species: String) -> Node3D:
	var body:=Node3D.new()
	parent.add_child(body)
	var model: Node3D
	var original:=species in ["elephant","tiger","spinosaurus"] and not ResourceLoader.exists("res://art/species/%s.glb"%species)
	if original:
		model=preload("res://ParkAnimalModels.gd").new().build(species)
	elif species=="capybara":
		model=preload("res://art/capybara.glb").instantiate()
	else:
		model=load("res://art/species/%s.glb"%species).instantiate()
	body.add_child(model)
	model.set_meta("procedural",original)
	if not original:
		model.rotation.y=0.0 if preload("res://ParkSpecies.gd").MARINE.has(species) else PI/2
		if species in ["rockhopper","beaver"]:model.rotation.x=-PI/2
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
		var flight_data:Dictionary=preload("res://ParkSpecies.gd").FLIGHT
		if flight_data.has(species) and flight_data[species][0]>0:factor=minf(preload("res://ParkSpecies.gd").DATA[species].length/maxf(.05,bounds.size.x),float(flight_data[species][0])/maxf(.05,bounds.size.z))
		model.scale=Vector3.ONE*factor
		model.position.y=-bounds.position.y*factor
		body.set_meta("focus_height",bounds.size.y*factor*0.45)
		# Some legacy GLBs carry both skin inverse-bind unit scaling and node
		# scaling. Raw Mesh.get_aabb() does not describe their rendered skin.
		var fit:Dictionary=preload("res://ParkModelFit.gd").DATA
		if fit.has(species):
			var corrected:Array=fit[species]
			model.scale=Vector3.ONE*float(corrected[0])
			model.position=Vector3(corrected[2],corrected[1],corrected[3])
			body.set_meta("focus_height",float(corrected[4]))

	# Stance distance in rig metres, before growth and species normalization.
	# See tools/remaster_savanna.py for the linear part of each foot trajectory.
	var contact_m:float={"lion":.56,"giraffe":1.09,"zebra":.74}.get(species,0.)
	if contact_m>0:
		body.set_meta("gait_cycle_m",Vector2(contact_m/.62,contact_m*1.22/.44))
	# These eight authored models used sRGB palette values in a linear GLTF slot.
	# Correct once on the shared imported materials (not per animal instance).
	if (species in preload("res://ParkSpecies.gd").REPTILES_11 and species not in ["green_iguana","amazon_milk_frog","white_lipped_tree_frog"]) or (species in preload("res://ParkSpecies.gd").PHASE243 and species not in ["rockhopper","beaver"]) or species in preload("res://ParkSpecies.gd").PHASE244 or species in ["whale_shark","ocellaris_clownfish","ichthyosaurus","mosasaurus","plesiosaurus","california_sea_lion","sea_otter","hawksbill","reef_manta","giant_pacific_octopus","moon_jelly"]:
		for piece:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
			for n in piece.mesh.get_surface_count():
				var mat:Material=piece.get_active_material(n)
				if mat is StandardMaterial3D and not mat.has_meta("pond_wetland_palette"):
					mat.albedo_color=mat.albedo_color.srgb_to_linear()
					mat.set_meta("pond_wetland_palette",true)
	# Some imported rigs store their entire coat in COLOR_0. Bind each colored
	# surface independently so uncolored parts and the capybara shader stay intact.
	for piece:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if not piece.mesh is ArrayMesh:
			continue
		for n in piece.mesh.get_surface_count():
			if not (piece.mesh.surface_get_format(n) & Mesh.ARRAY_FORMAT_COLOR):
				continue
			var mat := piece.get_active_material(n) as StandardMaterial3D
			if mat != null and not mat.vertex_color_use_as_albedo:
				mat.vertex_color_use_as_albedo = true
				mat.vertex_color_is_srgb = true
	body.set_meta("exhibit_animal",preload("res://ParkSpecies.gd").EXHIBIT.has(species))
	model.set_meta("base_y",model.position.y)
	model.set_meta("original_visual_scale",model.scale)
	model.set_meta("original_visual_y",model.position.y)
	var player:=model.find_child("AnimationPlayer",true,false) as AnimationPlayer
	body.set_meta("animation_player",player)
	preload("res://ParkAnimalMotion.gd").install(model,player,species)
	body.set_meta("motion_sources",model.get_meta("motion_sources"))
	body.set_meta("motion_model",model)
	body.set_meta("motion_rate",1.0)
	player.play("idle")
	var length: float=preload("res://ParkSpecies.gd").DATA[species].length
	preload("res://ParkAnimalMotion.gd").add_shadow(body,length)
	if preload("res://ParkSpecies.gd").MARINE.has(species):body.get_meta("contact_shadow").visible=false
	return body

func set_starter_gate(open: bool):
	starter_gate.rotation.y = -PI/2 if open else 0.0

func visitor() -> Node3D:
	var person := Node3D.new()
	add_child(person)
	var color: String=["477d88","c47857","76905b","927ea1","d5af67"][get_child_count()%5]
	for x in [-.105,.105]:
		var leg:=shape(person,Vector3(x,.22,0),Vector3(.17,.44,.19),"4c5156",true)
		leg.name="LegL" if x<0 else "LegR"
		shape(person,Vector3(x,.05,-.045),Vector3(.17,.10,.27),"323b3b",true)
	shape(person,Vector3(0,.61,0),Vector3(.35,.42,.25),color,true)
	for x in [-.23,.23]:
		var arm:=shape(person,Vector3(x,.55,0),Vector3(.12,.35,.13),color,true)
		arm.name="ArmL" if x<0 else "ArmR"
	shape(person,Vector3(0,.93,0),Vector3(.29,.32,.27),"d2aa84",true)
	shape(person,Vector3(0,1.03,.015),Vector3(.30,.14,.29),"4f493d",true)
	return person

func focus_point(p: Vector2) -> Vector3:
	var ray := camera.project_ray_normal(p)
	var origin := camera.project_ray_origin(p)
	return origin - ray * (origin.y / ray.y)
