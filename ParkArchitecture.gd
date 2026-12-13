extends RefCounted
## Original modular timber-and-stone buildings. Sizes stay in the historic footprint.
const LABELS={"ticket":"售票","food":"小食","drink":"飲料","toilet":"廁所","restaurant":"餐廳","souvenir":"紀念品","pavilion":"休憩亭","education":"解說站","prep":"備料室","rest":"員工室","maintenance":"維修站","cleaning":"清潔站","lab":"研究室","hatchery":"孵化中心","vet":"獸醫中心","visitor":"遊客中心"}
const ACCENTS={"ticket":"56755d","food":"b4764a","drink":"508b91","toilet":"69878a","restaurant":"885e43","souvenir":"a77a4d","pavilion":"5d774e","education":"6e8b6b","prep":"927447","rest":"507c5e","maintenance":"637d86","cleaning":"7d925f","lab":"507c82","hatchery":"bc9054","vet":"728f84","visitor":"5d805f"}

static func draw(park:Node,parent:Node3D,key:String,p:Vector3,foot:Vector3,yaw:float=0.0,font:Font=null)->Node3D:
	var n:=Node3D.new()
	n.name="Architecture_"+key
	parent.add_child(n)
	n.position=p
	n.rotation.y=yaw
	n.scale=Vector3(foot.x/2,foot.y,foot.z/2)
	var color:String=ACCENTS.get(key,"62806a")
	var roof:="496450" if key not in ["restaurant","souvenir","hatchery"] else "876744"
	var open:bool=key in ["pavilion","education"]
	var kiosk:bool=key in ["food","drink","ticket"]
	var tech:bool=key in ["lab","vet","hatchery","maintenance","cleaning"]
	var height:=1.30 if not tech else 1.55
	part(park,n,Vector3(0,.075,0),Vector3(1.86,.15,1.86),"a79b81")
	if not open:
		part(park,n,Vector3(0,height*.5+.06,-.04),Vector3(1.68,height,1.57),"d8c7a5" if not tech else "d9dace")
		part(park,n,Vector3(0,.23,0),Vector3(1.78,.37,1.69),"9d9885")
		for j in 4:
			for side in [-1.,1.]:
				part(park,n,Vector3(side*.85,.30+j*.23,-.08),Vector3(.028,.032,1.58),"b6a88c")
		# Recessed front portal or service counter, frame and glazing.
		var opening:=Vector3(1.12,.62,.08) if kiosk else Vector3(.58,1.02,.08)
		part(park,n,Vector3(0,.80 if kiosk else .64,.77),opening,"354f49")
		if kiosk:
			part(park,n,Vector3(0,.50,.90),Vector3(1.36,.12,.25),"af8e63")
			for j in 5:
				part(park,n,Vector3((j-2)*.29,1.16,.89),Vector3(.28,.08,.31),color if j%2==0 else "e7d5af")
			for x in [-.42,.42]:part(park,n,Vector3(x,.70,.82),Vector3(.18,.25,.13),"e6b66a",true)
		else:
			for x in [-.63,.63]:
				part(park,n,Vector3(x,.78,.77),Vector3(.32,.47,.07),"4a5e54")
				part(park,n,Vector3(x,.79,.82),Vector3(.26,.39,.04),"90b6b1")
				part(park,n,Vector3(x,.80,.85),Vector3(.04,.38,.02),"d1c7a9")
			part(park,n,Vector3(.19,.56,.83),Vector3(.06,.06,.06),"eac57c")
		for side in [-1.,1.]:
			part(park,n,Vector3(side*.86,.88,-.10),Vector3(.065,.54,.81),"4c645c")
			part(park,n,Vector3(side*.90,.88,-.10),Vector3(.032,.42,.68),"94b9b2")
	else:
		part(park,n,Vector3(0,.38,-.35),Vector3(1.28,.12,.36),"ad8659")
		if key=="education":
			part(park,n,Vector3(0,.88,-.42),Vector3(1.36,.80,.15),"596f51")
			for i in 4:part(park,n,Vector3(-.42+i*.28,.87,-.32),Vector3(.19,.24,.035),["d2b479","d5dfb7","82a29b","b2c7a7"][i])
	for x in [-.80,.80]:
		for z in [-.80,.80]:
			part(park,n,Vector3(x,height*.5+.12,z),Vector3(.12,height+.15,.12),"795a40")
			part(park,n,Vector3(x,.18,z),Vector3(.21,.29,.21),"a6a08b")
	for side in [-1.,1.]:
		var r:=part(park,n,Vector3(side*.46,height+.22,0),Vector3(1.06,.14,1.94),roof)
		r.rotation.z=-side*.30
		for i in 4:
			var trim:=part(park,n,Vector3(side*.46,height+.30,-.66+i*.44),Vector3(1.06,.035,.045),"68806a" if not tech else "879c91")
			trim.rotation.z=-side*.30
	part(park,n,Vector3(0,height+.40,0),Vector3(.16,.10,1.96),"ad9470")
	part(park,n,Vector3(0,height+.03,.88),Vector3(1.52,.28,.12),color)
	if tech:
		if key=="vet":
			part(park,n,Vector3(0,height+.72,-.10),Vector3(.62,.13,.20),"ae534e")
			part(park,n,Vector3(0,height+.72,-.10),Vector3(.20,.13,.62),"ae534e")
		elif key=="lab":
			part(park,n,Vector3(.5,height+.65,-.5),Vector3(.55,.12,.63),"435b65").rotation.x=.25
			part(park,n,Vector3(-.5,height+.65,.1),Vector3(.09,.65,.09),"657f88")
		elif key=="hatchery":
			part(park,n,Vector3(0,height+.57,-.25),Vector3(.57,.40,.49),"e3d4ab",true)
	if font!=null:
		var sign:=Label3D.new()
		sign.font=font
		sign.font_size=48
		sign.pixel_size=.0046
		sign.outline_size=3
		sign.text=LABELS.get(key,key)
		sign.modulate=Color("fff1cf")
		sign.position=Vector3(0,height+.03,.95)
		n.add_child(sign)
	return n

static func part(park:Node,n:Node3D,p:Vector3,s:Vector3,c:String,round_shape:=false)->MeshInstance3D:
	return park.shape(n,p,s,c,round_shape)
