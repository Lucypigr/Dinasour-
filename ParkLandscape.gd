extends Node3D
## Seeded exterior scenery. No collision/selectable objects or economy effects.
const TREES=["tree_default","tree_default_dark","tree_oak","tree_oak_dark","tree_oak_fall","tree_detailed","tree_detailed_dark","tree_pineDefaultA","tree_pineDefaultB","tree_pineTallA","tree_pineTallB","tree_pineTallC","tree_pineRoundA","tree_pineRoundB","tree_tall","tree_thin"]
const UNDER=["plant_bush","plant_bushDetailed","plant_bushLarge","plant_bushSmall","plant_flatShort","plant_flatTall","grass_leafs","grass_leafsLarge","flower_yellowA","flower_purpleA","flower_redB","rock_largeA","rock_largeB","rock_smallA","rock_smallC","rock_tallB","log","mushroom_tanGroup","stone_smallFlatA"]
var park:Node
var rng:=RandomNumberGenerator.new()
var groups:Dictionary={}
var instances:Dictionary={}
var entry_root:Node3D
var sign_font:FontFile
var asset_count:=0
var tree_count:=0
var mesh_triangles:=0

func _init(p:Node):
	park=p

func _ready():
	name="ExteriorWorld"
	rng.seed=46017
	sign_font=FontFile.new()
	sign_font.data=Marshalls.base64_to_raw(preload("res://ParkFont.gd").DATA).decompress(preload("res://ParkFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	var extra:=FontFile.new()
	extra.data=Marshalls.base64_to_raw(preload("res://ParkExtraFont.gd").DATA).decompress(preload("res://ParkExtraFont.gd").SIZE,FileAccess.COMPRESSION_DEFLATE)
	sign_font.fallbacks=[extra]
	# Leave a clear aisle to fixed staff/research buildings in old protected woodland.
	for i in 34:
		var p:=Vector3(rng.randf_range(-9.5,9.5),0,rng.randf_range(-15,-6.9))
		place(TREES[i%TREES.size()],p,rng.randf_range(2.4,4.6))
	for i in 32:
		place(UNDER[i%UNDER.size()],Vector3(rng.randf_range(-10,10),0,rng.randf_range(-15,-6.0)),rng.randf_range(.35,.9))
	# True exterior forest beyond all four grid edges. Irregular clusters, not rows.
	for i in 310:
		var side:=i%4
		var along:=rng.randf_range(-78,78)
		var across:=rng.randf_range(57,81)
		var p:=Vector3(across if side==0 else -across if side==1 else along,0,along if side<2 else across if side==2 else -across)
		if p.x<0 and absf(p.z-4.2)<9:continue
		if p.x<0 and p.z>13 and p.z<25 and p.x>-74:continue
		var size:=rng.randf_range(3.5,8.5)
		place(TREES[i%TREES.size()],p,size)
		tree_count+=1
	for i in 260:
		var side:=i%4
		var along:=rng.randf_range(-78,78)
		var across:=rng.randf_range(54.5,77)
		var p:=Vector3(across if side==0 else -across if side==1 else along,0,along if side<2 else across if side==2 else -across)
		if p.x<0 and absf(p.z-4.2)<9:continue
		if p.x<0 and p.z>13 and p.z<25 and p.x>-74:continue
		place(UNDER[i%UNDER.size()],p,rng.randf_range(.40,2.0))
	# Organic distant hill silhouettes, outside selectable grid.
	for i in 20:
		var angle:=i*TAU/20+rng.randf_range(-.12,.12)
		var p:=Vector3(cos(angle)*92,-2,sin(angle)*92)
		var dims:=Vector3(rng.randf_range(18,29),rng.randf_range(7,16),rng.randf_range(17,29))
		if p.x<0 and absf(p.z)<18:continue
		var hill:MeshInstance3D=park.shape(self,p,dims,["6d865d","81956b","95a37c"][i%3],true)
		hill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Exterior stream and bridge; entirely non-interactive.
	for i in 13:
		var x:=54.5+sin(i*.50)*1.5
		var z:=-38.0+i*3.8
		park.shape(self,Vector3(x,.015,z),Vector3(2.9,.05,4.3),"578d91",true)
		place("stone_smallFlatA",Vector3(x+1.6,0,z),.9)
	place("bridge_wood",Vector3(54.8,.01,-15),4.4)
	for i in 27:
		park.shape(self,Vector3(55.7+sin(i*.3)*1.1,.017,-49+i*3.9),Vector3(1.2,.035,4.1),"b4a98b")
	flush()
	rebuild_entry()

func place(key:String,p:Vector3,extent:float):
	if not groups.has(key):
		var scene:=load("res://art/world/%s.glb"%key) as PackedScene
		if scene==null:return
		var source:=scene.instantiate() as Node3D
		add_child(source)
		var entries:Array=[]
		var bounds:=AABB()
		var first:=true
		for n:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			var t:=global_transform.affine_inverse()*n.global_transform
			var a: AABB=t*n.get_aabb()
			bounds=a if first else bounds.merge(a)
			first=false
			var group:=MultiMeshInstance3D.new()
			var multi:=MultiMesh.new()
			multi.transform_format=MultiMesh.TRANSFORM_3D
			multi.mesh=n.mesh
			harmonize(multi.mesh,key)
			group.multimesh=multi
			group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in UNDER else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			add_child(group)
			entries.append({"group":group,"transform":t,"list":[]})
		source.free()
		if first:return
		groups[key]={"entries":entries,"bounds":bounds}
	var data:Dictionary=groups[key]
	var b:AABB=data.bounds
	var size:=maxf(b.size.x,maxf(b.size.y,b.size.z))
	var k:=extent/maxf(size,.01)
	var center:=Vector3(b.get_center().x,b.position.y,b.get_center().z)
	var base:=Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*k),p)
	base.origin-=base.basis*center
	for row in data.entries:row.list.append(base*row.transform)
	asset_count+=1

func harmonize(mesh:Mesh,key:String):
	# Imported glTF factors are linear; replace their pastel palette with authored sRGB colors.
	for i in mesh.get_surface_count():
		var mat:=mesh.surface_get_material(i) as StandardMaterial3D
		if mat==null:continue
		var k:=mat.resource_name.to_lower()
		if "leaf" in k or "grass" in k:
			var color:="557c43"
			if "dark" in k or "pine" in key:color="3b6848"
			if "fall" in key:color="a88042"
			if "light" in k:color="769653"
			mat.albedo_color=Color(color)
		elif "wood" in k or "bark" in k:mat.albedo_color=Color("826247" if "dark" not in k else "68513b")
		elif "rock" in k or "stone" in k or ("dirt" in k and "rock" in key):mat.albedo_color=Color("8a8d7d")
		mat.metallic=0.0
		mat.roughness=.94

func flush():
	mesh_triangles=0
	for row in groups.values():
		for entry in row.entries:
			var m:MultiMesh=entry.group.multimesh
			m.instance_count=entry.list.size()
			for i in entry.list.size():m.set_instance_transform(i,entry.list[i])
			for i in m.mesh.get_surface_count():
				var arrays:Array=m.mesh.surface_get_arrays(i)
				var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
				var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				mesh_triangles+=(indices.size() if not indices.is_empty() else vertices.size())/3*m.instance_count

func rebuild_entry():
	if is_instance_valid(entry_root):entry_root.free()
	entry_root=Node3D.new()
	entry_root.name="EntranceArchitecture"
	add_child(entry_root)
	var p:Vector3=park.construction.cell_world(park.entrance.start)
	# Gate is on exterior side of boundary cell, so all visitors cross the gate at entry.
	if park.entrance.start==park.entrance.EDGE:
		p.x=-52.0
		for x in range(-76,-51,4):
			box(Vector3(x,.02,p.z),Vector3(4,.07,6),"777e78")
			box(Vector3(x,.064,p.z),Vector3(1.4,.025,.1),"e6d9b2")
			for z in [-3.1,3.1]:
				box(Vector3(x,.04,p.z+z),Vector3(4,.16,.32),"bdb29d")
		box(Vector3(-62,.045,p.z+6.7),Vector3(15,.12,6),"bcb7a6")
		box(Vector3(-62,.04,p.z-6.7),Vector3(15,.12,5),"c5bba7")
		for i in 6:
			var x:=-69.0+i*2.65
			box(Vector3(x,.10,p.z+6.7),Vector3(.06,.025,5.5),"f7ecd2")
			if i%2==0:car(Vector3(x+1.15,0,p.z+6.8),["a46e58","70969a","e0bc78"][int(i/2)])
		for i in range(-26,26):
			var x:=i*2.0+1.0
			box(Vector3(x,.48,-51.0),Vector3(2,.96,.24),"9b9a83")
			box(Vector3(x,.48,53.2),Vector3(2,.96,.24),"9b9a83")
			var z:=i*2.0+2.2
			box(Vector3(52,.48,z),Vector3(.24,.96,2),"9b9a83")
			if absf(z-p.z)>3.1:box(Vector3(-52,.48,z),Vector3(.24,.96,2),"9b9a83")
		# Arrange the ticket kiosks and garden on the exterior, never on player land.
		for z in [-4.1,4.1]:
			var n:=Node3D.new()
			entry_root.add_child(n)
			n.position=p+Vector3(-3,0,z)
			n.rotation.y=-PI/2
			preload("res://ParkArchitecture.gd").draw(park,n,"ticket",Vector3.ZERO,Vector3(2.6,1,2.3),0.0,sign_font)
			box(p+Vector3(-1.6,.13,z),Vector3(1.65,.26,1.4),"b0a28c")
			for i in 3:box(p+Vector3(-1.6,.38,z+(i-1)*.35),Vector3(.65,.55,.48),"769459",true)
		for z in [-6.3,6.3]:
			box(p+Vector3(-7.4,1.6,z),Vector3(.12,3.2,.12),"564b37")
			box(p+Vector3(-7.4,2.75,z+.65),Vector3(.08,1.05,1.3),"d6af60")
		# Exterior information board and planted waiting garden, outside the build grid.
		box(p+Vector3(-8,.85,-5.2),Vector3(.15,1.7,.23),"72543c")
		box(p+Vector3(-8,1.65,-5.2),Vector3(.22,1.1,2.25),"365747")
		label(p+Vector3(-8.13,1.89,-5.2),"園區導覽",-PI/2,.012)
		label(p+Vector3(-8.13,1.46,-5.2),"入口  •  ZOO",-PI/2,.009)
		for i in 4:
			var x:=-68.0+i*2.0
			box(Vector3(x,.22,p.z-7.5),Vector3(1.7,.44,1.65),"82745a")
			for j in 3:
				box(Vector3(x+(j-1)*.38,.64,p.z-7.5),Vector3(.58,.50,.75),["63844a","869e55","a8a05d"][j],true)
				box(Vector3(x+(j-1)*.38,.9,p.z-7.5),Vector3(.17,.17,.17),["d9a55e","e9dbaa","b77964"][j],true)
	# Stone base, exposed timbers, pitched roof and readable sign.
	var width:=6.5 if park.entrance.start==park.entrance.EDGE else 2.2
	var h:=3.8 if width>3 else 2.6
	for z in [-width*.5,width*.5]:
		box(p+Vector3(0,.56,z),Vector3(.98,1.12,.85),"a39a83")
		box(p+Vector3(0,h*.5,z),Vector3(.56,h,.56),"715139")
		box(p+Vector3(0,h-.16,z),Vector3(.86,.36,.85),"d0b890")
		for yy in [.28,.75]:box(p+Vector3(-.49,yy,z),Vector3(.025,.045,.8),"776e5e")
		box(p+Vector3(-.38,h*.66,z),Vector3(.24,.35,.22),"e6be72")
	box(p+Vector3(0,h,0),Vector3(.85,.42,width+1.0),"63462f")
	box(p+Vector3(0,h+.48,0),Vector3(.76,.71,width*.82),"294b3d")
	for side in [-1.0,1.0]:
		var roof:=box(p+Vector3(side*.53,h+.88,0),Vector3(1.23,.22,width+1.6),"486347")
		roof.rotation.z=-side*.34
	box(p+Vector3(0,h+1.08,0),Vector3(.32,.19,width+1.75),"c4a778")
	for side in [-1.0,1.0]:
		box(p+Vector3(side*1.12,h-.10,0),Vector3(.16,.85,width*.78),"294b3d")
		box(p+Vector3(side*1.21,h-.48,0),Vector3(.06,.055,width*.78),"c4a778")
		label(p+Vector3(side*1.23,h-.04,0),"池畔手記",side*PI/2,.021 if width>3 else .009)
	for z in [-width*.5+0.8,width*.5-0.8]:
		box(p+Vector3(-.48,h+.5,z),Vector3(.13,.36,.36),"d5bb79",true)
	batch_entry()

func label(p:Vector3,caption:String,yaw:float,px:float):
	var n:=Label3D.new()
	n.font=sign_font
	n.text=caption
	n.font_size=48
	n.pixel_size=px
	n.outline_size=5
	n.modulate=Color("f8e7bd")
	n.position=p
	n.rotation.y=yaw
	entry_root.add_child(n)

func box(p:Vector3,s:Vector3,c:String,round_shape:=false)->MeshInstance3D:
	return park.shape(entry_root,p,s,c,round_shape)

func car(p:Vector3,c:String):
	box(p+Vector3(0,.4,0),Vector3(1.65,.58,2.9),c)
	box(p+Vector3(0,.85,-.25),Vector3(1.4,.52,1.38),"405c61")
	for x in [-.76,.76]:
		for z in [-.86,.86]:box(p+Vector3(x,.24,z),Vector3(.38,.49,.49),"343a38",true)

func batch_entry():
	var sets:Dictionary={}
	for n:MeshInstance3D in entry_root.find_children("*","MeshInstance3D",true,false):
		var key:="%s:%s"%[n.mesh.get_instance_id(),n.material_override.get_instance_id()]
		if not sets.has(key):sets[key]={"mesh":n.mesh,"mat":n.material_override,"transforms":[]}
		sets[key].transforms.append(entry_root.global_transform.affine_inverse()*n.global_transform)
		n.free()
	for set in sets.values():
		var batch:=MultiMeshInstance3D.new()
		var multi:=MultiMesh.new()
		multi.transform_format=MultiMesh.TRANSFORM_3D
		multi.mesh=set.mesh
		multi.instance_count=set.transforms.size()
		for i in set.transforms.size():multi.set_instance_transform(i,set.transforms[i])
		batch.multimesh=multi
		batch.material_override=set.mat
		entry_root.add_child(batch)
