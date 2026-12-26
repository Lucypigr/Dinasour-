extends RefCounted
## Shared, normalized third-party meshes. All models are non-interactive visuals;
## authoritative path, footprint, collision and behavior stay in existing systems.
const BASE="res://art/formal/"
const Canopy=preload("res://ParkCanopy.gd")
static var meshes:Dictionary={}
static var textures:Dictionary={}
const HOUSES={"ticket":"building-type-i","food":"building-type-g","drink":"building-type-a","toilet":"building-type-p","restaurant":"building-type-b","souvenir":"building-type-d","prep":"building-type-j","rest":"building-type-s","maintenance":"building-type-q","cleaning":"building-type-n","lab":"building-type-h","hatchery":"building-type-m","vet":"building-type-u","visitor":"building-type-i"}
# Asset path and world size (width, height, depth). Existing catalog IDs remain stable.
const PROPS={
"tree":["world/tree_default",Vector3(1.7,2.3,1.7)],"oak":["world/tree_oak",Vector3(1.9,2.6,1.9)],"pine":["world/tree_pineTallA",Vector3(1.6,2.6,1.6)],
"grass_tuft":["world/grass_leafsLarge",Vector3(.8,.28,.8)],"bush":["world/plant_bushDetailed",Vector3(1.25,.75,1.2)],"flowers":["world/flower_yellowA",Vector3(.95,.48,.95)],"fern":["world/plant_flatTall",Vector3(1.0,.7,1.0)],"reeds":["world/grass_leafs",Vector3(.8,.65,.8)],
"palm":["nature/tree_palmDetailedTall",Vector3(1.9,2.5,1.9)],"bamboo":["nature/crops_bambooStageB",Vector3(1.5,2.1,1.5)],"cactus":["nature/cactus_tall",Vector3(1.0,1.65,1.0)],
"rock":["world/rock_largeA",Vector3(1.4,.65,1.2)],"pebbles":["world/stone_smallFlatA",Vector3(.8,.23,.8)],"boulder":["nature/rock_largeC",Vector3(1.6,1.0,1.5)],"pillar":["world/rock_tallB",Vector3(.9,1.65,.9)],"rockery":["world/rock_largeB",Vector3(1.7,.9,1.65)],"cave":["nature/cliff_cave_rock",Vector3(1.85,1.35,1.8)],
"seat":["furniture/bench",Vector3(1.5,.9,.65)],"lamp":["roads/light-curved",Vector3(.62,1.8,.62)],"planter":["suburban/planter",Vector3(1.65,.65,1.65)],"sign":["nature/sign",Vector3(1.2,1.5,.4)],"flag":["platformer/flag",Vector3(.8,1.65,.6)],"statue":["nature/statue_head",Vector3(.9,1.25,.8)],"arch":["survival/structure-roof",Vector3(1.85,1.8,.80)],"lantern":["furniture/lampRoundFloor",Vector3(.45,1.2,.45)],"urn":["nature/pot_large",Vector3(.65,.85,.65)],
"log":["world/log",Vector3(1.35,.45,.55)],"fallen_tree":["nature/log_large",Vector3(1.75,.65,1.05)],"stumps":["nature/stump_roundDetailed",Vector3(1.4,.75,1.2)],"scratch":["nature/stump_roundDetailed",Vector3(.7,1.25,.7)],"shelter":["survival/structure-roof",Vector3(1.75,1.35,1.65)],"canopy":["survival/structure-canvas",Vector3(1.75,1.5,1.65)],"indoor":["nature/tent_detailedOpen",Vector3(1.8,1.45,1.7)],"puzzle":["platformer/crate",Vector3(.95,.65,.9)],"puzzle_feeder":["survival/box-open",Vector3(.86,.55,.68)],"climber":["platformer/ladder",Vector3(1.2,1.45,.8)],"tunnel":["nature/cliff_cave_rock",Vector3(1.4,1.2,1.2)]
}
static func path(key:String)->String:
	if key.begins_with("world/"):return "res://art/"+key+".glb"
	return BASE+key+(".obj" if key.begins_with("furniture/") else ".glb")

static func collect(node:Node,t:Transform3D,groups:Dictionary):
	var transform:=t
	if node is Node3D: transform=t*node.transform
	if node is MeshInstance3D and node.mesh!=null:
		for i in node.mesh.get_surface_count():
			var mat:Material=node.get_active_material(i)
			var id:int=mat.get_instance_id() if mat!=null else 0
			if not groups.has(id):
				var st:=SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				st.set_material(mat)
				groups[id]=st
			groups[id].append_from(node.mesh,i,transform)
	for ch in node.get_children():collect(ch,transform,groups)

static func mesh(key:String)->Mesh:
	if meshes.has(key):return meshes[key]
	var kit=preload("res://ParkEnclosure.gd")
	var module:Variant=kit.SOURCES.find_key(key)
	if module!=null:
		meshes[key]=kit.mesh(module)
		return meshes[key]
	if key.begins_with("world/") and Canopy.supports(key.get_file()):
		meshes[key]=Canopy.mesh(key.get_file())
		return meshes[key]
	var r:=load(path(key))
	var result:=ArrayMesh.new()
	if r is PackedScene:
		var n:Node=r.instantiate()
		var groups:Dictionary={}
		collect(n,Transform3D.IDENTITY,groups)
		for st:SurfaceTool in groups.values():st.commit(result)
		n.free()
	elif r is Mesh:
		meshes[key]=r
		return r
	else:
		push_error("Missing formal model "+key)
		return null
	meshes[key]=result
	return result

static func transform(key:String,position:Vector3,extent:Vector3,yaw:=0.0)->Transform3D:
	var m:=mesh(key)
	if m==null:return Transform3D.IDENTITY
	var a:=m.get_aabb()
	var scale:=extent/Vector3(maxf(a.size.x,.001),maxf(a.size.y,.001),maxf(a.size.z,.001))
	var basis:=Basis(Vector3.UP,yaw)*Basis.from_scale(scale)
	var offset:=Vector3(a.get_center().x,a.position.y,a.get_center().z)
	return Transform3D(basis,position-basis*offset)

static func add(parent:Node3D,key:String,position:Vector3,extent:Vector3,yaw:=0.0)->MeshInstance3D:
	var m:=mesh(key)
	if m==null:return null
	var n:=MeshInstance3D.new()
	n.name=key.get_file().replace("-","_")
	n.mesh=m
	n.transform=transform(key,position,extent,yaw)
	n.set_meta("formal_source",path(key))
	parent.add_child(n)
	return n

static func prop(parent:Node3D,key:String)->bool:
	if not PROPS.has(key):return false
	var row:Array=PROPS[key]
	add(parent,row[0],Vector3.ZERO,row[1])
	return true

static func texture(key:String)->Texture2D:
	if not textures.has(key):textures[key]=load(BASE+"terrain/"+key+".jpg")
	return textures[key]

static func terrain_material(key:String)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/formal_surface.gdshader")
	mat.set_shader_parameter("surface_tex",texture(key))
	mat.set_shader_parameter("tint",Color({"grass":"a4cc87","mud":"bba883","jungle":"87986e","desert":"e6cea0","alpine":"c4c8be","snow":"e9f2f7","leaf":"d6b18a","pavers":"e0d6c0","boardwalk":"dcba91","gravel":"d0cab8","concrete":"d4d6c9"}.get(key,"ffffff")))
	var organic:=key in ["grass","mud","jungle","desert","alpine","snow","leaf"]
	mat.set_shader_parameter("organic",organic)
	mat.set_shader_parameter("repeat_scale",.36 if organic else .52)
	return mat

static func thumbnail(key:String)->Texture2D:
	var filename:String=HOUSES.get(key,{"bench":"bench","bin":"trashcan","pavilion":"building-type-g","education":"building-type-i"}.get(key,""))
	if filename.is_empty():return null
	var p:=BASE+"thumbs/"+filename+".png"
	return load(p) if ResourceLoader.exists(p) else null
