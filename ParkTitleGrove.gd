extends Node3D
## The title is a non-interactive habitat. Never plant over player-owned cells.
const Art = preload("res://ParkFormalArt.gd")

func _ready():
	var rng := RandomNumberGenerator.new()
	rng.seed = 834
	var groups := {}
	for i in 96:
		var a := rng.randf_range(-.35,3.45)
		var radius := rng.randf_range(4.6,8.2)
		var pos := Vector3(cos(a)*radius,0,-sin(a)*radius)
		var key := "world/plant_bushDetailed"
		var size := Vector3(1.55,1.05,1.4)
		if i%3==0:
			key = "world/tree_detailed_dark" if i%2 else "world/tree_oak"
			size = Vector3(3.6,4.7,3.6)
		elif i%5==0:
			key = "world/rock_largeB"
			size = Vector3(2.2,1.15,1.7)
		_plant(groups,key,pos,size*rng.randf_range(.7,1.25),a)
	for i in 90:
		var a := rng.randf_range(-.55,3.65)
		var pos := Vector3(2.8+2.29*cos(a),.01,-1.7-1.37*sin(a))
		pos += Vector3(rng.randf_range(-.2,.2),0,rng.randf_range(-.16,.16))
		var key := "world/grass_leafsLarge" if i%4 else "world/flower_yellowA"
		_plant(groups,key,pos,Vector3(.36,.52,.36)*rng.randf_range(.55,1.2),a)
	for key in groups:
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = Art.mesh(key)
		batch.instance_count = groups[key].size()
		for i in batch.instance_count:
			batch.set_instance_transform(i,groups[key][i])
		var plants := MultiMeshInstance3D.new()
		plants.multimesh = batch
		# Keep the palette local to the diorama, leaving the shared imports intact.
		var surface := StandardMaterial3D.new()
		var hues := {"world/tree_oak":"48683d","world/tree_detailed_dark":"22463e",
			"world/plant_bushDetailed":"457350","world/rock_largeB":"807564",
			"world/grass_leafsLarge":"59763c"}
		if hues.has(key):
			surface.albedo_color = Color(hues[key])
			surface.roughness = .94
			plants.material_override = surface
		add_child(plants)

func _plant(groups: Dictionary,key: String,pos: Vector3,size: Vector3,yaw: float):
	if not groups.has(key):
		groups[key] = []
	groups[key].append(Art.transform(key,pos,size,yaw))
