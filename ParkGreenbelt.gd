extends Node3D
## Decorative pioneer woodland. It occupies no simulation cells and yields to edits.
const Canopy=preload("res://ParkCanopy.gd")
const SPECIES=["tree_oak_dark","tree_detailed","tree_thin","plant_bushLarge"]
var stands:Dictionary={}
var local_meshes:Dictionary={}
var shade:ImageTexture
var pending:=false
var park:Node

func _ready():
	park=get_parent().park
	schedule()

func populate(species:int,sector:Vector2i,list:Array):
	var key:=Vector3i(sector.x,species,sector.y)
	if not stands.has(key):
		var batch:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=local_meshes.get(species,Canopy.mesh(SPECIES[species]))
		batch.multimesh=mm
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)
		stands[key]=batch
	var m:MultiMesh=stands[key].multimesh
	m.instance_count=list.size()
	for j in list.size():m.set_instance_transform(j,list[j])

func _process(_delta:float):
	var camera:Camera3D=park.camera
	var overhead:=camera.projection==Camera3D.PROJECTION_ORTHOGONAL
	for key:Vector3i in stands:
		if key.y==3:continue
		var far:=camera.size>21 if overhead else camera.position.distance_to(Vector3(key.x*24+12,0,key.z*24+12))>33
		get_parent().tree_mesh(SPECIES[key.y],stands[key].multimesh,far)

func schedule():
	if not pending:
		pending=true
		regrow.call_deferred()

func regrow():
	pending=false
	if not is_inside_tree():return
	var d:RefCounted=park.construction
	var clear:Dictionary={}
	var mask:=Image.create(128,128,false,Image.FORMAT_RGB8)
	mask.fill(Color.BLACK)
	var offset:=Vector2i(32,32)
	for collection in [d.paths,d.entrance_cells,d.modules,d.wet_cells,d.transport_cells,d.painted,park.habitats.cell_region,park.guests.facilities,park.habitat_art.items,park.habitat_art.terrain,park.welfare.facilities]:
		for c in collection:
			if not c is Vector2i:continue
			clear[c]=true
	for c in d.decks:clear[d.physical_cell(c)]=true
	for e in d.fences:
		for c in d.adjacent_cells(e):clear[c]=true
	for c:Vector2i in d.paths:
		var q:=c+offset
		if Rect2i(0,0,128,128).has_point(q):mask.set_pixelv(q,Color.GREEN)
	var trees:Dictionary={}
	var r:=RandomNumberGenerator.new()
	r.seed=44101
	# Each island has a tall back, a low outer fringe and open sight lines.
	for i in 156:
		var centre:=Vector2(r.randf_range(-24,24),r.randf_range(-24,24))
		var heading:=r.randf_range(0,TAU)
		for j in 7:
			var v:=centre+Vector2(r.randf_range(-2.7,2.7),r.randf_range(-1.3,1.3)).rotated(heading)
			var c:=Vector2i(v.floor())
			var species:=r.randi_range(0,2) if j<3 else 3
			var size:=r.randf_range(2.8,5.6) if species!=3 else r.randf_range(.65,1.8)
			var yaw:=r.randf_range(0,TAU)
			if absf(v.x)<6 and v.y>-9 and v.y<4:continue
			if clear.has(c) or not d.flat_cell(c):continue
			if species!=3:
				var blocked:=false
				for n in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN,Vector2i.ONE,-Vector2i.ONE,Vector2i(1,-1),Vector2i(-1,1)]:
					if clear.has(c+n):blocked=true;break
				if blocked:continue
			var bounds:=Canopy.mesh(SPECIES[species]).get_aabb()
			var k:=size/bounds.size[bounds.size.max_axis_index()]
			var p:Vector3=d.grounded(Vector3(v.x*2,0,v.y*2+1.2))
			var b:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*k)
			p-=b*Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
			var bin_key:=Vector3i(floori(v.x/12),species,floori(v.y/12))
			if not trees.has(bin_key):trees[bin_key]=[]
			trees[bin_key].append(Transform3D(b,p))
			clear[c]=true
			for x in range(-1,2):
				for z in range(-1,2):
					var q:=c+offset+Vector2i(x,z)
					var color:=mask.get_pixelv(q)
					color.r=maxf(color.r,minf(size*.26,1.)/(1.+1.6*(x*x+z*z)))
					mask.set_pixelv(q,color)
	for key in stands:
		if not trees.has(key):stands[key].multimesh.instance_count=0
	for key in trees:populate(key.y,Vector2i(key.x,key.z),trees[key])
	if shade==null:shade=ImageTexture.create_from_image(mask)
	else:shade.update(mask)
	park.ground.material_override.set_shader_parameter("land_use",shade)
	park.terrain_editor.materials.grass.set_shader_parameter("land_use",shade)

func apply_seasonal_meshes(mesh_cache:Dictionary):
	for i in SPECIES.size():
		var original:=Canopy.mesh(SPECIES[i])
		if mesh_cache.has(original.get_instance_id()):local_meshes[i]=mesh_cache[original.get_instance_id()]
	for key in stands:
		if not local_meshes.has(key.y):continue
		var multi:MultiMesh=stands[key].multimesh
		var distant:=multi.has_meta("full_tree")
		if distant:get_parent().tree_mesh(SPECIES[key.y],multi,false)
		multi.mesh=local_meshes[key.y]
		if distant:get_parent().tree_mesh(SPECIES[key.y],multi,true)
