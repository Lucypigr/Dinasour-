extends RefCounted
## Local forward -Z. Profiles are ordered from the sole towards the head.
## A shared vertex-painted mesh for each garment and articulated section.
static var library:Dictionary={}
static var from_bake:=false
static var baking:=false
const CATALOG="res://art/wardrobe.res"

static func prepare():
	if baking or not library.is_empty():return
	if ResourceLoader.exists(CATALOG):
		var catalog:Resource=load(CATALOG)
		if catalog!=null and catalog.has_meta("pieces"):
			library=catalog.get_meta("pieces").duplicate()
			from_bake=true

static var cloth:StandardMaterial3D
const SHIRTS=["984f3a","29796c","709350","d89b39","4c6b96","805b84","c89336","e0ede7","4c8a77","436fa3"]
const HAIR=["342521","382a24","554133","31241f","211f21","795440","352920","4f342a","332622","392821"]
const SKIN=["b87652","e1ab7b","92553c","ca835b","d89b73","a66243","c18458","d49572","90573e","e6af82"]
const INK="253637"
const SEAM="e2c893"
const HIP=.901
const DECK=.0825
const ANKLE=.108
const SHOULDER=1.375
const THIGH=.403
const SHIN=.397
var st:SurfaceTool
var shade:Color
var limb:=0.
var origin:=Vector3.ZERO

func begin(offset:Vector3):
	origin=offset
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if cloth==null:
		cloth=StandardMaterial3D.new()
		cloth.vertex_color_use_as_albedo=true
		cloth.vertex_color_is_srgb=true
		cloth.roughness=.91
	st.set_material(cloth)

func finish()->ArrayMesh:
	st.index()
	return st.commit()

# Ring = elevation, transverse and sagittal radii, optional sagittal offset.
func profile(p:Vector3,rings:Array,color:String,n:=10,power:=1.,rot:=Basis.IDENTITY):
	shade=Color(color)
	var prev:=PackedVector3Array()
	var normals:=PackedVector3Array()
	for k in rings.size():
		var ring:Array=rings[k]
		var low:Array=rings[maxi(0,k-1)]
		var high:Array=rings[mini(rings.size()-1,k+1)]
		var dy:float=high[0]-low[0]
		var row:=PackedVector3Array()
		var ns:=PackedVector3Array()
		for j in n:
			var a:=TAU*(j+.5)/n
			var x:=cos(a)
			var z:=sin(a)
			row.append(p-origin+rot*Vector3(signf(x)*pow(absf(x),power)*ring[1],ring[0],signf(z)*pow(absf(z),power)*ring[2]+(ring[3] if ring.size()>3 else 0.)))
			var slope:float=((high[1]-low[1])*x*x+(high[2]-low[2])*z*z)/maxf(.0001,dy)
			ns.append(rot*Vector3(signf(x)*pow(absf(x),2.-power)*ring[2]/maxf(.0001,ring[1]),-slope,signf(z)*pow(absf(z),2.-power)).normalized())
		if k>0:
			for j in n:
				var m:=(j+1)%n
				vertex(prev[j],normals[j])
				vertex(prev[m],normals[m])
				vertex(row[j],ns[j])
				vertex(row[j],ns[j])
				vertex(prev[m],normals[m])
				vertex(row[m],ns[m])
		prev=row
		normals=ns

func vertex(v:Vector3,normal:Vector3):
	st.set_uv2(Vector2(limb,0.))
	st.set_color(shade)
	st.set_normal(normal)
	st.add_vertex(v)

func band(p:Vector3,x:float,h:float,z:float,color:String,power:=.75,n:=10,rot:=Basis.IDENTITY):
	profile(p,[[-h,.0001,.0001],[-h,x*.89,z*.89],[-h*.8,x,z],[h*.8,x,z],[h,x*.89,z*.89],[h,.0001,.0001]],color,n,power,rot)

func line(a:Vector3,b:Vector3,r:float,color:String):
	band((a+b)*.5,r,a.distance_to(b)*.5,r,color,1.,6,Basis(Quaternion(Vector3.UP,(b-a).normalized())))

func jacket(t:int):
	var shirt:String=SHIRTS[t]
	var pants:String="364647" if t!=7 else "507c79"
	var skin:String=SKIN[t]
	profile(Vector3.ZERO,[[.77,.065,.07],[.805,.16,.105],[.87,.173,.121],[.962,.15,.107],[.97,.02,.03]],pants)
	profile(Vector3.ZERO,[[.901,.15,.11],[.919,.177,.127],[.954,.17,.124],[1.,.158,.108],[1.072,.164,.115],[1.24,.19,.124,-.009],[1.304,.205,.12],[1.375,.214,.099],[1.417,.149,.085],[1.446,.072,.068]],shirt,14,.83)
	band(Vector3(0,.941,0),.179,.017,.13,INK)
	band(Vector3(0,.942,-.132),.038,.021,.007,"b99a62",.34,8)
	band(Vector3(0,1.45,0),.058,.078,.064,skin)
	band(Vector3(0,1.434,0),.084,.022,.078,INK if t==6 else shirt)
	if t>=6:
		line(Vector3(0,1.42,-.084),Vector3(0,1.28,-.137),.006,INK)
		line(Vector3(0,1.28,-.137),Vector3(0,.966,-.12),.005,INK)
		for sign_x in [-1.,1.]:
			var x:float=sign_x*.093
			band(Vector3(x,1.235,-.116),.063,.052,.009,shirt,.38,8)
			band(Vector3(x,1.28,-.128),.064,.015,.006,"c4aa77" if t==6 else "acc7bc",.33,8)
		band(Vector3(.091,1.242,-.131),.034,.02,.005,"f7f4de",.3,8)
		band(Vector3(.091,1.246,-.137),.022,.004,.002,INK,.3,8)
		if t==7:
			for side in [-1.,1.]:
				line(Vector3(.07*side,1.448,-.068),Vector3(.053*side,1.27,-.145),.008,"276260")
				line(Vector3(.053*side,1.27,-.145),Vector3(0,1.217,-.15),.009,INK)
			band(Vector3(0,1.2,-.151),.022,.022,.016,"99acad")
		if t==8 or t==9:
			for y in [1.056,1.089]:band(Vector3(0,y,0),.171,.009,.12,"e1d48c")
	else:
		if t in [0,2,3,5]:
			band(Vector3(0,1.18,.164),.158,.205,.112,INK,.63)
			band(Vector3(0,1.114,.246),.141,.087,.054,shirt,.53)
			band(Vector3(0,1.167,.296),.122,.005,.005,SEAM)
			for s in [-1.,1.]:
				var x:float=s*.128
				line(Vector3(x,1.39,.147),Vector3(x,1.421,-.041),.023,INK)
				line(Vector3(x,1.421,-.041),Vector3(x,1.298,-.115),.022,INK)
				line(Vector3(x,1.298,-.115),Vector3(s*.171,1.054,0),.02,INK)
		elif t==4:
			for s in [-1.,1.]:line(Vector3(s*.08,1.424,-.056),Vector3(s*.102,1.18,-.181),.009,INK)
		else:
			for y in [1.14,1.175,1.21]:band(Vector3(0,y,-.005),.193,.009,.127,"eed2a0",.83,14)

func face(t:int):
	var skin:String=SKIN[t]
	var hair:String=HAIR[t]
	var center:=Vector3(0,1.59,-.013)
	profile(center,[[-.127,.015,.022,-.052],[-.119,.048,.049,-.04],[-.083,.075,.077,-.024],[-.023,.092,.097,-.007],[.004,.094,.101],[.041,.096,.106],[.092,.087,.094],[.126,.064,.074],[.148,.013,.016]],skin,16,.9)
	for s in [-1.,1.]:
		var e:float=s*.039
		band(center+Vector3(s*.093,-.021,.002),.014,.028,.02,skin,1.,6)
		band(center+Vector3(e,-.019,-.102),.009,.009,.005,"352928",1.,6)
		line(center+Vector3(e*.61,-.002,-.105),center+Vector3(e*1.45,.001,-.093),.0044,hair)
		if t in [4,5,7]:
			band(center+Vector3(e,-.018,-.105),.033,.021,.007,"493833",.74,10)
			band(center+Vector3(e,-.018,-.11),.028,.016,.005,"6c7e7d",.74,10)
			line(center+Vector3(s*.066,-.015,-.102),center+Vector3(s*.096,-.001,.01),.004,INK)
			line(center+Vector3(-.009,-.016,-.108),center+Vector3(.009,-.016,-.108),.004,INK)
	profile(center+Vector3(0,-.043,-.104),[[-.01,.007,.003],[-.004,.014,.014],[.003,.011,.015],[.034,.005,.002]],skin,7)
	line(center+Vector3(-.019,-.074,-.102),center+Vector3(.019,-.074,-.102),.0037,"8c5341")
	profile(center,[[.037,.099,.109],[.064,.106,.115],[.107,.094,.1],[.145,.067,.072],[.157,.001,.001]],hair,14)
	band(center+Vector3(0,.031,.058),.096,.103,.066,hair,.97)
	if t in [1,5,7,8]:
		band(center+Vector3(0,.036,.131),.061,.062,.072,hair,1.)
		if t!=7:band(center+Vector3(0,-.058,.144),.046,.118,.044,hair)
	if t in [0,3,6,8,9]:
		var cap:String=["a34a36","","","e3bc7c","","","48634c","","35776c","f0ae35"][t]
		profile(center,[[.051,.106,.12],[.08,.111,.124],[.146,.093,.11],[.163,.075,.086],[.165,.001,.001]],cap,14)
		if t==6 or t==3:
			band(center+Vector3.UP*.06,.175,.009,.187,cap,1.,16)
			band(center+Vector3.UP*.085,.111,.014,.126,"76513a")
		else:band(center+Vector3(0,.056,-.106),.096,.008,.082,cap)
	else:
		band(center+Vector3(.042,.061,-.084),.067,.038,.039,hair,1.,10,Basis(Vector3.BACK,-.41))

func lower(t:int,x:float,part:String):
	var pants:="364647" if t!=7 else "507c79"
	if part.begins_with("Knee"):
		var knee:=Vector3(x,HIP-THIGH,0)
		profile(knee,[[-.351,.049,.059],[-.326,.059,.067],[-.27,.053,.06],[-.149,.067,.075,.012],[-.092,.068,.074,.01],[-.035,.064,.067],[0,.064,.066],[.044,.041,.052],[.049,.001,.001]],pants,9)
		return
	if part.begins_with("Foot"):
		var foot:=Vector3(x,.018,-.051)
		band(foot,.068,.018,.137,INK,.64,10)
		profile(foot,[[.012,.069,.136],[.059,.065,.131],[.081,.059,.09,.035],[.129,.056,.062,.05],[.141,.049,.06,.052]],"79523b" if t>=6 else "ebe0c3",10,.65)
		for i in 3:
			band(Vector3(x,.111-.01*i,-.064-.018*i),.048,.003,.005,SEAM if t>=6 else INK,.52,6)
		return
	profile(Vector3(x,HIP,0),[[-THIGH-.045,.01,.01],[-THIGH-.02,.057,.066],[-THIGH+.03,.067,.074],[-.224,.076,.087],[-.064,.089,.104],[.001,.085,.099],[.05,.066,.064],[.061,.001,.001]],pants,10)
	if t>=6:band(Vector3(x*1.81,.697,.006),.018,.065,.056,"475652",.44,8)

func sleeve(t:int,x:float,forearm:bool):
	var point:=Vector3(x,SHOULDER,0)
	var skin:String=SKIN[t]
	var shirt:String=SHIRTS[t]
	if forearm:
		profile(point,[[-.575,.024,.029],[-.531,.031,.037],[-.383,.046,.051],[-.319,.043,.043],[-.279,.03,.028],[-.276,.001,.001]],skin,8)
		band(point+Vector3(0,-.594,-.006),.032,.064,.048,skin,.82,8)
		if x<0:band(point+Vector3(0,-.519,0),.034,.015,.041,INK)
		return
	profile(point,[[-.34,.023,.024],[-.32,.043,.046],[-.16,.049,.062],[-.12,.039,.046]],skin,8)
	profile(point,[[-.199,.041,.052],[-.197,.065,.072],[-.029,.07,.083],[.023,.054,.065],[.044,.022,.024],[.045,.001,.001]],shirt,10)
	band(point+Vector3.DOWN*.184,.066,.009,.075,SEAM if t>=6 else shirt)

func gear(t:int):
	var at:=origin
	match t:
		4:
			band(at,.109,.067,.038,INK,.36,8)
			band(at+Vector3.UP*.069,.044,.017,.031,"4b5658",.5,8)
			var axis:=Basis(Vector3.RIGHT,PI/2)
			band(at+Vector3.FORWARD*.066,.053,.054,.053,"151f21",1.,12,axis)
			band(at+Vector3.FORWARD*.119,.048,.005,.048,"7ab3bc",1.,12,axis)
		6:
			profile(at,[[ -.322,.001,.001],[-.32,.098,.098],[-.091,.13,.13],[-.088,.119,.119],[-.277,.085,.085]],"795338",12)
			for i in [-1.,1.]:line(at+Vector3(i*.122,-.11,0),at,.009,"a1aca9")
		7,9:
			band(at+Vector3.DOWN*.16,.08,.118,.17,"3d7168" if t==7 else "b46433",.32,8)
			band(at+Vector3.DOWN*.121,.084,.01,.174,INK,.32,8)
			for i in [-1.,1.]:line(at+Vector3(0,0,.065*i),at+Vector3(0,-.063,.065*i),.009,INK)
			line(at+Vector3.BACK*.07,at+Vector3.FORWARD*.07,.011,INK)
			if t==7:
				var side:=at+Vector3(.082,-.203,0)
				band(side,.006,.042,.013,"ecead3")
				band(side,.006,.013,.042,"ecead3")
		8:
			line(at+Vector3.UP*.51,at+Vector3.DOWN*.687,.015,"ba9b68")
			band(at+Vector3.DOWN*.685,.042,.022,.153,"95673f")
			for i in range(-4,5):
				band(at+Vector3(0,-.729,.033*i),.039,.035,.018,"d2b068",.61,6)

func build(t:int,part:String,offset:Vector3)->ArrayMesh:
	begin(offset)
	match part:
		"Body":
			jacket(t)
			face(t)
		"ArmL","ArmR","ForeL","ForeR":sleeve(t,offset.x,part.begins_with("Fore"))
		"LegL","LegR","KneeL","KneeR","FootL","FootR":lower(t,offset.x,part)
		"Tool","GuestCamera":gear(t)
	return finish()

static func section(parent:Node3D,t:int,part:String,offset:Vector3,pivot:=Vector3.ZERO)->MeshInstance3D:
	var key:=str(t)+part
	if not library.has(key):library[key]=new().build(t,part,offset)
	var node:=MeshInstance3D.new()
	node.name=part
	node.mesh=library[key]
	node.position=offset-pivot
	parent.add_child(node)
	return node

static func dress(node:Node3D,t:int):
	prepare()
	if node.get_meta("profile",-1)==t:
		step(node,0.,false)
		return
	for part in node.get_children():
		if part.has_meta("costume") or part.name=="CrowdLOD":part.free()
	node.set_meta("profile",t)
	node.set_meta("crowd_far",false)
	section(node,t,"Body",Vector3.ZERO).set_meta("costume",true)
	for side in ["L","R"]:
		var sign_x:float=-1 if side=="L" else 1
		var hip:=Vector3(sign_x*.09,HIP,0)
		var shoulder:=Vector3(sign_x*.226,SHOULDER,0)
		var leg:=section(node,t,"Leg"+side,hip)
		leg.set_meta("costume",true)
		var knee:=section(leg,t,"Knee"+side,hip+Vector3.DOWN*THIGH,hip)
		var foot:=section(knee,t,"Foot"+side,Vector3(hip.x,ANKLE,0),hip+Vector3.DOWN*THIGH)
		foot.position=Vector3.DOWN*SHIN
		var arm:=section(node,t,"Arm"+side,shoulder)
		arm.set_meta("costume",true)
		section(arm,t,"Fore"+side,shoulder+Vector3.DOWN*.31,shoulder)
		arm.rotation.z=.115*sign_x
	if t>=6:section(node,t,"Tool",Vector3(.354,.79,-.044)).set_meta("costume",true)
	if t==4:section(node,t,"GuestCamera",Vector3(0,1.164,-.184)).set_meta("costume",true)
	step(node,0.,false)

static func step(node:Node3D,phase:float,moving:bool,floor_height:=DECK):
	if node.get_meta("crowd_far",false):
		var proxy_node:MeshInstance3D=node.get_node("CrowdLOD")
		proxy_node.position.y=floor_height/node.scale.y
		var stride:=Vector2(cos(phase)*.291,sin(phase)*.111) if moving else Vector2.ZERO
		proxy_node.material_override.set_shader_parameter("stride",stride)
		return
	if node.get_meta("working",false):
		node.set_meta("working",false)
		node.get_node("Body").rotation.x=0.
		node.get_node("Body").position.z=0.
		node.get_node("Tool").rotation=Vector3.ZERO
		node.get_node("Tool").position=Vector3(.354,.79,-.044)
		for side in ["L","R"]:node.get_node("Arm"+side).position.z=0.
	var carrying:bool=node.get_meta("profile",0)>=6
	var deck:=floor_height/node.scale.y
	# The root remains the simulation point, including at child scale.
	node.get_node("Body").position.y=deck
	for side in ["L","R"]:
		var cycle:=fposmod(phase+(PI if side=="R" else 0.),TAU)/TAU
		var leg:Node3D=node.get_node("Leg"+side)
		var arm:Node3D=node.get_node("Arm"+side)
		var holding:bool=carrying and side=="R"
		var fore:Node3D=arm.get_child(0)
		var knee:Node3D=leg.get_child(0)
		var offset:=0.
		var lift:=0.
		if moving:
			if cycle<.5:offset=.305-1.22*cycle
			else:
				var u:float=cycle*2.-1.
				offset=lerpf(-.305,.305,smoothstep(0.,1.,u))
				lift=sin(u*PI)*.128
		var height:=sqrt(.793*.793-offset*offset)
		var drop:=height-lift
		var flex:=acos(clampf((drop*drop+offset*offset-THIGH*THIGH-SHIN*SHIN)/(2.*THIGH*SHIN),-1,1))
		leg.position.y=deck+height+ANKLE
		leg.rotation.x=atan2(offset,drop)+atan2(SHIN*sin(flex),THIGH+SHIN*cos(flex))
		knee.rotation.x=-flex
		knee.get_child(0).rotation.x=flex-leg.rotation.x
		arm.position.y=deck+SHOULDER
		arm.rotation.x=.035 if holding else -.95*offset
		arm.rotation.z=(.211 if holding else .115)*(1 if side=="R" else -1)
		fore.rotation.x=.085 if holding else .245+maxf(0,-offset)*.6
	if carrying:node.get_node("Tool").position.y=deck+.79
	if node.has_node("GuestCamera"):node.get_node("GuestCamera").position=Vector3(0,deck+1.164,-.184)

# Hips descend as both knees flex. Pivot the torso about the hips and
# carry the implement at the end of the forearm instead of spinning it in place.
static func work(node:Node3D,kind:String,time:float,weight:=1.):
	var crouch:=kind in ["vet","repair","clean","litter","filter","nursery"]
	var pulse:=.5+.5*sin(time*(3.2 if kind=="vet" else 5.))
	var strength:=clampf(weight,0.,1.)
	var bend:float=(.86 if crouch else .32)*strength
	var deck:=DECK/node.scale.y
	var lower:float=(THIGH+SHIN)*(1.-cos(bend))
	var lean:float=(.28+.12*pulse if crouch else .14)*strength
	step(node,0.,false)
	node.set_meta("working",true)
	var body:Node3D=node.get_node("Body")
	body.rotation.x=-lean
	body.position=Vector3(0,deck-lower+HIP*(1.-cos(lean)),HIP*sin(lean))
	for side in ["L","R"]:
		var leg:Node3D=node.get_node("Leg"+side)
		leg.position.y=deck+HIP-lower
		leg.rotation.x=bend
		leg.get_child(0).rotation.x=-2.*bend
		leg.get_child(0).get_child(0).rotation.x=bend
		var arm:Node3D=node.get_node("Arm"+side)
		arm.position.y=deck+HIP-lower+(SHOULDER-HIP)*cos(lean)
		arm.position.z=-(SHOULDER-HIP)*sin(lean)
		var swing:=pulse if side=="R" else 1.-pulse
		arm.rotation.x=(.24+.65*swing)*strength
		arm.get_child(0).rotation.x=.16+.42*strength
		if side=="R":
			var tool:Node3D=node.get_node("Tool")
			tool.position=arm.transform*arm.get_child(0).transform*Vector3.DOWN*.284
			tool.rotation.x=(.22 if crouch else .95)*swing*strength

# Distant proxy is generated in its neutral pose. Avoid freezing a raised knee
# or a camera gesture in the cache when the first visitor leaves the near field.
static func proxy(t:int)->ArrayMesh:
	var key:="distant"+str(t)
	if not library.has(key):
		var artist:=new()
		library[key]=artist.overview(t)
	return library[key]

func overview(t:int)->ArrayMesh:
	begin(Vector3.ZERO)
	var shirt:String=SHIRTS[t]
	var skin:String=SKIN[t]
	profile(Vector3.ZERO,[[.85,.14,.11],[.94,.175,.13],[1.04,.16,.118],[1.36,.224,.12],[1.45,.07,.07],[1.45,.001,.001]],shirt,8)
	band(Vector3(0,1.585,-.016),.099,.128,.113,skin,.9,7)
	band(Vector3(0,1.693,0),.112,.07,.126,"45634f" if t==6 else SHIRTS[t] if t in [0,3,8] else "f0ae35" if t==9 else HAIR[t],.8,8)
	if t in [3,6]:band(Vector3(0,1.66,0),.168,.014,.18,"d4b071",1.,8)
	for side in [-1.,1.]:
		limb=side
		band(Vector3(.09*side,.48,0),.083,.414,.086,"364647",.8,6)
		band(Vector3(.09*side,.052,-.042),.076,.052,.132,INK,.7,6)
		limb=0. if t>=6 and side>0 else side*2.
		line(Vector3(.22*side,1.347,0),Vector3(.26*side,1.09,0),.076,shirt)
		line(Vector3(.26*side,1.102,0),Vector3(.298*side,.776,-.04),.05,skin)
	limb=0.
	if t in [0,2,3,5]:band(Vector3(0,1.189,.165),.16,.211,.132,INK,.64,6)
	if t==4:band(Vector3(0,1.161,-.17),.116,.079,.067,INK,.4,6)
	if t==8:line(Vector3(.34,.092,0),Vector3(.34,1.31,0),.025,"a78152")
	elif t>=6:band(Vector3(.34,.602,-.044),.098,.126,.138,"997145" if t==6 else "44786f" if t==7 else "b46433",.56,6)
	return finish()
