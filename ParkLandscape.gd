extends Node3D
## Seeded exterior scenery. No collision/selectable objects or economy effects.
const ART=preload("res://ParkFormalArt.gd")
const TREES=["tree_default","tree_default_dark","tree_oak","tree_oak_dark","tree_oak_fall","tree_detailed","tree_detailed_dark","tree_pineDefaultA","tree_pineDefaultB","tree_pineTallA","tree_pineTallB","tree_pineTallC","tree_pineRoundA","tree_pineRoundB","tree_tall","tree_thin"]
const UNDER=["plant_bush","plant_bushDetailed","plant_bushLarge","plant_bushSmall","plant_flatShort","plant_flatTall","grass_leafs","grass_leafsLarge","flower_yellowA","flower_purpleA","flower_redB","rock_largeA","rock_largeB","rock_smallA","rock_smallC","rock_tallB","log","mushroom_tanGroup","stone_smallFlatA"]
var park:Node
var rng:=RandomNumberGenerator.new()
var groups:Dictionary={}
var sector_groups:Dictionary={}
var instances:Dictionary={}
var entry_root:Node3D
var sign_font:FontFile
var asset_count:=0
var tree_count:=0
var mesh_triangles:=0
var extension:=0.0

func _init(p:Node):
	park=p

func _ready():
	name="ExteriorWorld"
	rng.seed=46017
	extension=float(park.construction.upper()-park.construction.MAX)*park.construction.CELL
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
		var along:=rng.randf_range(-78,78+extension)
		var across:=rng.randf_range(57,81)
		var p:=Vector3(across if side==0 else -across if side==1 else along,0,along if side<2 else across if side==2 else -across)
		if side==0:p.x+=extension
		if side==2:p.z+=extension
		if p.x<0 and absf(p.z-4.2)<9:continue
		if p.x<0 and p.z>13 and p.z<25 and p.x>-74:continue
		var size:=rng.randf_range(3.5,8.5)
		place(TREES[i%TREES.size()],p,size)
		tree_count+=1
	for i in 260:
		var side:=i%4
		var along:=rng.randf_range(-78,78+extension)
		var across:=rng.randf_range(54.5,77)
		var p:=Vector3(across if side==0 else -across if side==1 else along,0,along if side<2 else across if side==2 else -across)
		if side==0:p.x+=extension
		if side==2:p.z+=extension
		if p.x<0 and absf(p.z-4.2)<9:continue
		if p.x<0 and p.z>13 and p.z<25 and p.x>-74:continue
		place(UNDER[i%UNDER.size()],p,rng.randf_range(.40,2.0))
	# Organic distant hill silhouettes, outside selectable grid.
	for i in 20:
		var angle:=i*TAU/20+rng.randf_range(-.12,.12)
		var p:=Vector3(cos(angle)*(92+extension*.5)+extension*.5,-2,sin(angle)*(92+extension*.5)+extension*.5)
		var dims:=Vector3(rng.randf_range(18,29),rng.randf_range(7,16),rng.randf_range(17,29))
		if p.x<0 and absf(p.z)<18:continue
		var hill:MeshInstance3D=park.shape(self,p,dims,["6d865d","81956b","95a37c"][i%3],true)
		hill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Exterior stream and bridge; entirely non-interactive.
	for i in 13:
		var x:=54.5+extension+sin(i*.50)*1.5
		var z:=-38.0+i*3.8
		park.shape(self,Vector3(x,.015,z),Vector3(2.9,.05,4.3),"578d91",true)
		place("stone_smallFlatA",Vector3(x+1.6,0,z),.9)
	place("bridge_wood",Vector3(54.8+extension,.01,-15),4.4)
	for i in 27:
		park.shape(self,Vector3(55.7+extension+sin(i*.3)*1.1,.017,-49+i*3.9),Vector3(1.2,.035,4.1),"b4a98b")
	flush()
	rebuild_entry()

func batch(key:String,mesh:Mesh,t:Transform3D)->Dictionary:
	var group:=MultiMeshInstance3D.new()
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=mesh
	group.multimesh=multi
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if key in UNDER else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(group)
	return {"group":group,"transform":t,"list":[]}

func place(key:String,p:Vector3,extent:float):
	if not groups.has(key):
		if ART.Canopy.supports(key):
			var m:Mesh=ART.Canopy.mesh(key)
			groups[key]={"entries":[batch(key,m,Transform3D.IDENTITY)],"bounds":m.get_aabb()}
		else:
			var scene:=load("res://art/world/%s.glb"%key) as PackedScene
			if scene==null:return
			var source:=scene.instantiate() as Node3D
			add_child(source)
			var entries:Array=[]
			var bounds:=AABB()
			for n:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
				var t:=global_transform.affine_inverse()*n.global_transform
				var a:AABB=t*n.get_aabb()
				bounds=a if entries.is_empty() else bounds.merge(a)
				harmonize(n.mesh,key)
				entries.append(batch(key,n.mesh,t))
			source.free()
			if entries.is_empty():return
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
	# Every area retains the same meshes and transforms. MultiMesh visibility is
	# evaluated per sector rather than forcing the entire exterior forest to draw.
	for key in groups:
		var row:Dictionary=groups[key]
		var partitioned:Array=[]
		for entry in row.entries:
			var source:MultiMeshInstance3D=entry.group
			var bins:Dictionary={}
			for t:Transform3D in entry.list:
				var sector:=Vector2i.ZERO
				# Isolate four exterior strips from the playable interior.
				# Long edges of enlarged maps additionally split into 64m segments.
				if t.origin.x<-52.0:sector=Vector2i(1,floori(t.origin.z/64.0) if extension>0 else 0)
				elif t.origin.x>52.0+extension:sector=Vector2i(2,floori(t.origin.z/64.0) if extension>0 else 0)
				elif t.origin.z<-50.8:sector=Vector2i(3,floori(t.origin.x/64.0) if extension>0 else 0)
				elif t.origin.z>53.2+extension:sector=Vector2i(4,floori(t.origin.x/64.0) if extension>0 else 0)
				if not bins.has(sector):bins[sector]=[]
				bins[sector].append(t)
			for sector in bins:
				var group:=MultiMeshInstance3D.new()
				var multi:=MultiMesh.new()
				multi.transform_format=MultiMesh.TRANSFORM_3D
				multi.mesh=source.multimesh.mesh
				multi.instance_count=bins[sector].size()
				for i in multi.instance_count:multi.set_instance_transform(i,bins[sector][i])
				group.multimesh=multi
				group.cast_shadow=source.cast_shadow
				add_child(group)
				sector_groups[group]=sector
				partitioned.append({"group":group,"list":bins[sector],"transform":entry.transform})
				for i in multi.mesh.get_surface_count():
					var arrays:Array=multi.mesh.surface_get_arrays(i)
					var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
					var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
					mesh_triangles+=(indices.size() if not indices.is_empty() else vertices.size())/3*multi.instance_count
			source.free()
		row.entries=partitioned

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
			ART.add(entry_root,"roads/road-straight",Vector3(x,.005,p.z),Vector3(4,.075,6),0.0)
			
			for z in [-3.1,3.1]:
				ART.add(entry_root,"roads/road-side",Vector3(x,0,p.z+z),Vector3(4,.14,.35))
		for x in [-67,-62,-57]:
			for z in [-6.7,6.7]:ART.add(entry_root,"roads/tile-low",Vector3(x,.01,p.z+z),Vector3(5,.10,5.8))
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
			ART.add(entry_root,"suburban/planter",p+Vector3(-1.6,0,z),Vector3(1.65,.55,1.4))
		for z in [-6.3,6.3]:
			ART.add(entry_root,"platformer/flag",p+Vector3(-7.4,0,z),Vector3(.75,3.1,1.3),PI/2)
		# Exterior information board and planted waiting garden, outside the build grid.
		ART.add(entry_root,"nature/sign",p+Vector3(-8,0,-5.2),Vector3(2.2,2.2,.30),-PI/2)
		label(p+Vector3(-8.13,1.89,-5.2),"園區導覽",-PI/2,.012)
		label(p+Vector3(-8.13,1.46,-5.2),"入口  •  ZOO",-PI/2,.009)
		for i in 4:
			var x:=-68.0+i*2.0
			ART.add(entry_root,"suburban/planter",Vector3(x,0,p.z-7.5),Vector3(1.7,.55,1.65))
			for j in 3:ART.add(entry_root,"world/flower_yellowA",Vector3(x+(j-1)*.4,.45,p.z-7.5),Vector3(.33,.48,.35))
	# Stone base, exposed timbers, pitched roof and readable sign.
	var width:=6.5 if park.entrance.start==park.entrance.EDGE else 2.2
	var h:=3.8 if width>3 else 2.6
	# The imported open-sided timber structure allows guests to visibly cross.
	# No solid doorway mesh across the road.
	ART.add(entry_root,"survival/structure-roof",p,Vector3(width+1.8,h+.45,2.75),PI/2)
	for z in [-width*.5,width*.5]:
		ART.add(entry_root,"building/column-wide",p+Vector3(0,0,z),Vector3(.72,1.20,.72))
		ART.add(entry_root,"roads/light-curved",p+Vector3(-2,0,z+signf(z)*.6),Vector3(.7,2.6,.7),PI/2)
	# Original park lettering on a timber sign above the clear opening.
	for side in [-1.0,1.0]:
		box(p+Vector3(side*1.42,h-.18,0),Vector3(.16,.76,width*.82),"345444")
		ART.add(entry_root,"building/border",p+Vector3(side*1.52,h-.58,0),Vector3(width*.84,.09,.07),PI/2)
		label(p+Vector3(side*1.53,h-.14,0),"池畔手記",side*PI/2,.021 if width>3 else .009)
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
		var key:="%s:%s"%[n.mesh.get_instance_id(),n.material_override.get_instance_id() if n.material_override!=null else 0]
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

# Use the same park-local seasonal material on both representations.
static var mip_atlas:Texture2D
var coarse:=false
var distant_trees:Dictionary={}
var distance_eye:=Vector3.INF

func _process(_dt:float):
	if not is_instance_valid(park.camera):return
	if park.camera.projection==Camera3D.PROJECTION_ORTHOGONAL:
		set_tree_distance(park.camera.size>(22.0 if coarse else 25.0))
	else:
		update_background(park.camera.global_position)

func update_background(eye:Vector3):
	if distance_eye.is_finite() and distance_eye.distance_squared_to(eye)<1.:return
	distance_eye=eye
	coarse=false
	for key in TREES:
		if not groups.has(key):continue
		for entry in groups[key].entries:
			var multi:MultiMesh=entry.group.multimesh
			# Require every trunk in the batch to be distant. The two thresholds
			# keep a slowly orbiting camera from alternating meshes at the edge.
			var limit:=36. if multi.has_meta("full_tree") else 44.
			var far:=true
			for t:Transform3D in entry.list:
				if t.origin.distance_squared_to(eye)<limit*limit:
					far=false
					break
			tree_mesh(key,multi,far)

func set_tree_distance(far_view:bool):
	if not distance_eye.is_finite() and far_view==coarse:return
	distance_eye=Vector3.INF
	coarse=far_view
	for key in TREES:
		if not groups.has(key):continue
		for entry in groups[key].entries:
			tree_mesh(key,entry.group.multimesh,far_view)

func tree_mesh(key:String,multi:MultiMesh,far_view:bool):
	if multi.has_meta("full_tree")==far_view:return
	if not far_view:
		multi.mesh=multi.get_meta("full_tree")
		multi.remove_meta("full_tree")
		return
	var source:Mesh=multi.mesh
	if not distant_trees.has(key):
		distant_trees[key]=bake_proxy(source,TREES.find(key))
	var proxy:Mesh=distant_trees[key]
	var mat:=source.surface_get_material(0) as ShaderMaterial
	if mip_atlas==null:
		var atlas:=preload("res://art/forest_lod.png").get_image()
		atlas.generate_mipmaps()
		mip_atlas=ImageTexture.create_from_image(atlas)
	mat.set_shader_parameter("skyline",mip_atlas)
	proxy.surface_set_material(0,mat)
	multi.set_meta("full_tree",source)
	multi.mesh=proxy

func bake_proxy(source:Mesh,slot:int)->ArrayMesh:
	var a:=source.get_aabb()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var size:=maxf(a.size.x,a.size.y)*1.16
	var tile:=Vector2(slot%4,slot/4)
	for k in [0,1,2,2,1,3]:
		var uv:=Vector2(k%2,0 if k>=2 else 1)
		var shift:=Vector2(uv.x-.5,.5-uv.y)*size
		st.set_normal(Vector3.UP)
		st.set_uv(Vector2(2,0)+(tile+uv)*.25)
		st.set_uv2(shift)
		st.set_color(Color.WHITE)
		st.add_vertex(a.get_center()+Vector3(shift.x,shift.y,0))
	st.index()
	var proxy:=st.commit()
	proxy.custom_aabb=a.grow(size*.14)
	return proxy
