extends Node3D
## Batched geometry: a constant number of draw groups, rebuilt only on edits.
var data: RefCounted
var grid: MeshInstance3D
var groups := {}
var styled_groups:Dictionary={}
const CATALOG=preload("res://ParkBuildCatalog.gd")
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
var landscape_tiles: MultiMeshInstance3D
var landscape_rocks: MultiMeshInstance3D
var landscape_shrubs: MultiMeshInstance3D

func _init(model: RefCounted):
	data = model

func _ready():
	grid = MeshInstance3D.new()
	refresh_grid()
	add_child(grid)
	grid.hide()
	for key in ["path", "rail", "post","curb","cap","slat"]:
		groups[key] = batch(Color({"path":"d5c1a0","rail":"53605a","post":"8e7759","curb":"a79a86","cap":"b8a17d","slat":"69786c"}[key]))
		ghost_groups[key] = batch(Color("8ae093"))
	gate_group = batch(Color("d9ae62"))
	habitat_group = batch(Color("a5c994"))
	food_group = batch(Color("749847"))
	meat_group = batch(Color("a64e45"))
	water_group = batch(Color("529da7"))
	trough_group = batch(Color("897b66"))
	landscape_tiles=batch(Color("8a9a59"))
	landscape_rocks=batch(Color("999387"))
	landscape_shrubs=batch(Color("52774c"))
	for group in [landscape_rocks,landscape_shrubs]:
		var mesh:=SphereMesh.new()
		mesh.radial_segments=7
		mesh.rings=3
		mesh.material=group.multimesh.mesh.material
		group.multimesh.mesh=mesh
	rest_group = batch(Color("d1b981"))
	cursor = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32,0.22,0.32)
	mesh.material = material(Color("8ae093"),true)
	cursor.mesh = mesh
	add_child(cursor)
	cursor.hide()
	rebuild()

func refresh_grid():
	var lines := ImmediateMesh.new()
	var mat := material(Color(0.9,0.97,0.78,0.6),true)
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	if data.elevations.is_empty():
		for i in range(data.MIN,data.MAX+1):
			for v: Vector2i in [Vector2i(i,data.MIN),Vector2i(i,data.MAX),Vector2i(data.MIN,i),Vector2i(data.MAX,i)]:
				lines.surface_add_vertex(data.vertex_world(v)+Vector3.UP*.055)
	else:
		for x in range(data.MIN,data.MAX+1):
			for z in range(data.MIN,data.MAX+1):
				var v:=Vector2i(x,z)
				for off: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
					var n:=v+off
					if n.x>data.MAX or n.y>data.MAX: continue
					for point: Vector2i in [v,n]:
						lines.surface_add_vertex(data.grounded(data.vertex_world(point))+Vector3.UP*.055)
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
	var curbs: Array=[]
	var caps: Array=[]
	var slats: Array=[]
	for c in paths:
		if not preview and data.path_styles.get(c,"legacy")!="legacy": continue
		var p: Vector3 = data.cell_world(c)
		road.append(transform_at(p+Vector3.UP*(0.085 if preview else 0.035),Vector3(2.0,0.07,2.0)))
		if not preview:
			for seam in [-.65,0.,.65]:
				slats.append(transform_at(p+Vector3(seam,.076,0),Vector3(.028,.014,1.94)))
			for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if not data.paths.has(c+d) and not data.entrance_cells.has(c+d):
					curbs.append(transform_at(p+Vector3(d.x*.94,.075,d.y*.94),Vector3(.12,.13,2.0) if d.x!=0 else Vector3(2.0,.13,.12)))
	for e: Vector3i in fences:
		if not preview and data.fence_styles.get(e,"legacy")!="legacy": continue
		var p: Vector3 = data.edge_center(e)
		var size := Vector3(2,0.12,0.1) if e.z == 0 else Vector3(0.1,0.12,2)
		for h in [0.30,0.82] if preview or not data.gates.has(e) else []:
			rails.append(transform_at(p+Vector3.UP*(h+(0.07 if preview else 0)),size))
		if not preview and not data.gates.has(e):
			for j in [-.65,-.22,.22,.65]:
				slats.append(transform_at(p+Vector3(j if e.z==0 else 0,.52,j if e.z==1 else 0),Vector3(.055,.67,.055)))
		vertices[Vector2i(e.x,e.y)] = true
		vertices[Vector2i(e.x,e.y)+(Vector2i.RIGHT if e.z == 0 else Vector2i.DOWN)] = true
	for v in vertices:
		posts.append(transform_at(data.vertex_world(v)+Vector3.UP*0.49,Vector3(0.17,0.98,0.17)))
		if not preview:
			caps.append(transform_at(data.vertex_world(v)+Vector3.UP*1.02,Vector3(.24,.10,.24)))
	update_group(target.path,road)
	update_group(target.rail,rails)
	update_group(target.post,posts)
	update_group(target.curb,curbs)
	update_group(target.cap,caps)
	update_group(target.slat,slats)

func rebuild():
	geometry(groups,data.paths.keys()+data.entrance_cells.keys().filter(func(c):return not data.paths.has(c)),data.fences.keys())
	draw_styles()
	set_open_gates(open_gates)
	refresh_landscape()

func add_style(out:Dictionary,color:String,p:Vector3,s:Vector3):
	if not out.has(color): out[color]=[]
	out[color].append(transform_at(p,s))

func draw_styles():
	var out:Dictionary={}
	for c in data.paths:
		var style:String=data.path_styles.get(c,"legacy")
		if style=="legacy": continue
		var p:Vector3=data.cell_world(c)
		var pal:Array=CATALOG.PALETTES[data.path_themes.get(c,"forest")]
		add_style(out,CATALOG.ROADS[style][2],p+Vector3.UP*.035,Vector3(1.98,.07,1.98))
		match style:
			"boardwalk":
				for i in 8: add_style(out,pal[0],p+Vector3((i-3.5)*.24,.08,0),Vector3(.22,.035,1.96))
			"pavers":
				for x in 3:
					for z in 3: add_style(out,pal[2],p+Vector3((x-1)*.65,.077,(z-1)*.65),Vector3(.62,.025,.62))
			"gravel":
				for i in 8: add_style(out,pal[2],p+Vector3(posmod(i*7,17)*.1-.8,.08,posmod(i*11,17)*.1-.8),Vector3(.12,.02,.09))
			"staff":
				for x in [-.72,.72]: add_style(out,"e3bd5a",p+Vector3(x,.08,0),Vector3(.10,.025,1.9))
			"concrete":
				add_style(out,pal[2],p+Vector3.UP*.076,Vector3(.04,.016,1.98))
	for e in data.fences:
		var style:String=data.fence_styles.get(e,"legacy")
		if style=="legacy": continue
		var p:Vector3=data.edge_center(e)
		var h:float=CATALOG.FENCES[style][2]
		var pal:Array=CATALOG.PALETTES[data.fence_themes.get(e,"forest")]
		var axis:=Vector3.RIGHT if e.z==0 else Vector3.BACK
		for x in [-.94,.94]: add_style(out,pal[0],p+axis*x+Vector3.UP*h*.5,Vector3(.16,h,.16))
		for x in [-.94,.94]:
			add_style(out,pal[2],p+axis*x+Vector3.UP*(h+.03),Vector3(.24,.11,.24))
			add_style(out,pal[2],p+axis*x+Vector3.UP*.08,Vector3(.24,.16,.24))
		if data.gates.has(e): continue
		var width:=1.84
		var depth:=.14 if style!="wall" else .32
		if style in ["glass","wall"]:
			add_style(out,"8bc9cd70" if style=="glass" else pal[2],p+Vector3.UP*h*.5,Vector3(width,h-.12,depth) if e.z==0 else Vector3(depth,h-.12,width))
		for y in [.15,h-.09]:
			add_style(out,pal[0],p+Vector3.UP*y,Vector3(2,.12,.16) if e.z==0 else Vector3(.16,.12,2))
		if style=="wood":
			add_style(out,pal[0],p+Vector3.UP*h*.53,Vector3(1.9,.18,.16) if e.z==0 else Vector3(.16,.18,1.9))
		elif style in ["mesh","steel"]:
			var num:=13 if style=="mesh" else 7
			for i in num: add_style(out,pal[1],p+axis*((i+1)*2.0/(num+1)-1)+Vector3.UP*h*.5,Vector3(.035 if style=="mesh" else .10,h,.035 if style=="mesh" else .10))
			if style=="mesh":
				for j in 5: add_style(out,pal[1],p+Vector3.UP*(j+1)*h/6,Vector3(1.9,.025,.035) if e.z==0 else Vector3(.035,.025,1.9))
	for color in out:
		if not styled_groups.has(color): styled_groups[color]=batch(Color(color))
	for color in styled_groups: update_group(styled_groups[color],out.get(color,[]))

func refresh_landscape():
	# Only visual floor and small boundary plants; never change collisions or pathfinding.
	var tiles: Array=[]
	var rocks: Array=[]
	var shrubs: Array=[]
	var map: RefCounted=get_parent().habitats
	for id in map.regions.size():
		if not map.usable(id): continue
		for c: Vector2i in map.regions[id].cells:
			if not data.flat_cell(c): continue
			var p: Vector3=data.cell_world(c)
			tiles.append(transform_at(p+Vector3.UP*.006,Vector3(1.99,.008,1.99)))
			if map.regions[id].entries.has(c): continue
			for d: Vector2i in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				if map.region_at(c+d)==id: continue
				var h: int=posmod(c.x*31+c.y*47+d.x*13+d.y*7,9)
				if h>2: continue
				var edge:=p+Vector3(d.x*.83,.1,d.y*.83)
				if h==0: rocks.append(transform_at(edge,Vector3(.36,.23,.34)))
				else: shrubs.append(transform_at(edge+Vector3.UP*.08,Vector3(.38,.36,.42)))
	update_group(landscape_tiles,tiles)
	update_group(landscape_rocks,rocks)
	update_group(landscape_shrubs,shrubs)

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
		if not data.flat_cell(c): continue
		tiles.append(transform_at(data.cell_world(c)+Vector3.UP*0.025,Vector3(1.87,0.045,1.87)))
	update_group(habitat_group,tiles)

func show_food(food: Dictionary,meat: Dictionary={}):
	var piles: Array = []
	for c in food:
		if food[c] > 0:
			piles.append(transform_at(data.grounded(data.cell_world(c))+Vector3.UP*0.12,Vector3(0.58,0.24,0.58)))
	update_group(food_group,piles)
	piles=[]
	for c in meat:
		if meat[c]>0:
			piles.append(transform_at(data.grounded(data.cell_world(c)+Vector3(0.35,0,0))+Vector3.UP*.12,Vector3(0.58,0.24,0.58)))
	update_group(meat_group,piles)

func show_facilities(facilities: Dictionary):
	var water: Array = []
	var trough: Array = []
	var rest: Array = []
	for c in facilities:
		var p: Vector3 = data.cell_world(c)
		var scale_factor:float=1.65 if get_parent().welfare.facility_sizes.get(c)=="large" else 1.0
		if facilities[c] == "water":
			trough.append(transform_at(p+Vector3.UP*0.14,Vector3(0.86*scale_factor,0.28,0.86)))
			water.append(transform_at(p+Vector3.UP*0.29,Vector3(0.68*scale_factor,0.05,0.68)))
		elif facilities[c] == "food":
			trough.append(transform_at(p+Vector3.UP*.14,Vector3(1.68,.28,.91)))
			for x in [-.72,.72]: trough.append(transform_at(p+Vector3(x,.31,0),Vector3(.12,.34,.91)))
		elif facilities[c] == "rest":
			rest.append(transform_at(p+Vector3.UP*0.07,Vector3(1.25,0.14,1.15)))
	update_group(water_group,water)
	update_group(trough_group,trough)
	update_group(rest_group,rest)

func show_grid(value: bool):
	grid.visible = value
	if value: refresh_grid()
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
	cursor.position = data.grounded(anchor)+Vector3.UP*0.15
