extends Node3D
## Batched geometry: a constant number of draw groups, rebuilt only on edits.
var data: RefCounted
var grid: MeshInstance3D
var facility_ghost:=MeshInstance3D.new()
var paving:Dictionary={}
var formal_groups:Dictionary={}
const ART=preload("res://ParkFormalArt.gd")
const ROAD_TEXTURE={"legacy":"pavers","gravel":"gravel","boardwalk":"boardwalk","pavers":"pavers","concrete":"concrete","staff":"concrete"}
const KIT=preload("res://ParkEnclosure.gd")
var ghost_edges:Dictionary={}
const FENCE_MODEL={"legacy":"platformer/fence-low-straight","wood":"nature/fence_simpleHigh","mesh":"roads/construction-fence","steel":"survival/fence-fortified","wall":"survival/structure-metal-wall"}
const CATALOG=preload("res://ParkBuildCatalog.gd")
var ghost_path:MultiMeshInstance3D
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
	ghost_path=batch(Color("8ae093"))
	gate_group = batch(Color("d9ae62"))
	gate_group.multimesh.mesh=KIT.mesh("gate")
	gate_group.multimesh.use_custom_data=true
	gate_group.multimesh.use_colors=true
	habitat_group = batch(Color("a5c994"))
	food_group = batch(Color("749847"))
	meat_group = batch(Color("a64e45"))
	water_group = batch(Color("529da7"))
	trough_group = batch(Color("897b66"))
	for kind in ["grass","meat","water","trough"]:
		var group:MultiMeshInstance3D={"grass":food_group,"meat":meat_group,"water":water_group,"trough":trough_group}[kind]
		group.multimesh.mesh=preload("res://ParkFeedArt.gd").mesh(kind)
	landscape_tiles=batch(Color("8a9a59"))
	landscape_tiles.multimesh.mesh.material=ART.terrain_material("grass")
	landscape_rocks=batch(Color("999387"))
	landscape_shrubs=batch(Color("52774c"))
	landscape_rocks.multimesh.mesh=ART.mesh("world/rock_smallA")
	landscape_shrubs.multimesh.mesh=ART.mesh("world/plant_bushSmall")
	rest_group = batch(Color("d1b981"))
	rest_group.multimesh.mesh=preload("res://ParkBedding.gd").build()
	cursor = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.32,0.22,0.32)
	mesh.material = material(Color("8ae093"),true)
	cursor.mesh = mesh
	add_child(facility_ghost)
	facility_ghost.hide()
	facility_ghost.transparency=.38
	add_child(cursor)
	cursor.hide()
	rebuild()

func refresh_grid():
	var lines := ImmediateMesh.new()
	var mat := material(Color(0.9,0.97,0.78,0.6),true)
	lines.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	if data.elevations.is_empty():
		for i in range(data.MIN,data.upper()+1):
			for v: Vector2i in [Vector2i(i,data.MIN),Vector2i(i,data.upper()),Vector2i(data.MIN,i),Vector2i(data.upper(),i)]:
				lines.surface_add_vertex(data.vertex_world(v)+Vector3.UP*.055)
	else:
		for x in range(data.MIN,data.upper()+1):
			for z in range(data.MIN,data.upper()+1):
				var v:=Vector2i(x,z)
				for off: Vector2i in [Vector2i.RIGHT,Vector2i.DOWN]:
					var n:=v+off
					if n.x>data.upper() or n.y>data.upper(): continue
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
		if multi.use_colors:multi.set_instance_color(i,Color.WHITE)
	group.visible = not transforms.is_empty()

func preview_paths(paths:Array):
	var road:=[]
	for c in paths:
		road.append(transform_at(data.cell_world(c)+Vector3.UP*.085,Vector3(2,.07,2)))
	update_group(ghost_path,road)

func modules(edges:Array,plan:Dictionary={})->Dictionary:
	var parts:={}
	var points:={}
	var kind:String=plan.get("kind","")
	for e:Vector3i in edges:
		var style:String=plan.get("styles",{}).get(e,plan.get("style",data.fence_styles.get(e,"legacy")))
		if not CATALOG.FENCES.has(style):style="legacy"
		var theme:String=plan.get("theme",data.fence_themes.get(e,"forest"))
		var h:float=CATALOG.FENCES[style][2]
		var gate:bool=data.gates.has(e) or kind=="gate" or plan.get("gates",[]).has(e)
		var v:=Vector2i(e.x,e.y)
		for point in [v,v+(Vector2i.RIGHT if e.z==0 else Vector2i.DOWN)]:
			var pillar:Dictionary=points.get(point,{"height":0.,"wide":false,"theme":theme})
			if h>pillar.height:
				pillar.height=h
				pillar.theme=theme
			pillar.wide=pillar.wide or gate or style=="glass"
			points[point]=pillar
		if not gate or not plan.is_empty():
			var piece:String="gate" if gate else style
			var t:=gate_pose(e,false,h) if gate else KIT.place(data.edge_center(e),0. if e.z==0 else PI/2)
			if not parts.has(piece):parts[piece]=[[],[]]
			parts[piece][0].append(t)
			parts[piece][1].append(KIT.theme_code(theme))
	for point in points:
		var pillar:Dictionary=points[point]
		var piece:String="jamb" if pillar.wide else "post"
		if not parts.has(piece):parts[piece]=[[],[]]
		parts[piece][0].append(KIT.place(data.vertex_world(point),0.,Vector3(1,pillar.height,1)))
		parts[piece][1].append(KIT.theme_code(pillar.theme))
	return parts

func preview_edges(plan:Dictionary,color:Color):
	var parts:=modules(plan.get("items",[]),plan)
	for key in parts:
		if not ghost_edges.has(key):
			var node:=KIT.mount(self,key,[])
			node.material_override=material(Color(color,.65),true)
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ghost_edges[key]=node
		var node:MultiMeshInstance3D=ghost_edges[key]
		node.material_override.albedo_color=Color(color,.65)
		update_group(node,parts[key][0])
	for key in ghost_edges:
		if not parts.has(key):update_group(ghost_edges[key],[])

func rebuild():
	draw_styles()
	set_open_gates(open_gates)
	refresh_landscape()

func paving_tile(key:String)->Mesh:
	if not paving.has(key):
		var tile:=BoxMesh.new()
		var mat:=ShaderMaterial.new()
		mat.shader=preload("res://art/trail.gdshader")
		mat.set_shader_parameter("surface_tex",ART.texture(key))
		mat.set_shader_parameter("border_tex",ART.texture("concrete"))
		mat.set_shader_parameter("finish",{"boardwalk":1,"concrete":2}.get(key,0))
		tile.material=mat
		paving[key]=tile
	return paving[key]

func path_mask(c:Vector2i,staff:bool)->int:
	var mask:=0
	var dirs:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
	for i in dirs.size():
		var next:Vector2i=c+dirs[i]
		if not (data.paths.has(next) or data.entrance_cells.has(next)) or (staff and data.path_styles.get(next)!="staff"):
			mask|=1<<i
	return mask

func formal_batch(key:String,m:Mesh,transforms:Array,colors:Array=[]):
	if not formal_groups.has(key):
		var group:=MultiMeshInstance3D.new()
		group.name="Formal_"+key.replace("/","_").replace(":","_")
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=m
		multi.use_custom_data=not colors.is_empty()
		multi.use_colors=multi.use_custom_data
		group.multimesh=multi
		group.set_meta("formal_source",ART.path(key) if "/" in key else ART.BASE+"terrain/"+key.trim_prefix("surface:")+".jpg")
		if not key.begins_with("surface:"):group.set_meta("formal_source","res://ParkEnclosure.gd")
		add_child(group)
		formal_groups[key]=group
	update_group(formal_groups[key],transforms)
	for i in colors.size():formal_groups[key].multimesh.set_instance_custom_data(i,colors[i])

func push_transform(out:Dictionary,key:String,t:Transform3D):
	if not out.has(key):out[key]=[]
	out[key].append(t)

func draw_styles():
	var out:Dictionary={}
	var markings:Dictionary={}
	for c in data.paths.keys()+data.entrance_cells.keys().filter(func(cell):return not data.paths.has(cell)):
		if data.shaped_paths.has(c):continue
		var style:String=data.path_styles.get(c,"legacy")
		var p:Vector3=data.cell_world(c)
		var texture_key:String=ROAD_TEXTURE[style]
		push_transform(out,"surface:"+texture_key,transform_at(p+Vector3.UP*.045,Vector3(1.995,.075,1.995)))
		var mask:=path_mask(c,style=="staff")
		var group:="surface:"+texture_key
		if not markings.has(group):markings[group]=[]
		var crosswise:=int(bool(mask&4))+int(bool(mask&8))>int(bool(mask&1))+int(bool(mask&2))
		var theme:=KIT.theme_code(data.path_themes.get(c,"forest"))
		markings[group].append(Color(mask/16.,1. if style=="staff" else 0.,theme.r,1. if crosswise else 0.))
	var active:Dictionary={}
	var parts:=modules(data.fences.keys())
	for piece:String in parts:
		# Preserve construction batch identifiers used by saves' visual audits.
		var key:String="building/column-wide" if piece=="jamb" else FENCE_MODEL.get(piece,KIT.SOURCES[piece])
		active[key]=true
		formal_batch(key,KIT.mesh(piece),parts[piece][0],parts[piece][1])
	for key:String in out:
		formal_batch(key,paving_tile(key.trim_prefix("surface:")),out[key],markings[key])
	for key in formal_groups:
		if not out.has(key) and not active.has(key):update_group(formal_groups[key],[])

func formal_count(key:String)->int:
	return formal_groups[key].multimesh.instance_count if formal_groups.has(key) else 0

func refresh_landscape():
	if is_instance_valid(get_parent().landscape):get_parent().landscape.woodland.schedule()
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
				if h==0: rocks.append(ART.transform("world/rock_smallA",edge-Vector3.UP*.1,Vector3(.36,.23,.34)))
				else: shrubs.append(ART.transform("world/plant_bushSmall",edge-Vector3.UP*.1,Vector3(.38,.36,.42)))
	update_group(landscape_tiles,tiles)
	update_group(landscape_rocks,rocks)
	update_group(landscape_shrubs,shrubs)

func gate_pose(e:Vector3i,opened:bool,requested_height:float=0.)->Transform3D:
	var p:Vector3=data.edge_center(e)
	var h:float=requested_height if requested_height>0 else CATALOG.FENCES[data.fence_styles.get(e,"legacy")][2]
	var yaw:=0. if e.z==0 else -PI/2
	if opened:
		p-=(Vector3.RIGHT if e.z==0 else Vector3.BACK)*.875
		p+=(Vector3.BACK if e.z==0 else Vector3.RIGHT)*.875
		yaw=-PI/2 if e.z==0 else 0.
	return KIT.place(p+Vector3.UP*.055,yaw,Vector3(1,h-.09,1))

func set_open_gates(active:Array[Vector3i]):
	open_gates=active.duplicate()
	var gates:=[]
	var colors:=[]
	for e:Vector3i in data.gates:
		gates.append(gate_pose(e,active.has(e)))
		colors.append(KIT.theme_code(data.fence_themes.get(e,"forest")))
	update_group(gate_group,gates)
	for i in colors.size():gate_group.multimesh.set_instance_custom_data(i,colors[i])

func highlight_habitat(cells: Array):
	var tiles: Array = []
	for c in cells:
		if not data.flat_cell(c): continue
		tiles.append(transform_at(data.cell_world(c)+Vector3.UP*0.025,Vector3(1.87,0.045,1.87)))
	update_group(habitat_group,tiles)

func show_food(food: Dictionary,meat: Dictionary={}):
	var plants:Array=[]
	var portions:Array=[]
	for c in food.keys()+meat.keys().filter(func(k):return not food.has(k)):
		var raised:bool=get_parent().welfare.facilities.get(c)=="food"
		var p:Vector3=data.grounded(data.cell_world(c))
		var both:bool=food.get(c,0)>0 and meat.get(c,0)>0
		for greens in [true,false]:
			var count:int=(food if greens else meat).get(c,0)
			if count<=0:continue
			var x:=(-.35 if greens else .35) if both else 0.
			var y:=.29+.018*mini(5,count) if raised else .11
			var width:=1.48 if raised and not both else .86
			var group:=plants if greens else portions
			group.append(transform_at(p+Vector3(x,y,0),Vector3(width,1.,.88)))
	update_group(food_group,plants)
	update_group(meat_group,portions)

func water_level(c:Vector2i)->int:
	var p:=get_parent()
	if not p.staff.serviceable(c):return 0
	var cap:float=p.welfare.water_capacity(c)
	return ceili(8.*p.staff.water_stock.get(c,cap)/cap)

func show_facilities(facilities: Dictionary):
	var water:Array=[]
	var trough:Array=[]
	var rest:Array=[]
	for c in facilities:
		var p:Vector3=data.grounded(data.cell_world(c))
		var width:=1.42 if get_parent().welfare.facility_sizes.get(c)=="large" else .86
		if facilities[c]=="water":
			trough.append(transform_at(p,Vector3(width,1.,.86)))
			var level:=water_level(c)
			if level>0:water.append(transform_at(p+Vector3.UP*(.155+.025*level),Vector3(width,1.,.86)))
		elif facilities[c]=="food":
			trough.append(transform_at(p,Vector3(1.68,1.,.91)))
		elif facilities[c]=="rest":
			rest.append(transform_at(p+Vector3.UP*.07,Vector3(1.25,.14,1.15)))
	update_group(water_group,water)
	update_group(trough_group,trough)
	update_group(rest_group,rest)

func facility_preview(kind:String,target:Variant,allowed:bool):
	facility_ghost.visible=allowed and target is Vector2i and not kind.is_empty()
	if not facility_ghost.visible:return
	var bed:=kind=="rest"
	facility_ghost.mesh=rest_group.multimesh.mesh if bed else trough_group.multimesh.mesh
	facility_ghost.position=data.grounded(data.cell_world(target))+Vector3.UP*(.07 if bed else 0.)
	facility_ghost.scale={"rest":Vector3(1.25,.14,1.15),"water":Vector3(.86,1,.86),"large_water":Vector3(1.42,1,.86),"food":Vector3(1.68,1,.91)}[kind]

func show_grid(value: bool):
	grid.visible = value
	if value: refresh_grid()
	if not value:
		clear_preview()

func clear_preview():
	preview_paths([])
	preview_edges({},Color.WHITE)
	cursor.hide()

func preview(plan: Dictionary,anchor: Vector3,has_anchor: bool,affordable: bool):
	var color := Color("8ae093") if plan.get("valid",false) and affordable else Color("e67062")
	if str(plan.get("kind","")).begins_with("remove"):
		color = Color("eb7768")
	ghost_path.multimesh.mesh.material.albedo_color=color
	cursor.mesh.material.albedo_color=color
	var kind: String = plan.get("kind","")
	var items: Array = plan.get("items",[])
	preview_paths(items if kind.ends_with("path") else [])
	preview_edges(plan if kind.ends_with("fence") or kind=="gate" else {},color)
	cursor.visible = has_anchor
	cursor.position = data.grounded(anchor)+Vector3.UP*0.15
