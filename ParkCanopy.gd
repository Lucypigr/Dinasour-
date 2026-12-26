extends RefCounted
## Crown geometry in local metres. All trees share a cutout drawn in memory.
static var cache := {}
static var spray:Texture2D
static var needles:Texture2D
var rng:=RandomNumberGenerator.new()
var st:=SurfaceTool.new()
var green:Color
var branch_color:Color

static func supports(key:String)->bool:
	return key.begins_with("tree_pine") or key in ["tree_tall","tree_thin","tree_default","tree_default_dark","tree_oak","tree_oak_fall","tree_oak_dark","tree_detailed","tree_detailed_dark","plant_bushDetailed","plant_bush","plant_bushLarge","plant_bushSmall"]

static func mesh(key:String)->ArrayMesh:
	if not cache.has(key):
		var tree=load("res://ParkCanopy.gd").new()
		cache[key]=tree.generate(key)
	return cache[key]

static func leaves()->Texture2D:
	if spray:return spray
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
	svg+='<path d="M128 258Q126 116 131 24" stroke="#bca476" stroke-width="6" fill="none"/>'
	for i in 6:
		for side in [-1,1]:
			var y:=238-i*33+(8 if side<0 else 0)
			var length:=1.0-.045*i
			svg+='<g transform="translate(128 %d) scale(%f %f)">'%[y,length*side,length]
			svg+='<path d="M0 0Q40 -16 84 -54" stroke="#cbba88" stroke-width="3" fill="none"/>'
			for j in 5:
				var angle:int=[-90,-18,-84,-6,-38][j]
				var x:int=[16,25,44,57,72][j]
				var level:=166+((i*7+j*41)%90)
				svg+='<g transform="translate(%d %d) rotate(%d)">'%[x,-x*.58,angle]
				svg+='<path fill="rgb(%d,%d,%d)" d="M0 0Q12 -24 46 0Q12 21 0 0"/>'%[level,level,level]
				svg+='<path fill="#ffffff" opacity=".35" d="M0 0Q12 -24 46 0L12 -2Z"/></g>'
			svg+='</g>'
	svg+='<path fill="#e9efda" d="M130 46Q100 28 134 0Q151 28 130 46"/></svg>'
	var img:=Image.new()
	img.load_svg_from_string(svg)
	img.fix_alpha_edges()
	img.generate_mipmaps()
	spray=ImageTexture.create_from_image(img)
	return spray

func point(p:Vector3,n:Vector3,c:Color,uv:Vector2):
	st.set_normal(n)
	st.set_color(c)
	st.set_uv(uv)
	st.add_vertex(p)

func limb(a:Vector3,b:Vector3,start:float,end:float,sides:int):
	var axis:=(b-a).normalized()
	var tangent:=axis.cross(Vector3.FORWARD).normalized()
	for i in sides:
		var n:=tangent.rotated(axis,TAU*i/sides)
		var m:=tangent.rotated(axis,TAU*(i+1)/sides)
		var c:=branch_color.lerp(Color("504031"),rng.randf()*.6)
		for k in [0,1,2,2,1,3]:
			var normal:=n if k%2==0 else m
			point((a+normal*start) if k<2 else (b+normal*end),normal,c,Vector2(-1,0))

func fan(base:Vector3,dir:Vector3,size:float,tint:Color):
	var side:=dir.cross(Vector3.UP).normalized().rotated(dir,rng.randf_range(-.8,.8))
	var normal:=side.cross(dir).normalized().lerp(Vector3.UP,.5).normalized()
	for k in [0,1,2,2,1,3]:
		var uv:=Vector2(k%2,0 if k>1 else 1)
		var p:=base+(side*(uv.x-.5)*.9+dir*(1.0-uv.y))*size
		point(p,normal,tint.darkened(.22*uv.y),uv)

func generate(key:String)->ArrayMesh:
	rng.seed=key.hash()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if key.begins_with("tree_pine"):
		conifer(key)
		return finish(needle_spray())
	var shrub:=key.begins_with("plant")
	branch_color=Color("816851") if "dark" not in key else Color("5c4939")
	var wide:="oak" in key
	green=Color("648853" if not shrub else "568751")
	if "dark" in key:green=Color("476c4c")
	if "fall" in key:green=Color("c48233")
	var fork:=Vector3(.08,.24 if shrub else 1.46,-.09)
	var root:=Vector3(.012,.34,.024)
	if not shrub:
		limb(Vector3.ZERO,root,.227,.159,9)
		for j in 7:
			var base:=Vector3.RIGHT.rotated(Vector3.UP,j*.898)*rng.randf_range(.30,.59)
			limb(root,base,.078,.025,4)
		limb(root,fork,.161,.122,8)
	else:
		limb(Vector3.ZERO,fork,.16,.117,7)
	var top:=Vector3(.11,2.89 if wide else 3.49,.04)
	var count:=7 if shrub else 13
	var offset:=rng.randf_range(-PI,PI)
	for i in count:
		var a:=offset+i*2.39996+rng.randf_range(-.17,.17)
		var f:=float(i)/count
		var r:=Vector3(cos(a),0,sin(a))
		var start:=fork.lerp(top,f) if not shrub else fork
		if not shrub and i<12:limb(start,fork.lerp(top,(i+1)/13.0),.132-.095*f,.124-.095*f,6)
		var reach:=rng.randf_range(.79,1.23)*(1.38 if wide else .88)*(1.0-f*(.35 if wide else .58))
		var knee:=start+r*reach*.53+Vector3.UP*rng.randf_range(.14,.38)
		var tip:=knee+r*reach*.38+Vector3.UP*rng.randf_range(.23,.56)
		limb(start,knee,.078,.047,5)
		limb(knee,tip,.048,.023,4)
		for j in (3 if shrub else 4):
			var heading:=r.rotated(Vector3.UP,(j-1.5)*1.06)
			var end:=tip+heading*rng.randf_range(.19,.51)+Vector3.UP*rng.randf_range(-.15,.46)
			limb(tip,end,.024,.008,3)
			var tint:=green.lerp(Color("aac05b") if not "fall" in key else Color("f3c65c"),rng.randf_range(0,.38)).darkened(.22*(1-f))
			for k in (4 if shrub else 5):
				var dir:=(heading.rotated(Vector3.UP,k*2.39996)+Vector3.UP*rng.randf_range(-.59,1.35)).normalized()
				fan(end,dir,rng.randf_range(.56,.94),tint)
	return finish(leaves(),Vector3(.72,1.3,.72) if key in ["tree_thin","tree_tall"] else Vector3.ONE)

func finish(texture:Texture2D,scale:=Vector3.ONE)->ArrayMesh:
	if scale!=Vector3.ONE:
		var remap:=SurfaceTool.new()
		remap.begin(Mesh.PRIMITIVE_TRIANGLES)
		remap.append_from(st.commit(),0,Transform3D(Basis.from_scale(scale),Vector3.ZERO))
		st=remap
	st.index()
	var result:=st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/canopy.gdshader")
	mat.set_shader_parameter("spray",texture)
	result.surface_set_material(0,mat)
	return result

static func needle_spray()->Texture2D:
	if needles:return needles
	var svg:='<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">'
	svg+='<path d="M123 256L128 3L134 256Z" fill="#cec6ab"/>'
	for i in 14:
		for side in [-1,1]:
			var scale:=1.0-.055*i
			svg+='<g transform="translate(128 %d) scale(%f %f)">'%[248-16*i+side*3,scale*side,scale]
			svg+='<path fill="#c0c8a9" d="M0 4L0 -4L118 -75Z"/>'
			for j in 12:
				var depth:=171+(j*13+i*41)%80
				svg+='<path d="M%d %d l8 -23 l1 15 l17 -17 l-9 15 l20 -5 l-26 17Z" fill="rgb(%d,%d,%d)"/>'%[j*8,-j*5,depth,depth,depth]
			svg+='</g>'
	var img:=Image.new()
	img.load_svg_from_string(svg+"</svg>")
	img.fix_alpha_edges()
	img.generate_mipmaps()
	needles=ImageTexture.create_from_image(img)
	return needles

func conifer(key:String):
	var tall:="Tall" in key
	var rounded:="Round" in key
	var height:=5.8 if tall else 4.5
	branch_color=Color("725744")
	var low:=1.3 if tall else .74
	limb(Vector3.ZERO,Vector3.UP*height,.165,.023,8)
	for tier in 10:
		var u:=tier/9.0
		var radius:=(1.6 if rounded else 1.23)*pow(1.05-u,.51 if rounded else .79)
		var angle:=tier*2.39996
		var branches:=6 if tier<7 else 5
		for j in branches:
			var a:=angle+j*TAU/branches+rng.randf_range(-.18,.18)
			var radial:=Vector3(cos(a),0,sin(a))
			var start:=Vector3.UP*(lerpf(low,height-.14,u)+rng.randf_range(-.19,.19))
			var end:=start+radial*radius*rng.randf_range(.77,1.12)+Vector3.UP*(u*.16-.22)
			limb(start,end,.033,.006,3)
			var color:=Color("436e5c").lerp(Color("88a76a"),u*.72+rng.randf_range(-.12,.12))
			for k in 4:
				var spread:=(k-1)*.79 if k<3 else .12
				var dir:=radial.rotated(Vector3.UP,spread)
				dir.y=lerpf(-1.1,-.16,u)+rng.randf_range(-.32,.26) if k<3 else 1.45
				fan(start.lerp(end,.72-absf(spread)*.42 if k<3 else .08),dir.normalized(),radius*.55+.39,color)
