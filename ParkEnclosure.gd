extends RefCounted
## Original modules in metres, X spans the edge. One opaque surface per style.
const C=preload("res://ParkBuildCatalog.gd")
const SOURCES={"legacy":"platformer/fence-low-straight","wood":"nature/fence_simpleHigh","mesh":"roads/construction-fence","steel":"survival/fence-fortified","wall":"survival/structure-metal-wall","glass":"enclosure/glass","post":"enclosure/post","jamb":"enclosure/jamb","gate":"nature/fence_gate"}
const DARK="334440"
const SILVER="8d9990"
const BRASS="d3a361"
const ASH="ac794f"
const TEAK="825632"
static var cache:Dictionary={}
static var finish:ShaderMaterial
var st:SurfaceTool
var offset:=0.
var dye:Color
var channel:Vector2

static func mesh(key:String)->ArrayMesh:
	if not cache.has(key):
		var maker:=new()
		cache[key]=maker.make(key)
	return cache[key]

static func place(p:Vector3,yaw:=0.,size:=Vector3.ONE)->Transform3D:
	return Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),p)

static func theme_code(theme:String)->Color:
	return Color(1. if theme=="prehistoric" else .5 if theme=="modern" else 0.,0,0,1)

func begin(mat:Material):
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(mat)

func point(p:Vector3,n:Vector3,u:float,v:float):
	st.set_normal(n)
	st.set_uv(Vector2(u,v))
	st.set_uv2(channel)
	st.set_color(dye)
	st.add_vertex(p)

func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,u:float,v:float):
	point(a,n,0,offset)
	point(b,n,u,offset)
	point(c,n,u,offset+v)
	point(a,n,0,offset)
	point(c,n,u,offset+v)
	point(d,n,0,offset+v)

# Extrude a chamfered profile between two bearings. UV follows the grain
# even on diagonals and uprights. Caps are separate from the side normals.
func beam(a:Vector3,b:Vector3,width:float,depth:float,paint:String,kind:=2,accent:=false,bevel:=.14):
	var axis:=(b-a).normalized()
	var side:=Vector3.BACK if absf(axis.z)<.9 else Vector3.UP
	var up:=side.cross(axis).normalized()
	side=axis.cross(up)
	dye=Color(paint).srgb_to_linear()
	channel=Vector2(kind,1 if accent else 0)
	offset=fposmod(offset+.173,1.)
	var h:=width*.5
	var w:=depth*.5
	var r:=minf(h,w)*bevel
	var profile:PackedVector2Array
	if r>0:
		profile=PackedVector2Array([Vector2(h-r,w),Vector2(-h+r,w),Vector2(-h,w-r),Vector2(-h,-w+r),Vector2(-h+r,-w),Vector2(h-r,-w),Vector2(h,-w+r),Vector2(h,w-r)])
	else:
		profile=PackedVector2Array([Vector2(h,w),Vector2(-h,w),Vector2(-h,-w),Vector2(h,-w)])
	var ring:=PackedVector3Array()
	for v in profile:ring.append(up*v.x+side*v.y)
	for j in ring.size():
		var s:=ring[j]
		var t:=ring[(j+1)%ring.size()]
		var normal:Vector3=(t-s).cross(axis).normalized()
		quad(a+s,b+s,b+t,a+t,normal,a.distance_to(b)*.58,s.distance_to(t)*.8)
	for k in range(1,ring.size()-1):
		for j in [0,k,k+1]:point(a+ring[j],-axis,profile[j].x,profile[j].y)
		for j in [0,k+1,k]:point(b+ring[j],axis,profile[j].x,profile[j].y)

func bar(y:float,h:float,d:float,color:String,kind:=2,accent:=false,half:=.96,z:=0.):
	beam(Vector3(-half,y,z),Vector3(half,y,z),h,d,color,kind,accent,.22 if h>.045 else 0.)

func upright(x:float,bottom:float,top:float,w:float,d:float,color:String,kind:=2,accent:=false,bevel:=.18):
	beam(Vector3(x,bottom,0),Vector3(x,top,0),w,d,color,kind,accent,bevel)

func make(key:String)->ArrayMesh:
	if not finish:
		finish=ShaderMaterial.new()
		finish.shader=preload("res://art/enclosure.gdshader")
		finish.set_shader_parameter("timber",preload("res://art/formal/terrain/boardwalk.jpg"))
		finish.set_shader_parameter("cement",preload("res://art/formal/terrain/concrete.jpg"))
	begin(finish)
	match key:
		"post","jamb":
			var w:=.16 if key=="jamb" else .105
			upright(0,0,.145,w+.045,w+.045,"8d8e7a",1)
			upright(0,.145,.95,w,w,DARK,2,true)
			upright(0,.911,.94,w+.008,w+.008,BRASS,2,false,0)
			upright(0,.95,1.,w+.022,w+.022,DARK)
		"legacy":
			bar(.14,.145,.085,TEAK,0)
			for y in [.37,.56,.75]:bar(y,.018,.018,SILVER)
			bar(.909,.116,.126,ASH,0,true)
		"wood":
			for y in [.158,.48,.80]:bar(y,.164,.082,ASH if y!=.48 else "a17047",0)
			bar(1.045,.13,.13,TEAK,0,true)
			for x in [-.87,.87]:
				for y in [.158,.48,.8]:
					beam(Vector3(x,y,-.049),Vector3(x,y,.049),.034,.034,DARK,2,false,0)
		"mesh","glass":
			var h:float=C.FENCES[key][2]
			bar(.08,.14,.095,DARK,2,true)
			bar(h-.068,.08,.102,ASH if key=="glass" else DARK,0 if key=="glass" else 2,true)
			for x in [-.91,.91]:
				upright(x,.14,h-.105,.036,.052,SILVER,2,false,0)
		"steel":
			bar(.12,.22,.14,"79796c",1)
			for y in [.36,1.32,1.967]:bar(y,.095,.108,DARK,2,true)
			for i in range(-6,7):
				upright(i*.142,.39,1.925,.034,.048,"495650",2,false,0)
			bar(2.036,.053,.119,SILVER)
		"wall":
			for i in 4:
				bar(.26+i*.512,.51,.212,"afa894" if i%2==0 else "aaa894",1)
			bar(1.02,2.04,.132,DARK,2,false,.94)
			bar(2.10,.091,.225,DARK,2,true)
			bar(2.166,.053,.242,"c2bca6",1)
		"bridge":
			# One span of stainless guard cables under a rounded hardwood cap.
			for y in [.27,.45,.63,.81]:bar(y,.018,.018,SILVER,2,false,1.)
			bar(.08,.12,.08,DARK,2,false,1.)
			bar(.932,.076,.078,DARK,2,false,1.)
			bar(.998,.071,.114,ASH,0,false,1.)
		"stanchion":
			upright(0,-.146,.94,.067,.077,DARK)
			upright(0,-.13,.17,.095,.096,"56655e")
			upright(0,.849,.888,.079,.09,BRASS)
		"pier":
			# Unit height. Twin leaning supports spread the load across a shoe.
			upright(0,0,.105,.58,.43,"888370",1)
			upright(0,.105,.15,.51,.37,DARK)
			for signum in [-1.,1.]:
				beam(Vector3(.109*signum,.147,0),Vector3(.405*signum,.926,0),.136,.19,"44564f",2,false,.25)
				beam(Vector3(.178*signum,.168,.099),Vector3(.454*signum,.913,.099),.039,.019,TEAK,0)
			bar(.933,.078,.343,"374841",2,false,.64)
			bar(.979,.042,.27,"807c6a",1,false,.59)
		"gate":
			for x in [-.84,.84]:upright(x,0,1.,.07,.098,DARK)
			for y in [.058,.94]:bar(y,.094,.096,DARK,2,true,.81)
			for y in [.235,.495,.755]:bar(y,.178,.056,ASH,0,false,.807)
			for z in [-.04,.04]:
				beam(Vector3(-.80,.11,z),Vector3(.80,.89,z),.06,.019,"52645c")
			for y in [.16,.84]:
				beam(Vector3(-.91,y,0),Vector3(-.66,y,0),.067,.121,SILVER)
			beam(Vector3(.66,.53,0),Vector3(.91,.53,0),.125,.119,BRASS)
			upright(.7,.41,.67,.038,.151,DARK)
		_:
			push_error("Unknown enclosure component "+key)
			return null
	st.index()
	var result:=st.commit()
	if key=="mesh" or key=="glass":
		var pane:=ShaderMaterial.new()
		pane.shader=preload("res://art/enclosure_wire.gdshader") if key=="mesh" else preload("res://art/enclosure_pane.gdshader")
		begin(pane)
		offset=0.
		var top:float=C.FENCES[key][2]-.10
		quad(Vector3(-.91,.139,0),Vector3(.91,.139,0),Vector3(.91,top,0),Vector3(-.91,top,0),Vector3.BACK,1.,1.)
		st.index()
		st.commit(result)
	return result

static func mount(parent:Node3D,key:String,items:Array)->MultiMeshInstance3D:
	var node:=MultiMeshInstance3D.new()
	node.name="Enclosure_"+key
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.use_custom_data=true
	multi.use_colors=true
	multi.mesh=mesh(key)
	multi.instance_count=items.size()
	for i in items.size():
		multi.set_instance_transform(i,items[i])
		multi.set_instance_color(i,Color.WHITE)
		multi.set_instance_custom_data(i,theme_code("forest"))
	node.multimesh=multi
	node.set_meta("formal_source","res://ParkEnclosure.gd")
	parent.add_child(node)
	return node

static func sample(parent:Node3D,style:String):
	var h:float=C.FENCES[style][2]
	mount(parent,style,[Transform3D.IDENTITY])
	mount(parent,"post",[place(Vector3.LEFT,0,Vector3(1,h,1)),place(Vector3.RIGHT,0,Vector3(1,h,1))])

static func starter(parent:Node3D,gate:Node3D):
	var spans:=[]
	var posts:=[]
	for z in [-3.3,3.3]:
		for x in range(-5,6,2):
			if z<0 or x!=-5:spans.append(place(Vector3(x,0,z)))
		for x in range(-6,7,2):
			if z<0 or x>-4:posts.append(place(Vector3(x,0,z)))
	for x in [-6,6]:
		for z in [-2.2,0.,2.2]:
			spans.append(place(Vector3(x,0,z),PI/2,Vector3(1.1,1,1)))
		for z in [-1.1,1.1]:posts.append(place(Vector3(x,0,z)))
	mount(parent,"legacy",spans)
	mount(parent,"post",posts)
	mount(parent,"jamb",[place(Vector3(-6,0,3.3)),place(Vector3(-4,0,3.3))])
	parent.add_child(gate)
	gate.position=Vector3(-6,0,3.3)
	mount(gate,"gate",[place(Vector3(1,.055,0),0,Vector3(1,.91,1))])
