extends "res://ParkWetlandProps.gd"
## One fixed mesh per building type. X faces the counter, +Z faces the path.
const FRAME=Color("233f3c")
const COPPER=Color("995f3e")
const CEDAR=Color("b58453")
const STONE=Color("a3987f")
const PLASTER=Color("d7cbb0")
const PANE=Color("45777a")
const SHADOW=Color("162b2f")
const LEAF=Color("456541")
const ROOF=Color("385852")
const PUBLIC=["ticket","food","drink","souvenir"]
const CLINIC=["lab","hatchery","vet"]
const OPEN=["pavilion","education"]
const STAFF=["prep","rest","maintenance","cleaning"]

static func mount(parent:Node3D,key:String,tint:Color):
	var id:="eco/"+key
	if not cache.has(id):cache[id]=new().station(key,tint)
	var n:=MeshInstance3D.new()
	n.name="CedarFrame"
	n.mesh=cache[id]
	parent.add_child(n)

func box(x:float,y:float,z:float,w:float,h:float,d:float,tone:Color):
	block(Vector3(x,y,z),Vector3(w,h,d),tone)

func siding(x:float,y:float,z:float,w:float,h:float):
	var count:=maxi(1,roundi(w/.072))
	for j in count:
		box(x+w*((j+.5)/count-.5),y,z,w/count-.007,h,.036,CEDAR.darkened(rng.randf()*.26))

func deck_leaf(start:Vector3,angle:float,size:float):
	var side:=Vector3(cos(angle),0,sin(angle))
	var tangent:=Vector3(-side.z,0,side.x)
	var mid:=start+(side*.35+Vector3.UP*.69)*size
	var tip:=start+(side*.82+Vector3.UP*rng.randf_range(.45,1.16))*size
	var color:=LEAF.lerp(Color("a4b253"),rng.randf()*.77)
	for s in [-1,1]:
		var ridge:Vector3=mid+tangent*size*.22*s-Vector3.UP*.021
		strip(detail,start,ridge,tip,mid,(Vector3.UP+tangent*s*.42).normalized(),LEAF.darkened(.41),color)

func planter(x:float,z:float,w:float):
	box(x,.15,z,w,.166,.229,STONE.darkened(.25))
	box(x,.24,z,w+.014,.032,.245,STONE)
	box(x,.258,z,w-.035,.014,.19,SHADOW)
	for j in 7:
		var p:=Vector3(x+(j/7.-.43)*w,.265,z)
		for k in 6:deck_leaf(p,k*2.41+j,rng.randf_range(.105,.219))

func panel(x:float,y:float,z:float,w:float,h:float,bays:int):
	box(x,y,z,w,h,.044,FRAME)
	for j in bays:
		var px:=x+w*((j+.5)/bays-.5)
		var r:=w/bays*.5-.016
		var a:=Vector3(px-r,y-h*.5+.031,z+.024)
		var b:=Vector3(px+r,a.y,a.z)
		var u:=Vector3.UP*(h-.062)
		strip(detail,a,b,b+u,a+u,Vector3.BACK,SHADOW,PANE.lightened(.09))
		var glint:=Vector3.UP*(h*.24)
		strip(detail,a+u*.51,b+u*.65,b+u*.65+glint,a+u*.51+glint,Vector3.BACK,PANE,PANE.lightened(.11))

func folded_roof(y:float,rise:float,shade:Color):
	# Sloping paired aluminum leaves with cedar edges and standing seams.
	for s in [-1.,1.]:
		var a:=Vector3(0,y+rise,-.967)
		var b:=Vector3(s*.975,y+.042,-.967)
		var length:=Vector3.BACK*1.90
		var normal:=Vector3(s*(rise-.042),.975,0).normalized()
		strip(detail,a,b,b+length,a+length,normal,shade.darkened(.17),shade)
		strip(detail,a-Vector3.UP*.042,b-Vector3.UP*.042,b+length-Vector3.UP*.042,a+length-Vector3.UP*.042,-normal,BARK,PLANK)
		for j in 9:
			var p:=a.lerp(b,j/8.)
			pole(p,p+length,.009,.009,shade.lightened(.08),false,5)
		for end in [Vector3.ZERO,length]:
			pole(a+end,b+end,.032,.032,CEDAR,true,6)
		pole(b,b+length,.036,.036,FRAME,false,6)
		for z in [-.72,.28,.758]:
			pole(Vector3(s*.827,1.031,z),Vector3(s*.827,y+.036,z),.032,.032,BARK,true,6)

func sunshade(accent:Color):
	for j in 11:
		var a:=Vector3(-.924+j*.168,1.353,.349)
		var w:=Vector3.RIGHT*.168
		var d:=Vector3(0,-.223,.608)
		var color:=accent if j%2==0 else Color("edd7a2")
		strip(detail,a,a+w,a+w+d,a+d,Vector3(0,.608,.223).normalized(),color.darkened(.28),color)
		box(a.x+.084,1.083,.943,.164,.098,.032,color)

func fittings(key:String,y:float):
	if key=="vet":
		box(-.18,y+.39,-.32,.752,.04,.748,Color("11644c"))
		box(-.18,y+.42,-.32,.681,.07,.204,Color("ecf3d1"))
		box(-.18,y+.421,-.32,.202,.078,.682,Color("ecf3d1"))
	if key=="ticket":
		for side in [-1,1]:
			var x:float=side*.767
			box(x,1.293,.748,.083,.531,.063,CEDAR)
			box(x,1.391,.752,.184,.318,.069,Color("be7737"))
			box(x,1.393,.794,.126,.06,.016,PLASTER)
	if key=="maintenance":
		for s in [-1,1]:
			box(s*.706,.282,.458,.046,.423,.052,Color("e6a02e"))
			for j in 3:box(s*.706,.156+j*.112,.462,.049,.037,.054,FRAME)
	if key=="cleaning":
		for i in 2:
			var p:=Vector3(-.556+i*.346,y,0)
			drum(p,.06,.32,.15,STEEL)
			drum(p,.38,.043,.159,TRIM)
			drum(p,.424,.056,.073,CAP)
	if key=="hatchery":
		for j in 3:
			var p:=Vector3(.139+j*.21,.57,.441)
			pole(p,p+Vector3.UP*.087,.065,.054,PLASTER,false,10)
			pole(p+Vector3.UP*.087,p+Vector3.UP*.123,.054,.014,CAP,false,10)
	if key=="education":
		for side in [-1.,1.]:
			var p:=Vector3(side*.69,.498,-.367)
			pole(p,p+Vector3.UP*.485,.022,.022,FRAME,false,6)
		box(0,1.005,-.369,1.476,.048,.16,CEDAR)
	if key=="souvenir":
		for i in 4:
			box(.345+i*.112,.565,.75,.095,.193,.129,[LEAF,COPPER,STEEL,CAP][i])
	if key=="lab":
		pole(Vector3(.639,y,.15),Vector3(.639,y+.47,.15),.018,.014,TRIM,false,6)
		for j in 3:drum(Vector3(.639,y,.15),.36+j*.045,.024,.078,CAP)

func roof(key:String,y:float):
	if key in ["pavilion","visitor","education","restaurant"]:
		var rise:float={"pavilion":.43,"visitor":.31,"education":.232,"restaurant":.39}[key]
		folded_roof(y,rise,ROOF if key in OPEN else COPPER if key=="restaurant" else STEEL)
		return
	var low:=key in PUBLIC
	var top:=ROOF if low or key in OPEN else Color("60756a") if key in STAFF else Color("959e8e")
	box(0,y-.054,-.224,1.955,.067,1.48,FRAME)
	box(0,y,-.224,1.91,.066,1.45,top)
	for j in 13:box((j-6)*.148,y+.041,-.224,.017,.019,1.443,top.darkened(.28))
	if key in CLINIC:
		# North-light monitor above a recessed strip of glazing.
		box(-.18,y+.158,-.32,1.18,.24,.67,PLASTER)
		panel(-.18,y+.163,.024,1.136,.215,5)
		box(-.18,y+.317,-.32,1.33,.078,.812,FRAME)
		for i in 5:box(-.18+(i-2)*.242,y+.368,-.32,.23,.027,.692,Color("507479"))
	elif key in ["rest","souvenir"]:
		for side in [-1,1]:
			box(0,y+.093,-.24+side*.49,1.75,.082,.36,FRAME)
			for j in 21:
				box((j-10)*.08,y+.15,-.24+side*.49,.077,.077,.335,LEAF.lightened(.19*rng.randf()))
	elif key in ["maintenance","cleaning","prep","toilet"]:
		for i in 2:
			var x:=.56-i*.45
			box(x,y+.124,-.44,.372,.18,.54,STEEL)
			for j in 6:box(x,y+.223,-.44+(j-2.5)*.074,.301,.023,.029,CAP)
	else:
		for i in 4:
			var x:float=(i-1.5)*.381
			box(x,y+.086,-.27,.359,.059,.903,FRAME)
			for j in 5:box(x,y+.123,-.27+(j-2)*.173,.335,.016,.157,Color("305269"))

func station(key:String,tint:Color)->ArrayMesh:
	rng.seed=key.hash()
	detail=begin()
	var open:=key in OPEN
	var y:=1.227 if key in PUBLIC else 1.31 if open else 1.425
	var accent:=tint.darkened(.32)
	roof(key,y)
	for s in [-1,1]:
		# Deep jambs and paired slats shade the side glazing.
		for z in [-.797,.373,.81]:
			box(.827*s,.58,z,.069,1.048,.076,FRAME)
			box(.827*s,.129,z,.089,.136,.102,STEEL)
		if not open:
			box(.797*s,.244,-.226,.104,.353,1.23,STONE)
			box(.797*s,.51+y*.30,-.226,.071,y-.61,1.159,PANE.darkened(.29))
			for j in 12:
				box(s*.845,(y+.365)*.5,-.763+j*.097,.068,y-.477,.036,CEDAR.darkened(.23*rng.randf()))
		box(.841*s,y-.146,-.179,.079,.127,1.313,COPPER)
		box(.83*s,1.012,.65,.085,.09,.639,FRAME)
		pole(Vector3(s*.827,.768,.807),Vector3(s*.827,1.01,.568),.026,.026,CEDAR,true,6)
	# Entrance canopy and fixed fascia. Sign sits flush on the front face.
	box(0,1.058,.643,1.898,.066,.591,FRAME)
	box(0,1.061,.937,1.899,.235,.064,accent)
	box(0,.946,.933,1.896,.022,.055,CEDAR)
	if key in ["food","drink","souvenir"]:
		sunshade(tint)
	else:
		for j in 9:box((j-4)*.196,1.113,.657,.135,.047,.476,CEDAR)
	box(0,1.06,.968,1.013,.255,.031,FRAME)
	fittings(key,y)
	if open:
		for j in 9:box((j-4)*.178,.582,-.728,.144,1.01,.041,CEDAR.darkened(.1*rng.randf()))
		if key=="education":
			panel(0,.705,-.404,1.34,.51,2)
			for i in 5:box(-.27,.793-i*.049,-.369,.47-i*.049,.021,.01,PLASTER)
			for i in 9:deck_leaf(Vector3(.296,.512,-.324),i*2.4,.32)
		planter(.545,.62,.358)
	else:
		box(0,.133,-.208,1.65,.157,1.174,FRAME)
		box(0,(y+.106)*.5,-.225,1.54,y-.16,1.11,PLASTER)
		box(0,.558,-.807,1.52,.68,.048,STONE)
		siding(0,.64,-.84,1.518,.62)
		panel(0,(y+.984)*.5,.35,1.552,y-1.012,6)
		if key in PUBLIC:
			siding(0,.305,.357,1.59,.37)
			panel(0,.728,.378,1.56,.482,3)
			box(0,.493,.473,1.61,.067,.325,FRAME)
			box(0,.531,.478,1.582,.022,.301,CEDAR)
			for s in [-1,1]:box(s*.567,.742,.456,.033,.401,.041,PLASTER)
			if key=="ticket":
				for i in [-1,1]:
					box(i*.338,.622,.512,.162,.143,.078,STEEL)
					box(i*.338,.637,.554,.126,.074,.016,CAP)
			elif key=="drink":
				for i in 5:
					var p:=Vector3(-.23+.107*i,0,.493)
					pole(p+Vector3.UP*.545,p+Vector3.UP*.69,.031,.043,CAP,false,8)
					drum(p,.691,.014,.046,accent)
			else:
				for i in 5:
					var h:float=rng.randf_range(.087,.202)
					box(-.56+.165*i,.545+h*.5,.473,.115,h,.13,[CAP,COPPER,LEAF][i%3])
		else:
			panel(-.424,.557,.351,.549,.825,2)
			box(-.425,.465,.395,.015,.184,.028,CAP)
			if key in ["maintenance","cleaning","prep"]:
				for i in 11:box(.36,.191+i*.066,.362,.776,.058,.087,STEEL.lightened(.08*(i%2)))
			elif key=="toilet":
				siding(.34,.542,.369,.768,.83)
				panel(.338,.835,.416,.65,.171,3)
			else:
				panel(.355,.65,.349,.83,.537,3)
				siding(.355,.256,.36,.836,.23)
				if key=="lab":box(.418,.361,.483,.724,.066,.27,CEDAR)
				if key=="vet":
					box(.355,.682,.392,.282,.073,.02,Color("ecf3d1"))
					box(.355,.682,.393,.073,.282,.024,Color("ecf3d1"))
				if key=="hatchery":
					for i in 3:
						var p:=Vector3(.135+i*.21,0,.441)
						drum(p,.401,.131,.071,CAP)
						drum(p,.536,.025,.079,accent)
		planter(-.635,.783,.375)
	detail.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.73
	detail.set_material(mat)
	return detail.commit()

# Splayed glue-laminated timber bents support a pair of curved green roofs.
# Keep the central walk clear, including the legacy narrow entrance.
func gateway(width:float,h:float)->ArrayMesh:
	rng.seed=449
	detail=begin()
	for side in [-1.,1.]:
		var z:float=side*width*.5
		for x in [-.98,.98]:
			box(x,.29,z,.46,.58,.48,STONE)
			box(x,.607,z,.49,.068,.52,FRAME)
			for s in [-1.,1.]:
				var top:=Vector3(x*1.28,h-.13,z+s*minf(width*.21,1.2))
				pole(Vector3(x,.62,z),top,.118,.087,CEDAR,true,8)
				pole(top,top+Vector3.UP*.17,.116,.116,FRAME,false,8)
		for j in 10:
			var a:=j*.1
			var b:=a+.1
			var span:float=(width*.5+.89)*side
			var p:=Vector3(-1.97,h+.58*cos(a*PI*.83)+.41,span*a)
			var q:=Vector3(-1.97,h+.58*cos(b*PI*.83)+.41,span*b)
			var along:=Vector3.RIGHT*3.94
			var n:Vector3=along.cross(q-p).normalized()*-side
			strip(detail,p,q,q+along,p+along,n,ROOF.darkened(.14),ROOF)
			var under:=Vector3.DOWN*.15
			strip(detail,p+under,q+under,q+along+under,p+along+under,-n,BARK,CEDAR)
			pole(q,q+along,.022,.022,FRAME,false,6)
			for end in [Vector3.ZERO,along]:
				pole(p+end+under*.5,q+end+under*.5,.105,.105,COPPER,true,8)
			for r in 5:
				var beam:=Vector3(.31+r*.821,-.21,0)
				pole(p+beam,q+beam,.071,.071,CEDAR,true,6)
		for i in 7:
			var x:float=(i-3)*.264
			box(x,1.01,z,.104,1.84,.112,CEDAR.darkened(.19*rng.randf()))
		planter(0,z+side*.34,1.62)
	detail.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.76
	detail.set_material(mat)
	return detail.commit()
