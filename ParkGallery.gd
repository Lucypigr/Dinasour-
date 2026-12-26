extends "res://ParkEnclosure.gd"
## Modular ribs, glazed vaults, hardware and aquarium services.
const DEEP="204749"
const COPPER="c79156"
const IVORY="d7d5bd"
const ALLOY="639290"
const CASES={"filter":"5a8177","oxygen":"6aa6a8","temperature":"8d6250","circulation":"407985","feeder":"b9874b","medical":"c7d7c9","enrich":"e9ae68","keeper":"53735e"}
static var pieces:Dictionary={}
var batches:Dictionary={}
var rng:=RandomNumberGenerator.new()

func put(kind:String,pos:Vector3,turn:=0.,scale:=Vector3.ONE):
	if not batches.has(kind):batches[kind]=[]
	batches[kind].append(place(pos,turn,scale))

func mount_all(root:Node3D):
	for kind in batches:
		if not pieces.has(kind):pieces[kind]=fabricate(kind)
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=pieces[kind]
		mm.instance_count=batches[kind].size()
		for i in mm.instance_count:mm.set_instance_transform(i,batches[kind][i])
		var item:=MultiMeshInstance3D.new()
		item.name="Gallery_"+kind
		item.multimesh=mm
		if kind=="vault":item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(item)

func arch(t:float,z:float)->Vector3:
	return Vector3(.996*cos(t),1.252+.638*sin(t),z)

func branch(p:Vector3,axis:Vector3,r:float,depth:int,shade:String):
	var end:=p+axis
	beam(p,end,r,r,shade,2,false,.31)
	if depth<=0:
		beam(end,end+axis*.26,r*.89,r*.89,"f4cb9a")
		return
	for side in [-1.,1.]:
		var d:=Vector3(rng.randf_range(-.85,.85),1.,rng.randf_range(-.69,.69))
		d.x+=side*.53
		branch(end,(axis.normalized()*.45+d).normalized()*axis.length()*.76,r*.66,depth-1,shade)

func fabricate(kind:String)->ArrayMesh:
	if kind=="vault":
		var acrylic:=ShaderMaterial.new()
		acrylic.shader=preload("res://art/gallery.gdshader")
		begin(acrylic)
		dye=Color.WHITE
		for i in 16:
			var a:=PI*i/16.
			var b:=PI*(i+1)/16.
			quad(arch(a,-1),arch(a,1),arch(b,1),arch(b,-1),Vector3(cos(a),sin(a),0),2,.18)
		for x in [-.996,.996]:
			quad(Vector3(x,.04,-1),Vector3(x,.04,1),Vector3(x,1.253,1),Vector3(x,1.253,-1),Vector3(signf(x),0,0),2,1.21)
		st.index()
		return st.commit()
	begin(mesh("post").surface_get_material(0))
	match kind:
		"landing":
			# Bevelled slats on a dark pontoon. Origin is the walking surface.
			bar(-.146,.19,1.88,DEEP,2,false,.94)
			for j in 12:
				var z:float=(j-5.5)*.158
				bar(-.034,.068,.153,["bb8556","bb9067","a7754b","b28151"][j%4],0,false,.954,z)
				for x in [-.862,.862]:
					beam(Vector3(x,-.009,z),Vector3(x,.002,z),.018,.018,ALLOY,2,false,.65)
			for z in [-.945,.945]:
				bar(-.114,.04,.026,COPPER,2,false,.9,z)
		"rib","portal":
			var entrance:=kind=="portal"
			var w:=.135 if entrance else .046
			for i in 16:
				var a:=PI*i/16.
				var b:=PI*(i+1)/16.
				beam(arch(a,0),arch(b,0),w,.048,DEEP)
				if entrance:
					beam(arch(a,.084),arch(b,.084),.054,.066,COPPER)
					beam(arch(a,.145),arch(b,.145),.052,.072,DEEP)
			for x in [-.993,.993]:
				upright(x,.022,1.256,.058,w,DEEP)
				if entrance:
					upright(x,.04,1.38,.164,.32,DEEP)
					upright(x,.13,1.26,.176,.074,COPPER)
			if entrance:
				bar(2.112,.478,.214,DEEP,2,false,1.075)
				bar(2.351,.07,.25,IVORY,2,false,1.09)
				bar(1.898,.054,.245,COPPER,2,false,1.08)
				# Twin brass waves over the entry lintel.
				for j in 2:
					for k in 14:
						var x:float=(k-7)*.074
						beam(Vector3(x,2.05+.083*j+.036*sin(10*x),.122),Vector3(x+.074,2.05+.083*j+.036*sin(10*(x+.074)),.122),.023,.019,IVORY)
		"rim":
			bar(.144,.225,.154,DEEP,2,false,1.)
			bar(.243,.031,.162,COPPER,2,false,1.)
		"mullion":
			upright(0,0,1.,.088,.116,DEEP)
			upright(0,.014,.079,.136,.157,ALLOY)
			upright(0,.94,.96,.126,.133,COPPER)
		"runner":
			bar(.146,.212,.122,DEEP,2,false,1.)
			bar(.239,.024,.134,IVORY,2,false,1.)
			bar(.744,.052,.088,ALLOY,2,false,1.)
			bar(.788,.042,.098,COPPER,0,false,1.)
			for x in [-.94,.94]:upright(x,.15,.745,.038,.05,DEEP)
		"walkway":
			for i in 10:
				bar(.033,.047,.196,"997458" if i%2 else "a68360",0,false,1.,-.9+i*.2)
		"coral":
			rng.seed=997
			for i in 9:
				var a:=i*2.399
				var origin:=Vector3(cos(a)*.13,.135,sin(a)*.13)
				branch(origin,Vector3(cos(a)*.143,rng.randf_range(.138,.215),sin(a)*.143),.077,3,["cb6052","d87962","dc904d"][i%3])
		_:
			var color:String=CASES[kind]
			bar(.099,.18,.87,DEEP,2,false,.55)
			bar(.516,.724,.768,color,2,false,.483)
			bar(.898,.08,.86,IVORY,2,false,.527)
			for x in [-.445,.445]:upright(x,.14,.89,.074,.801,DEEP)
			for z in [-.399,.399]:
				for j in 5:bar(.273+.057*j,.032,.043,DEEP,2,false,.334,z)
				bar(.731,.112,.041,DEEP,2,false,.35,z)
				bar(.735,.038,.048,"9fc5ac",2,false,.217,z)
			if kind=="feeder":
				bar(.994,.129,.52,COPPER,2,false,.34)
				bar(1.074,.042,.556,DEEP,2,false,.36)
			else:
				for x in [-.26,.26]:
					beam(Vector3(x,.924,-.16),Vector3(x,1.091,-.16),.076,.076,ALLOY)
					beam(Vector3(x,1.078,-.16),Vector3(x,1.078,.458),.076,.076,ALLOY)
					beam(Vector3(x,1.078,.448),Vector3(x,.48,.448),.076,.076,ALLOY)
	st.index()
	return st.commit()
