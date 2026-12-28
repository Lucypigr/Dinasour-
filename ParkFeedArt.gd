extends RefCounted
## Shared, single-surface meshes. The trough's origin is its ground contact.
static var cache:Dictionary={}
var st:=SurfaceTool.new()

static func mesh(kind:String)->ArrayMesh:
	if not cache.has(kind):
		var maker=load("res://ParkFeedArt.gd").new()
		cache[kind]=maker.build(kind)
	return cache[kind]

func part(pos:Vector3,size:Vector3,tint:String,tilt:=Vector3.ZERO,round_shape:=false):
	var primitive:PrimitiveMesh
	if round_shape:
		var sphere:=SphereMesh.new()
		sphere.radial_segments=8
		sphere.rings=4
		primitive=sphere
	else:primitive=BoxMesh.new()
	var a:=primitive.get_mesh_arrays()
	var b:=Basis.from_euler(tilt)
	for idx in a[Mesh.ARRAY_INDEX]:
		st.set_color(Color(tint))
		st.set_normal((b*(a[Mesh.ARRAY_NORMAL][idx]/size)).normalized())
		st.add_vertex(pos+b*(a[Mesh.ARRAY_VERTEX][idx]*size))

func build(kind:String)->ArrayMesh:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	match kind:
		"trough":
			part(Vector3(0,.106,0),Vector3(.96,.08,.89),"543b2d")
			for side in [-1.,1.]:
				part(Vector3(side*.34,.045,0),Vector3(.14,.09,.96),"5d4736")
				for j in 3:
					part(Vector3(0,.148+j*.092,side*(.394+j*.019)),Vector3(.92,.089,.08),["925937","b16e42","ca8950"][j],Vector3(.18*side,0,0))
				part(Vector3(side*.46,.23,0),Vector3(.08,.32,.96),"a66739")
				part(Vector3(0,.385,side*.45),Vector3(1.03,.04,.097),"edba79")
				for x in [-.36,.36]:
					part(Vector3(x,.235,side*.463),Vector3(.085,.32,.032),"47605d",Vector3(.18*side,0,0))
					for y in [.16,.33]:
						part(Vector3(x,y,side*(.48+(y-.23)*.18)),Vector3(.032,.032,.032),"d5bb86",Vector3.ZERO,true)
		"water":
			part(Vector3.ZERO,Vector3(.825,.018,.726),"43aeb9")
			for j in 5:
				part(Vector3(.22*cos(j*4.),.01,j*.118-.23),Vector3(.17+.07*cos(j),.005,.02),"b5efdf",Vector3(0,.15,0))
		"grass":
			part(Vector3.ZERO,Vector3(.78,.18,.67),"6a892d",Vector3.ZERO,true)
			for j in 29:
				var angle:=j*2.4
				var r:=sqrt(j/29.)
				var p:=Vector3(.32*r*sin(angle),.08-.08*r,.26*r*cos(angle))
				part(p,Vector3(.103,.28,.055),["81b63c","57832f","aec640","417839"][j%4],Vector3(.6+r*.45,angle,0),true)
				if j%6==2:part(p+Vector3.UP*.071,Vector3(.13,.125,.14),"e6772c",Vector3.ZERO,true)
		"meat":
			for j in 9:
				var p:=Vector3(.24*cos(j*2.4),.07 if j%3==0 else 0.,.21*sin(j*2.4))
				part(p,Vector3(.23,.14,.18),"ae4434" if j%2 else "ce6154",Vector3(.3,j,.2),true)
				part(p+Vector3.UP*.06,Vector3(.16,.017,.046),"edb996",Vector3(0,j,.2),true)
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.roughness=.27 if kind=="water" else .86
	st.set_material(mat)
	st.index()
	return st.commit()
