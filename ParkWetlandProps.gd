extends "res://ParkShore.gd"
## Fixed local meshes. Raised parts fit the original two-metre plots.
const KINDS=["filter","fish_feeder","beaver_lodge","croc_bask","turtle_bask","float_log","underwater_rock","penguin_deck","wet_boardwalk","glass_view"]
const STEEL=Color("38595b")
const TRIM=Color("193638")
const CAP=Color("d8cfac")
const BARK=Color("76513b")
const PLANK=Color("ab794a")

static func place(parent:Node3D,kind:String,center:Vector3):
	var key:="marsh/"+kind
	if not cache.has(key):cache[key]=new().build(kind)
	var model:=MeshInstance3D.new()
	model.name=kind
	model.mesh=cache[key]
	model.position=center
	parent.add_child(model,true)

# The bank shader corrects back faces itself. These meshes use StandardMaterial3D,
# which needs clockwise winding to preserve authored normals on the lit side.
func strip(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,base:Color,tip:Color):
	if (b-a).cross(c-a).dot(n)>0:
		super.strip(st,b,a,d,c,n,base,tip)
	else:
		super.strip(st,a,b,c,d,n,base,tip)

func block(center:Vector3,size:Vector3,color:Color):
	for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
		var u:=Vector3(axis.z,axis.x,axis.y)*size*.5
		var v:=Vector3(axis.y,axis.z,axis.x)*size*.5
		for side in [-1,1]:
			var n:Vector3=axis*side
			var p:Vector3=center+n*size*.5
			strip(detail,p-u-v,p-u+v,p+u+v,p+u-v,n,color.darkened(.13),color)

# Tapered poles with cut end-grain, collars and joints in any direction.
func pole(p:Vector3,q:Vector3,r:float,end:float,color:Color,wood:=false,count:=12):
	var axis:=(q-p).normalized()
	var x:=axis.cross(Vector3.UP if absf(axis.y)<.98 else Vector3.RIGHT).normalized()
	var z:=axis.cross(x)
	var cut:=PLANK if wood else color
	for i in count:
		var a:=TAU*i/count
		var b:=TAU*(i+1)/count
		var u:=cos(a)*x+sin(a)*z
		var v:=cos(b)*x+sin(b)*z
		var dye:=color.darkened(rng.randf_range(.0,.32)) if wood else color
		strip(detail,p+u*r,p+v*r,q+v*end,q+u*end,(u+v).normalized(),dye.darkened(.2),dye)
		for tip in [false,true]:
			var center:=q if tip else p
			var normal:=axis if tip else -axis
			var radius:=end if tip else r
			point(detail,center,normal,cut.darkened(.25))
			point(detail,center+(v if tip else u)*radius,normal,cut)
			point(detail,center+(u if tip else v)*radius,normal,cut)

func drum(center:Vector3,y:float,h:float,r:float,color:Color):
	pole(center+Vector3.UP*y,center+Vector3.UP*(y+h),r,r,color,false,24)

func equipment(filtering:bool):
	var w:=1.24 if filtering else .91
	block(Vector3(0,.034,0),Vector3(w,.102,.84),TRIM)
	for s in [-1,1]:
		var p:=Vector3(s*.283,0,0)
		if filtering:
			drum(p,.08,.66,.254,STEEL)
			for y in [.10,.26,.59,.72]:drum(p,y,.036,.267,CAP if y>.6 else TRIM)
			drum(p,.756,.052,.231,STEEL)
			drum(p,.808,.085,.101,TRIM)
			drum(p,.893,.013,.087,Color("58baa4"))
			pole(p+Vector3(0,.29,.22),p+Vector3(0,.29,.373),.045,.045,CAP)
			pole(p+Vector3(0,.29,.37),p+Vector3(0,.05,.37),.044,.044,TRIM)
		else:
			block(p+Vector3(0,.33,0),Vector3(.066,.51,.57),STEEL)
	if filtering:
		block(Vector3(0,.49,.29),Vector3(.31,.26,.16),TRIM)
		block(Vector3(0,.505,.375),Vector3(.24,.14,.018),Color("80bcad"))
		for j in 6:block(Vector3(-.087+.035*j,.51,.386),Vector3(.014,.07,.008),STEEL)
	else:
		pole(Vector3(0,.21,0),Vector3(0,.53,0),.12,.343,STEEL,false,24)
		drum(Vector3.ZERO,.51,.32,.342,CAP)
		drum(Vector3.ZERO,.8,.049,.374,TRIM)
		pole(Vector3(0,.849,0),Vector3(0,.95,0),.37,.11,Color("c27838"),false,24)
		drum(Vector3.ZERO,.94,.067,.08,TRIM)
		block(Vector3(0,.158,.21),Vector3(.36,.054,.42),Color("b97138"))
		for s in [-1,1]:block(Vector3(s*.17,.2,.21),Vector3(.026,.09,.42),TRIM)
		for j in 25:
			var pos:=Vector3(rng.randf_range(-.14,.14),.19,rng.randf_range(.14,.39))
			pole(pos,pos+Vector3.UP*.025,.018,.014,Color("733d21"),false,6)

func build(kind:String)->ArrayMesh:
	rng.seed=190+KINDS.find(kind)
	detail=begin()
	match kind:
		"filter","fish_feeder":equipment(kind=="filter")
		"float_log":
			pole(Vector3(-.81,0,-.17),Vector3(.69,.08,.14),.194,.115,BARK,true,17)
			pole(Vector3(.15,.066,.01),Vector3(.49,.29,-.24),.084,.035,BARK,true)
			pole(Vector3(-.31,.06,-.08),Vector3(-.69,.12,.28),.093,.046,BARK,true)
		"beaver_lodge":
			# Leave the centre clear for the resting animal.
			for i in 52:
				var a:=i*2.4
				var u:=Vector3(cos(a),0,sin(a))
				var v:=Vector3(-u.z,0,u.x)
				var p:=u*(.71-.0017*i)+Vector3.UP*(.012+i*.006)
				pole(p-v*.39,p+v*.39+Vector3.UP*rng.randf_range(-.09,.11),.048,.028,BARK.lightened(rng.randf()*.2),true,7)
			for j in 6:sedge(Vector3(cos(j),0,sin(j))*.82,.32)
		"underwater_rock":
			boulder(Vector3.ZERO,Vector3(.65,.39,.49),.4)
			boulder(Vector3(.42,.015,.23),Vector3(.34,.21,.42),-.7)
		"croc_bask","turtle_bask":
			var k:=1. if kind=="croc_bask" else .62
			boulder(Vector3.ZERO,Vector3(.95,.135,.96)*k,.08)
			for i in 14:
				var a:=i*TAU/14.
				var p:=Vector3(cos(a),0,sin(a))*.81*k
				boulder(p,Vector3(.17,.089,.18)*k,a)
				if i%5==0:sedge(p,.21*k)
		"wet_boardwalk","glass_view","penguin_deck":
			var deep:=.66 if kind=="penguin_deck" else .94
			for side in [-1,1]:
				block(Vector3(side*.67,.014,0),Vector3(.12,.074,deep*2.),TRIM)
				for sign_z in [-1,1]:
					var p:=Vector3(.82*side,0,.86*deep*sign_z)
					pole(p,p+Vector3.UP*.173,.065,.061,BARK,true)
			for j in 12:
				block(Vector3(0,.065,deep*((j+.5)/6.-1)),Vector3(1.84,.057,deep*.154),PLANK.darkened(rng.randf()*.16))
	detail.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.78
	detail.set_material(mat)
	return detail.commit()
