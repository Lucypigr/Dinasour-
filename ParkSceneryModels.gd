extends RefCounted
## Original low-poly ornaments, shared primitive meshes through the park factory.
const C=preload("res://ParkBuildCatalog.gd")
static func part(p:Node,n:Node3D,x:float,y:float,z:float,a:float,b:float,c:float,color:String,round_shape:=false)->MeshInstance3D:
	return p.shape(n,Vector3(x,y,z),Vector3(a,b,c),color,round_shape)
static func draw(p:Node,n:Node3D,k:String,theme:String):
	if preload("res://ParkFormalArt.gd").prop(n,k):return
	var pal:Array=C.PALETTES[C.theme(theme)]
	var wood:String=pal[0]
	var roof:String=pal[1]
	var trim:String=pal[2]
	match k:
		"grass_tuft","reeds","fern":
			for i in (9 if k=="fern" else 7):
				var a:=i*TAU/7
				var h:=.75 if k=="reeds" else .38 if k=="fern" else .25
				var leaf:=part(p,n,cos(a)*.21,h*.5,sin(a)*.21,.07,h,.16 if k=="fern" else .07,"688e47",true)
				leaf.rotation=Vector3(sin(a)*.45,0,cos(a)*.45)
		"bush","flowers","planter":
			if k=="planter": part(p,n,0,.14,0,1.5,.28,1.3,wood)
			for i in 7:
				var a:=i*TAU/7
				var x:=cos(a)*.46
				var z:=sin(a)*.38
				part(p,n,x,.28,z,.44,.45,.4,"527c45",true)
				if k!="bush": part(p,n,x,.55,z,.21,.15,.21,["d98967","e9ca66","bb91c7"][i%3],true)
		"oak","pine","palm","bamboo","cactus":
			if k=="bamboo":
				for i in 5:
					var x:=cos(i*TAU/5)*.40
					var z:=sin(i*TAU/5)*.40
					part(p,n,x,.9,z,.11,1.8,.11,"8fa54e")
					for j in 4:
						part(p,n,x+.13,.3+j*.43,z,.34,.08,.19,"528548",true)
				return
			part(p,n,0,.85,0,.25,1.7,.25,"59894f" if k=="cactus" else wood,true)
			if k=="cactus":
				for x in [-.37,.37]:
					part(p,n,x,.79,0,.65,.22,.25,"59894f",true)
					part(p,n,x*1.55,1.02,0,.22,.72,.25,"59894f",true)
			elif k=="pine":
				for i in 4:
					var h:=1.0+i*.35
					var mesh:=CylinderMesh.new()
					mesh.top_radius=0.04
					mesh.bottom_radius=.73-i*.13
					mesh.height=.76
					mesh.radial_segments=7
					var node:=MeshInstance3D.new()
					node.mesh=mesh
					var m:=StandardMaterial3D.new()
					m.albedo_color=Color("486c50")
					node.material_override=m
					node.position=Vector3(0,h,0)
					n.add_child(node)
			elif k=="palm":
				for i in 7:
					var a:=i*TAU/7
					var leaf:=part(p,n,cos(a)*.46,1.8,sin(a)*.46,1.05,.14,.29,"63964c",true)
					leaf.rotation.y=-a
			else:
				for i in 5:
					var a:=i*TAU/5
					part(p,n,cos(a)*.39,1.65+float(i%2)*.28,sin(a)*.38,.95,.9,.87,"63854a",true)
		"pebbles","boulder","pillar","rockery","cave":
			var amount:=1 if k=="boulder" or k=="pillar" else 5
			for i in amount:
				var a:=i*TAU/amount
				var h:=1.65 if k=="pillar" else .85 if k=="boulder" or k=="cave" else .2+float(i%3)*.17
				var rock:=part(p,n,cos(a)*(.52 if amount>1 else 0),h*.5,sin(a)*(.45 if amount>1 else 0),.9 if k=="boulder" else .48,h,.64,"9b9485",true)
				rock.rotation.y=a
			if k=="cave":
				part(p,n,0,.92,0,1.65,.56,1.38,"827b70",true)
				part(p,n,0,.38,.53,.62,.65,.09,"35352e",true)
		"lily_pool","spring","fountain":
			part(p,n,0,.10,0,1.78,.2,1.74,trim,true)
			part(p,n,0,.21,0,1.48,.06,1.44,"579f9c",true)
			if k=="lily_pool":
				for i in 5:
					var a:=i*TAU/5
					preload("res://ParkFormalArt.gd").add(n,"nature/lily_large",Vector3(cos(a)*.48,.24,sin(a)*.48),Vector3(.34,.18,.34),a)
			elif k=="spring":
				for i in 5: part(p,n,(i-2)*.23,.30,-.55,.38,.46,.39,"948a77",true)
			else:
				part(p,n,0,.53,0,.23,.72,.23,wood)
				part(p,n,0,.88,0,.68,.15,.68,trim,true)
				part(p,n,0,1.12,0,.10,.52,.10,"9fd3d5",true)
		"seat":
			for x in [-.5,.5]: part(p,n,x,.22,0,.14,.44,.48,wood)
			for z in [-.16,0,.16]: part(p,n,0,.46,z,1.4,.09,.13,trim)
			part(p,n,0,.72,.25,1.4,.35,.10,roof)
		"lamp","lantern":
			part(p,n,0,.12,0,.5,.24,.5,wood)
			part(p,n,0,.8,0,.12,1.5 if k=="lamp" else .80,.12,wood)
			var h:=1.60 if k=="lamp" else 1.1
			part(p,n,0,h,0,.42,.36,.42,"f5d892")
			part(p,n,0,h+.22,0,.56,.12,.56,roof)
		"sign","flag":
			part(p,n,0,.68,0,.14,1.36,.14,wood)
			part(p,n,.28,1.25,0,.82,.45,.09,roof)
			if k=="sign":
				for y in [1.16,1.29,1.42]: part(p,n,.28,y,.052,.53,.04,.018,trim)
			else: part(p,n,.68,1.2,0,.12,.25,.09,trim)
		"statue","urn":
			part(p,n,0,.17,0,.85,.34,.85,wood)
			part(p,n,0,.64,0,.59,.71,.49,trim,true)
			part(p,n,0,1.05,0,.36,.32,.36,trim,true)
			if k=="statue":
				for x in [-.38,.38]: part(p,n,x,.72,0,.42,.18,.18,trim,true)
		"arch","climber","canopy","indoor","hanging":
			for x in [-.65,.65]:
				for z in ([-.54,.54] if k!="arch" else [0.0]):
					part(p,n,x,.7,z,.13,1.4,.13,wood)
			part(p,n,0,1.44,0,1.65,.14,1.3 if k in ["canopy","indoor"] else .22,roof)
			if k=="indoor":
				part(p,n,0,.72,-.64,1.53,1.35,.12,trim)
				for x in [-.73,.73]: part(p,n,x,.72,0,.12,1.35,1.25,trim)
			elif k=="climber":
				for j in 5: part(p,n,-.5,.25+j*.25,0,.56,.08,.63,trim)
				part(p,n,0,.91,.3,1.35,.12,.52,wood)
			elif k=="hanging":
				part(p,n,0,1.08,0,.05,.62,.05,trim)
				part(p,n,0,.68,0,.42,.42,.42,"d09b46",true)
		"fallen_tree","stumps","scratch":
			for i in (3 if k=="stumps" else 1):
				var body:=part(p,n,float(i-1)*.46 if k=="stumps" else 0,.38,0,.39,.76,.39,wood,true)
				if k=="fallen_tree":
					body.rotation.z=PI/2
					body.scale*=Vector3(1,2.0,1)
					part(p,n,.28,.43,.26,.16,.55,.16,wood)
				else:
					part(p,n,body.position.x,.78,0,.41,.07,.41,trim,true)
		"puzzle","meat_rack","nest","sandpit","tunnel":
			part(p,n,0,.11,0,1.5,.22,1.3,wood)
			match k:
				"puzzle":
					for i in 4: part(p,n,(i%2-.5)*.63,.36,(floori(i/2.0)-.5)*.58,.49,.30,.49,trim if i%2 else roof)
				"meat_rack":
					for x in [-.52,.52]: part(p,n,x,.62,0,.12,1.24,.12,wood)
					part(p,n,0,1.25,0,1.25,.10,.12,trim)
					for x in [-.32,.32]: part(p,n,x,.92,0,.23,.36,.21,"a95745",true)
				"nest":
					for i in 8: part(p,n,cos(i*TAU/8)*.54,.3,sin(i*TAU/8)*.48,.44,.20,.28,trim,true)
				"sandpit": part(p,n,0,.24,0,1.3,.06,1.1,"dbbe83")
				"tunnel":
					for i in 7:
						var a:=i*PI/6
						var b:=part(p,n,cos(a)*.58,.18+sin(a)*.58,0,.31,.28,1.26,trim)
						b.rotation.z=a
