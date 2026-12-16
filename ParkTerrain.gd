extends Node3D
## Height edits use shared vertices; rendering, movement and picking sample the same surface.
const PRICE:=4
var park: Node
var mesh_view:=MeshInstance3D.new()
var marker:=MeshInstance3D.new()
var materials: Dictionary={}
var chunks:Dictionary={}
var dirty_signatures:Dictionary={}
const CHUNK:=16

func _init(p: Node):
	park=p

func _ready():
	add_child(mesh_view)
	add_child(marker)
	for key in ["grass","jungle","desert","alpine","mud","snow","leaf"]:
		materials[key]=preload("res://ParkFormalArt.gd").terrain_material(key)

	var outline:=StandardMaterial3D.new()
	outline.albedo_color=Color("e8f7a2")
	outline.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override=outline
	marker.hide()

func blocked(v: Vector2i) -> bool:
	var data: RefCounted=park.construction
	if data.vertex_protected(v): return true
	for offset: Vector2i in data.CORNERS:
		var c:=v-offset
		if (park.rainforest!=null and park.rainforest.occupied(c)) or (park.aquarium!=null and park.aquarium.occupied(c)) or (park.aviary!=null and park.aviary.props.has(c)) or (park.wetland!=null and park.wetland.props.has(c)) or park.staff.logistics.sites.has(c) or park.guests.facilities.has(c) or park.welfare.facilities.has(c) or park.habitat_art.items.has(c) or park.habitat_food.get(c,0)>0 or park.habitat_meat.get(c,0)>0 or park.habitat_eucalyptus.get(c,0)>0: return true
		for supply in park.specialist_food.values():
			if supply.get(c,0)>0:return true
		for egg in park.population.eggs:
			if data.cell(egg.position)==c: return true
	return false

func plan(c: Variant,kind: String,wide: bool=false) -> Dictionary:
	var data: RefCounted=park.construction
	var changes: Dictionary={}
	if not c is Vector2i or not data.within_cell(c) or kind not in ["raise","lower","flat"]: return changes
	var radius:=1 if wide else 0
	for x in range(-radius,radius+2):
		for z in range(-radius,radius+2):
			var v: Vector2i=c+Vector2i(x,z)
			if blocked(v): continue
			var old: int=data.level(v)
			var next:=clampi(old+1 if kind=="raise" else old-1 if kind=="lower" else old-signi(old),-data.HEIGHT_LIMIT,data.HEIGHT_LIMIT)
			if next!=old: changes[v]=next
	# Reject abrupt cliffs, but allow the brush to adjust reachable vertices.
	var changed:=true
	while changed:
		changed=false
		for v: Vector2i in changes.keys():
			for x in range(-1,2):
				for z in range(-1,2):
					var n:=v+Vector2i(x,z)
					if absi(int(changes[v])-int(changes.get(n,data.level(n))))>data.SLOPE_LIMIT:
						changes.erase(v)
						changed=true
						break
				if not changes.has(v): break
	return changes

func sculpt(c: Variant,kind: String,wide: bool=false) -> bool:
	if park.crisis.closed(): return park.habitat_art.fail("閉園期間不能施工")
	var changes:=plan(c,kind,wide)
	# Drain water before sculpting its vertices; avoid orphaned swim routes.
	for v in changes:
		for off in park.construction.CORNERS:
			if park.construction.wet_cells.has(v-off):return park.habitat_art.fail("先排水再修改池底")
	if changes.is_empty(): return park.habitat_art.fail("地形受保護、已達高度或坡度限制")
	var cost:=PRICE*(3 if wide else 1)
	if park.cash<cost: return park.habitat_art.fail("資金不足")
	if not park.construction.apply_heights(changes): return park.habitat_art.fail("地形限制")
	park.cash-=cost
	park.ledger[2]+=cost
	rebuild()
	park.construction_view.refresh_landscape()
	park.habitat_art.draw_terrain()
	if park.aviary!=null:park.aviary.invalidate()
	for a: Node3D in park.animals:
		a.position=park.construction.grounded(a.position)
		preload("res://ParkAnimalMotion.gd").align_shadow(a,park.construction)
	for w in park.staff.workers: w.node.position=park.construction.grounded(w.node.position)
	park.staff.draw_waste()
	select(c,wide)
	return park.habitat_art.finish("地形已更新")

func rebuild():
	var data: RefCounted=park.construction
	if data.size_index>0:
		mesh_view.hide();mesh_view.mesh=null
		rebuild_chunks(data)
		return
	for n in chunks.values():n.free()
	chunks.clear();dirty_signatures.clear()
	park.ground.visible=data.elevations.is_empty()
	mesh_view.visible=not data.elevations.is_empty()
	if data.elevations.is_empty():
		mesh_view.mesh=null
		return
	var surfaces: Dictionary={}
	var used: Dictionary={}
	for key in materials:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materials[key])
		surfaces[key]=st
	for x in range(data.MIN-7,data.upper()+7):
		for z in range(data.MIN-7,data.upper()+7):
			var c:=Vector2i(x,z)
			var key: String=park.habitat_art.terrain.get(c,"grass") if not data.flat_cell(c) else "grass"
			used[key]=true
			var st: SurfaceTool=surfaces[key]
			var a: Vector3=data.grounded(data.vertex_world(c))
			var b: Vector3=data.grounded(data.vertex_world(c+Vector2i.RIGHT))
			var d: Vector3=data.grounded(data.vertex_world(c+Vector2i.DOWN))
			var e: Vector3=data.grounded(data.vertex_world(c+Vector2i.ONE))
			for p: Vector3 in [a,b,d,b,e,d]: st.add_vertex(p)
	var result:=ArrayMesh.new()
	for key in used:
		var st: SurfaceTool=surfaces[key]
		st.generate_normals()
		st.index()
		st.commit(result)
	mesh_view.mesh=result

func select(c: Variant,wide: bool=false):
	marker.hide()
	if not c is Vector2i or not park.construction.within_cell(c): return
	var data: RefCounted=park.construction
	var im:=ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	var r:=1 if wide else 0
	for x in range(-r,r+1):
		for z in range(-r,r+1):
			var v: Vector2i=c+Vector2i(x,z)
			if not data.within_cell(v): continue
			for pair in [[Vector2i.ZERO,Vector2i.RIGHT],[Vector2i.RIGHT,Vector2i.ONE],[Vector2i.ONE,Vector2i.DOWN],[Vector2i.DOWN,Vector2i.ZERO]]:
				for off: Vector2i in pair:
					im.surface_add_vertex(data.grounded(data.vertex_world(v+off))+Vector3.UP*.055)
	im.surface_end()
	marker.mesh=im
	marker.show()

# Large maps use bounded mesh chunks. A shared vertex edit rebuilds only the
# affected chunks; unchanged height and material signatures preserve meshes.
func rebuild_chunks(data:RefCounted):
	park.ground.visible=data.elevations.is_empty()
	if data.elevations.is_empty():
		for n in chunks.values():n.free()
		chunks.clear();dirty_signatures.clear()
		return
	var keep:Dictionary={}
	var lower:int=data.MIN-7
	var upper:int=data.upper()+7
	var affected:Dictionary={}
	for v:Vector2i in data.elevations:
		for offset:Vector2i in data.CORNERS:
			var c:=v-offset
			var sector:=Vector2i(floori(float(c.x-lower)/CHUNK),floori(float(c.y-lower)/CHUNK))
			if not affected.has(sector):affected[sector]=[]
			affected[sector].append([v,data.elevations[v],park.habitat_art.terrain.get(c,"grass")])
	for x in range(lower,upper,CHUNK):
		for z in range(lower,upper,CHUNK):
			var id:=Vector2i((x-lower)/CHUNK,(z-lower)/CHUNK)
			var rect:=Rect2i(x,z,mini(CHUNK,upper-x),mini(CHUNK,upper-z))
			var sig:Array=[rect,affected.get(id,[])]
			keep[id]=true
			if dirty_signatures.get(id)==sig and chunks.has(id):continue
			var n:MeshInstance3D=chunks.get(id)
			if n==null:
				n=MeshInstance3D.new();add_child(n);chunks[id]=n
			n.mesh=chunk_mesh(data,rect)
			dirty_signatures[id]=sig
	for id in chunks.keys():
		if not keep.has(id):
			chunks[id].free();chunks.erase(id);dirty_signatures.erase(id)

func chunk_mesh(data:RefCounted,rect:Rect2i)->ArrayMesh:
	var surfaces:Dictionary={}
	for x in range(rect.position.x,rect.end.x):
		for z in range(rect.position.y,rect.end.y):
			var c:=Vector2i(x,z)
			var key:String=park.habitat_art.terrain.get(c,"grass") if not data.flat_cell(c) else "grass"
			if not surfaces.has(key):
				var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);st.set_material(materials[key]);surfaces[key]=st
			var st:SurfaceTool=surfaces[key]
			var a:Vector3=data.grounded(data.vertex_world(c))
			var b:Vector3=data.grounded(data.vertex_world(c+Vector2i.RIGHT))
			var d:Vector3=data.grounded(data.vertex_world(c+Vector2i.DOWN))
			var e:Vector3=data.grounded(data.vertex_world(c+Vector2i.ONE))
			for pos in [a,b,d,b,e,d]:st.add_vertex(pos)
	var result:=ArrayMesh.new()
	for st:SurfaceTool in surfaces.values():
		st.generate_normals();st.index();st.commit(result)
	return result
