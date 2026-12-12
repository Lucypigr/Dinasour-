extends Node3D
## Batched geometry: a constant number of draw groups, rebuilt only on edits.
var data: RefCounted
var grid: MeshInstance3D
var groups := {}
var ghost_groups := {}
var cursor: MeshInstance3D
var gate_group: MultiMeshInstance3D
var open_gates: Array[Vector3i] = []
var habitat_group: MultiMeshInstance3D
var food_group: MultiMeshInstance3D
var meat_group: MultiMeshInstance3D
var water_group: MultiMeshInstance3D
var rest_group: MultiMeshInstance3D
var trough_group: MultiMeshInstance3D

func _init(model: RefCounted):
	data = model

func _ready():
	grid = MeshInstance3D.new()
	var lines := ImmediateMesh.new()
	var mat := material(Color(0.9,0.97,0.78,0.6),true)
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	for i in range(data.MIN,data.MAX+1):
		var a: Vector3 = data.vertex_world(Vector2i(i,data.MIN))
		var b: Vector3 = data.vertex_world(Vector2i(i,data.MAX))
		lines.surface_add_vertex(a+Vector3.UP*0.055)
		lines.surface_add_vertex(b+Vector3.UP*0.055)
		a = data.vertex_world(Vector2i(data.MIN,i))
		b = data.vertex_world(Vector2i(data.MAX,i))
		lines.surface_add_vertex(a+Vector3.UP*0.055)
		lines.surface_add_vertex(b+Vector3.UP*0.055)
	lines.surface_end()
	# Amber outline identifies the original park that must remain intact.
	lines.surface_begin(Mesh.PRIMITIVE_LINES,material(Color("f4bb65"),true))
	for r: Rect2 in data.PROTECTED:
		var corners := [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]
		for i in 4:
			for j in [i,(i+1)%4]:
				lines.surface_add_vertex(Vector3(corners[j].x,0.08,corners[j].y))
	lines.surface_end()
	grid.mesh = lines
	add_child(grid)
	grid.hide()
	for key in ["path", "rail", "post"]:
		groups[key] = batch(Color("c4a681") if key == "path" else Color("927153"))
		ghost_groups[key] = batch(Color("8ae093"))
	gate_group = batch(Color("d9ae62"))
	habitat_group = batch(Color("91b77b"))
	food_group = batch(Color("749847"))
	meat_group = batch(Color("a64e45"))
	water_group = batch(Color("529da7"))
	trough_group = batch(Color("897b66"))
	rest_group = batch(Color("d1b981"))
	cursor = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32,0.22,0.32)
	mesh.material = material(Color("8ae093"),true)
	cursor.mesh = mesh
	add_child(cursor)
	cursor.hide()
	rebuild()

func material(color: Color,unlit := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if unlit:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat

func batch(color: Color) -> MultiMeshInstance3D:
	var instance := MultiMeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.material = material(color)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	instance.multimesh = multi
	add_child(instance)
	return instance

func transform_at(p: Vector3,s: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(s),p)

func update_group(group: MultiMeshInstance3D, transforms: Array):
	var multi := group.multimesh
	multi.instance_count = transforms.size()
	for i in transforms.size():
		multi.set_instance_transform(i,transforms[i])
	group.visible = not transforms.is_empty()

func geometry(target: Dictionary, paths: Array, fences: Array, preview := false):
	var road: Array = []
	var rails: Array = []
	var posts: Array = []
	var vertices := {}
	for c in paths:
		var p: Vector3 = data.cell_world(c)
		road.append(transform_at(p+Vector3.UP*(0.085 if preview else 0.035),Vector3(2.0,0.07,2.0)))
	for e: Vector3i in fences:
		var p: Vector3 = data.edge_center(e)
		var size := Vector3(2,0.12,0.1) if e.z == 0 else Vector3(0.1,0.12,2)
		for h in [0.38,0.78] if preview or not data.gates.has(e) else []:
			rails.append(transform_at(p+Vector3.UP*(h+(0.07 if preview else 0)),size))
		vertices[Vector2i(e.x,e.y)] = true
		vertices[Vector2i(e.x,e.y)+(Vector2i.RIGHT if e.z == 0 else Vector2i.DOWN)] = true
	for v in vertices:
		posts.append(transform_at(data.vertex_world(v)+Vector3.UP*0.49,Vector3(0.13,0.98,0.13)))
	update_group(target.path,road)
	update_group(target.rail,rails)
	update_group(target.post,posts)

func rebuild():
	geometry(groups,data.paths.keys(),data.fences.keys())
	set_open_gates(open_gates)

func set_open_gates(active: Array[Vector3i]):
	open_gates = active.duplicate()
	var gates: Array = []
	for e: Vector3i in data.gates:
		var p: Vector3 = data.edge_center(e)
		var s := Vector3(1.75,0.65,0.13) if e.z == 0 else Vector3(0.13,0.65,1.75)
		if active.has(e):
			var hinge := p-(Vector3.RIGHT if e.z==0 else Vector3.BACK)*0.875
			var end := hinge+(Vector3.BACK if e.z==0 else Vector3.RIGHT)*0.875
			var swing := Vector3(0.13,0.65,1.75) if e.z==0 else Vector3(1.75,0.65,0.13)
			gates.append(transform_at(end+Vector3.UP*0.47,swing))
		else:
			gates.append(transform_at(p+Vector3.UP*0.47,s))
	update_group(gate_group,gates)

func highlight_habitat(cells: Array):
	var tiles: Array = []
	for c in cells:
		tiles.append(transform_at(data.cell_world(c)+Vector3.UP*0.025,Vector3(1.87,0.045,1.87)))
	update_group(habitat_group,tiles)

func show_food(food: Dictionary,meat: Dictionary={}):
	var piles: Array = []
	for c in food:
		if food[c] > 0:
			piles.append(transform_at(data.cell_world(c)+Vector3.UP*0.12,Vector3(0.58,0.24,0.58)))
	update_group(food_group,piles)
	piles=[]
	for c in meat:
		if meat[c]>0:
			piles.append(transform_at(data.cell_world(c)+Vector3(0.35,0.12,0),Vector3(0.58,0.24,0.58)))
	update_group(meat_group,piles)

func show_facilities(facilities: Dictionary):
	var water: Array = []
	var trough: Array = []
	var rest: Array = []
	for c in facilities:
		var p: Vector3 = data.cell_world(c)
		if facilities[c] == "water":
			trough.append(transform_at(p+Vector3.UP*0.14,Vector3(0.86,0.28,0.86)))
			water.append(transform_at(p+Vector3.UP*0.29,Vector3(0.68,0.05,0.68)))
		elif facilities[c] == "rest":
			rest.append(transform_at(p+Vector3.UP*0.07,Vector3(1.25,0.14,1.15)))
	update_group(water_group,water)
	update_group(trough_group,trough)
	update_group(rest_group,rest)

func show_grid(value: bool):
	grid.visible = value
	if not value:
		clear_preview()

func clear_preview():
	geometry(ghost_groups,[],[])
	cursor.hide()

func preview(plan: Dictionary,anchor: Vector3,has_anchor: bool,affordable: bool):
	var color := Color("8ae093") if plan.get("valid",false) and affordable else Color("e67062")
	if str(plan.get("kind","")).begins_with("remove"):
		color = Color("eb7768")
	for g: MultiMeshInstance3D in ghost_groups.values():
		g.multimesh.mesh.material.albedo_color = color
	var kind: String = plan.get("kind","")
	var items: Array = plan.get("items",[])
	geometry(ghost_groups,items if kind.ends_with("path") else [],items if kind.ends_with("fence") or kind == "gate" else [],true)
	cursor.visible = has_anchor
	cursor.position = anchor+Vector3.UP*0.15
