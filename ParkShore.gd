extends RefCounted
## Artist-defined bank around the starter pool and player-placed ponds.
## Rings are sampled together so soil meets the water without cracks.
var rng:=RandomNumberGenerator.new()
var stream:SurfaceTool
var detail:SurfaceTool
var scale_x:float
var scale_z:float
static var cache:Dictionary={}
static var surfaces:Dictionary={}
static var rainfall:=0.

static func water(key:String)->ShaderMaterial:
	if not surfaces.has(key):
		var surface:=ShaderMaterial.new()
		match key:
			"pond","wallow":
				surface.shader=preload("res://art/pond.gdshader")
				surface.set_shader_parameter("radial",key=="pond")
			"wetland":surface.shader=preload("res://art/wetland_water.gdshader")
			"marine":surface.shader=preload("res://art/marine_surface.gdshader")
		surface.set_shader_parameter("rainfall",rainfall)
		surfaces[key]=surface
	return surfaces[key]

static func weather(amount:float):
	if is_equal_approx(amount,rainfall):return
	rainfall=amount
	for surface in surfaces.values():surface.set_shader_parameter("rainfall",rainfall)


func ring(a:float,r:float,h:float)->Vector3:
	var edge:=1.+.041*sin(3*a+.6)+.046*cos(5*a)+.019*sin(8*a+1.1)
	return Vector3(cos(a)*r*scale_x*edge,h,sin(a)*r*scale_z*edge)

func begin()->SurfaceTool:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func point(st:SurfaceTool,pos:Vector3,normal:Vector3,color:Color):
	st.set_color(color)
	st.set_normal(normal)
	st.set_uv(Vector2(pos.x,pos.z))
	st.add_vertex(pos)

func strip(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,base:Color,tip:Color):
	point(st,a,n,base)
	point(st,b,n,base)
	point(st,c,n,tip)
	point(st,a,n,base)
	point(st,c,n,tip)
	point(st,d,n,tip)

func basin():
	var shore:=[Color("503a23"),Color("6a5936"),Color("917956"),Color("8d7249"),Color("637041")]
	var sections:=[[.971,.018],[1.,.048],[1.045,.058],[1.094,.031],[1.165,-.012]]
	for i in 80:
		var a:=TAU*i/80.
		var b:=TAU*(i+1)/80.
		for j in range(1,sections.size()):
			var inside:Array=sections[j-1]
			var outside:Array=sections[j]
			var from:=ring(a,inside[0],inside[1])
			var to:=ring(b,inside[0],inside[1])
			var end:=ring(b,outside[0],outside[1])
			var start:=ring(a,outside[0],outside[1])
			strip(detail,from,to,end,start,(to-from).cross(start-from).normalized(),shore[j-1],shore[j])
		point(stream,Vector3.UP*.044,Vector3.UP,Color.BLACK)
		point(stream,ring(a,1.006,.044),Vector3.UP,Color.WHITE)
		point(stream,ring(b,1.006,.044),Vector3.UP,Color.WHITE)

func boulder(p:Vector3,sz:Vector3,yaw:float):
	var base:=Color(["817663","827662","555749","696754","726d60"][rng.randi_range(0,4)])
	var vertices:=[PackedVector3Array(),PackedVector3Array(),PackedVector3Array(),PackedVector3Array()]
	var spin:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,rng.randf_range(-.18,.18))
	for i in 8:
		var a:=TAU*i/8.
		for j in 4:
			var r:float=[.81,1.,.77,.28][j]*rng.randf_range(.84,1.11)
			var local:=Vector3(r*cos(a),[-.45,.016,.54,.76][j]+rng.randf_range(-.07,.07),r*sin(a))
			vertices[j].append(p+spin*(local*sz))
	var colors:=[base.darkened(.54),base.darkened(.21),base,base.lightened(.11)]
	for i in 8:
		var k:=(i+1)%8
		for j in 3:
			var a:Vector3=vertices[j][i]
			var b:Vector3=vertices[j][k]
			var c:Vector3=vertices[j+1][k]
			var d:Vector3=vertices[j+1][i]
			var n:Vector3=(d-a).cross(b-a).normalized()
			strip(detail,b,a,d,c,n,colors[j],colors[j+1])
		point(detail,vertices[3][i],Vector3.UP,colors[3])
		point(detail,vertices[3][k],Vector3.UP,colors[3])
		point(detail,p+spin*(Vector3.UP*sz.y*.81),Vector3.UP,colors[3])

func sedge(p:Vector3,h:float):
	for i in 13:
		var a:=2.4*i
		var lean:=Vector3(cos(a),0,sin(a))
		var side:=Vector3(-sin(a),0,cos(a))*h*.028
		var length:=h*rng.randf_range(.56,1.12)
		var root:=p+lean*h*.092
		var blade:=Color(["6f8445","738e48","678042","92a451"][rng.randi_range(0,3)])
		var last:=root
		var edge:=side
		for j in 4:
			var u:=(j+1)*.25
			var next:=root+Vector3.UP*(length*u*(1.-.22*u*u))+lean*(length*u*u*.62)
			var end:=side*(1.-u*u)
			var n:Vector3=(Vector3.UP-lean*.6).normalized()
			strip(detail,last-edge,last+edge,next+end,next-end,n,blade.darkened(.39*(1.-j*.25)),blade.lightened(.17*u))
			last=next
			edge=end

func pad(p:Vector3,r:float):
	var a:=rng.randf_range(0,TAU)
	var leaf:=Color("5b894f").lightened(rng.randf_range(.01,.14))
	for i in 13:
		var begin_angle:=a+i*.448
		var end_angle:=a+(i+1)*.448
		var q:=Vector3(cos(begin_angle),.024*sin(begin_angle*4),sin(begin_angle))
		var to:=Vector3(cos(end_angle),.024*sin(end_angle*4),sin(end_angle))
		point(detail,p,Vector3.UP,leaf.darkened(.25))
		point(detail,p+q*r,Vector3.UP,leaf)
		point(detail,p+to*r,Vector3.UP,leaf.lightened(.06))

func make(small:bool)->Array:
	rng.seed=3835 if small else 718
	scale_x=.69 if small else 2.
	scale_z=.63 if small else 1.05
	stream=begin()
	detail=begin()
	basin()
	for row in [[3.81,5,.15],[4.72,9,.125],[5.79,8,.164],[.35,6,.154],[1.26,4,.102],[2.01,3,.087]]:
		for i in int(row[1]):
			var a:float=row[0]+rng.randf_range(-.31,.31)
			var size:float=row[2]*rng.randf_range(.34,1.6)*(.47 if small else 1.)
			var p:=ring(a,rng.randf_range(.94,1.11),.044)
			boulder(p,Vector3(size*1.46,size*1.23,size),-a+PI/2)
	for a in [3.8,4.16,4.65,4.83,5.5,6.21,.16,.36,1.29]:
		sedge(ring(a,1.047,.047),rng.randf_range(.26,.74)*(.49 if small else 1.))
	for i in 9:
		var pos:=ring(4.95+rng.randf_range(-.22,.41),rng.randf_range(.55,.91),.053+i*.0006)
		pad(pos,rng.randf_range(.06,.15)*(.5 if small else 1.))
	detail.index()
	stream.index()
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://art/bank.gdshader")
	finish.set_shader_parameter("rock",preload("res://art/formal/terrain/alpine.jpg"))
	detail.set_material(finish)
	stream.set_material(water("pond"))
	return [detail.commit(),stream.commit()]

static func install(parent:Node3D,center:Vector3,small:=false):
	if not cache.has(small):cache[small]=new().make(small)
	for mesh in cache[small]:
		var part:=MeshInstance3D.new()
		part.name="PondEdge" if mesh==cache[small][0] else "PondWater"
		part.mesh=mesh
		part.position=center
		parent.add_child(part)

# Low sediment terraces and occasional sedges follow only the perimeter of
# the existing wet cells. The brush, costs, depth and swimming graph stay intact.
static func rim(parent:Node3D,cells:Dictionary,data:RefCounted):
	if cells.is_empty():return
	var transforms:=[[],[],[],[]]
	for c:Vector2i in cells:
		for d in [Vector2i.LEFT,Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN]:
			if cells.has(c+d):continue
			var pos:Vector3=data.cell_world(c)+Vector3(d.x,-.04,d.y)
			var turn:=atan2(float(d.x),float(d.y))
			var shape:=posmod(11*c.x+7*c.y+3*d.x+d.y,3)
			transforms[shape].append(Transform3D(Basis(Vector3.UP,turn),pos))
			# Each exterior corner belongs to a single ordered pair of dry sides.
			var right:=Vector2i(d.y,-d.x)
			if not cells.has(c+right) and not cells.has(c+right+d):
				var corner:=pos+Vector3(right.x,0,right.y)
				transforms[3].append(Transform3D(Basis(Vector3.UP,turn),corner))
	for i in transforms.size():
		if transforms[i].is_empty():continue
		spawn_rim(parent,transforms[i],i)

static func spawn_rim(parent:Node3D,transforms:Array,i:int):
	var key:="rim"+str(i)
	if not cache.has(key):cache[key]=new().headland() if i==3 else new().bank_strip(i)
	var node:=MultiMeshInstance3D.new()
	node.name="MarshCorner" if i==3 else "MarshRim"
	var group:=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.mesh=cache[key]
	group.instance_count=transforms.size()
	for j in transforms.size():group.set_instance_transform(j,transforms[j])
	node.multimesh=group
	parent.add_child(node)

func bank_strip(variant:int)->ArrayMesh:
	detail=begin()
	rng.seed=721+variant*71
	var last:=Vector3(-1,.02,-.11)
	for i in 14:
		var arc:=sin((i+1)*PI/14.)
		var edge:=Vector3(-1+(i+1)/7.,.02+arc*rng.randf_range(.0,.04),-.11+arc*rng.randf_range(-.15,.066)-arc*.064*variant)
		var a:=Vector3(last.x,.01,.16)
		var b:=Vector3(edge.x,.01,.16)
		var skirt_a:=Vector3(a.x,-.94,.84+.116*sin(6.*a.x))
		var skirt_b:=Vector3(b.x,-.94,.84+.116*sin(6.*b.x))
		strip(detail,skirt_a,skirt_b,b,a,Vector3(0,.76,.65),Color("35432b"),Color("516437"))
		if i==0 or i==13:
			var cap:Vector3=a if i==0 else b
			strip(detail,cap+Vector3.DOWN*.94,cap+Vector3(0,-.94,.68),cap,cap+Vector3.FORWARD*.28,Vector3.RIGHT,Color("453b2c"),Color("6b5136"))
		strip(detail,a,b,edge,last,Vector3.UP,Color("53643a"),Color("75633f"))
		strip(detail,last,edge,edge+Vector3.DOWN*.36,last+Vector3.DOWN*.36,Vector3.FORWARD,Color("675635"),Color("3b392a"))
		if rng.randf()<.27 and absf(edge.x)>.4:boulder(edge,Vector3(.14,.111,.12)*rng.randf_range(.48,1.5),rng.randf_range(0,PI))
		if rng.randf()<.22 and absf(edge.x)>.4:sedge(edge,rng.randf_range(.17,.65))
		last=edge
	detail.index()
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://art/bank.gdshader")
	finish.set_shader_parameter("rock",preload("res://art/formal/terrain/alpine.jpg"))
	detail.set_material(finish)
	return detail.commit()

func headland()->ArrayMesh:
	detail=begin()
	rng.seed=75593
	for i in 10:
		var a:=Vector3(cos(i*PI/20.),0,sin(i*PI/20.))
		var b:=Vector3(cos((i+1)*PI/20.),0,sin((i+1)*PI/20.))
		strip(detail,a*.165+Vector3.UP*.015,b*.165+Vector3.UP*.015,b*.92-Vector3.UP*.94,a*.92-Vector3.UP*.94,Vector3.UP,Color("52613c"),Color("384027"))
	boulder(Vector3(-.082,.043,-.097),Vector3(.437,.352,.29),-.44)
	boulder(Vector3(-.294,.058,-.31),Vector3(.213,.168,.202),.2)
	boulder(Vector3(-.13,.031,-.463),Vector3(.15,.135,.164),.18)
	sedge(Vector3(-.398,.038,.036),.55)
	sedge(Vector3(.108,.041,-.247),.42)
	detail.index()
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://art/bank.gdshader")
	finish.set_shader_parameter("rock",preload("res://art/formal/terrain/alpine.jpg"))
	detail.set_material(finish)
	return detail.commit()

# A moulded, buoyant enrichment ring with raised grip bands. Share the mesh
# between cells and keep it off the centre line of swimming animals.
static func enrichment(parent:Node3D,center:Vector3):
	if not cache.has("ring"):cache["ring"]=new().make_ring()
	var part:=MeshInstance3D.new()
	part.name="EnrichmentRing"
	part.mesh=cache["ring"]
	part.position=center+Vector3(.50,.015,-.51)
	parent.add_child(part,true)

func make_ring()->ArrayMesh:
	var st:=begin()
	for j in 64:
		var band:=j%16
		var dye:=Color("efb642") if band<3 else Color("16888b") if band<15 else Color("184e55")
		for k in 12:
			for step:Vector2i in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.ONE,Vector2i.ZERO,Vector2i.ONE,Vector2i.DOWN]:
				var a:float=TAU*(j+step.x)/64.
				var b:float=TAU*(k+step.y)/12.
				var axis:=Vector3(cos(a),0,sin(a))
				var normal:=axis*cos(b)+Vector3.UP*sin(b)
				var thick:=.063+.006*cos(16*a)+.002*cos(3*b)
				point(st,axis*.202+normal*thick,normal,dye)
	st.index()
	var rubber:=StandardMaterial3D.new()
	rubber.vertex_color_use_as_albedo=true
	rubber.vertex_color_is_srgb=true
	rubber.roughness=.38
	st.set_material(rubber)
	return st.commit()

static func reeds(parent:Node3D,center:Vector3,cell:Vector2i):
	if not cache.has("reeds"):cache["reeds"]=new().make_reeds()
	var part:=MeshInstance3D.new()
	part.name="ReedBed"
	part.mesh=cache["reeds"]
	part.rotation.y=posmod(37*cell.x+17*cell.y,13)*TAU/13.
	part.position=center
	parent.add_child(part,true)

func make_reeds()->ArrayMesh:
	rng.seed=3492
	detail=begin()
	for j in 11:
		var a:=j*2.4
		var base:=Vector3(cos(a),0,sin(a))*.15*sqrt(j)
		var height:=rng.randf_range(.62,1.05)
		sedge(base,height)
		if j%2!=0:continue
		var incline:=Vector3(sin(a),0,cos(a))*.13
		var axis:=Vector3.UP*(height+.21)+incline
		var nodes:=[0.,.76,.79,.96,.99,1.04]
		var widths:=[.014,.009,.026,.024,.007,.003]
		for i in 6:
			var n:=Vector3(cos(i*TAU/6),0,sin(i*TAU/6))
			var next:=Vector3(cos((i+1)*TAU/6),0,sin((i+1)*TAU/6))
			for k in range(1,nodes.size()):
				var p:Vector3=base+axis*nodes[k-1]
				var q:Vector3=base+axis*nodes[k]
				var color:=Color("819445") if k==1 else Color("703b24")
				strip(detail,p+n*widths[k-1],p+next*widths[k-1],q+next*widths[k],q+n*widths[k],(n+next).normalized(),color.darkened(.29),color.lightened(.09))
	detail.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.83
	detail.set_material(mat)
	return detail.commit()
