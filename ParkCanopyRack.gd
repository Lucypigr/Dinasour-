extends "res://ParkWetlandProps.gd"
## Single cached timber station. The outer ladder remains clear of the basket.
const HEIGHT=1.30
const FOOT=.84
const LIP=.31
const SEAT=-.06

static func install_rack(parent:Node3D):
	var key:="forest/hanging_feeder"
	if not cache.has(key):cache[key]=new().rack_mesh()
	var node:=MeshInstance3D.new()
	node.name="HangingFeeder"
	node.mesh=cache[key]
	parent.add_child(node)

func rack_mesh()->ArrayMesh:
	rng.seed=831
	detail=begin()
	var h:float=HEIGHT
	for s in [-1,1]:
		var z:float=s*.51
		for x in [-.79,.195]:
			var post:=Vector3(x,0,z)
			pole(post,post+Vector3.UP*(h+.87 if x<0 else h-.081),.067,.055,BARK,true)
			drum(post,0,.126,.079,STEEL)
			drum(post,h-.16,.05,.072,TRIM)
			pole(post+Vector3.UP*(h-.52),Vector3(-.29,h-.102,z),.034,.034,PLANK,true)
		block(Vector3(-.294,h-.092,z),Vector3(1.205,.079,.088),BARK)
		pole(Vector3(FOOT-.05,0,z*.69),Vector3(LIP-.045,h-.046,z*.69),.042,.042,BARK,true)
		var arm:=Vector3(-.79,h+.81,z)
		pole(arm,arm+Vector3(.33,0,0),.042,.042,BARK,true)
		pole(arm+Vector3(0,-.26,0),arm+Vector3(.26,0,0),.028,.028,PLANK,true)
		for x in [-.802,-.478]:
			pole(Vector3(x,h+.105,s*.33),Vector3(-.619,h+.81,z),.011,.011,CAP,false,6)
	for j in 9:
		block(Vector3(LIP-(j+.5)*.137,h-.028,0),Vector3(.132,.056,1.14),PLANK.darkened(.16*rng.randf()))
	for j in 8:
		var q:float=(j+.5)/8.
		var p:=Vector3(lerpf(FOOT,LIP,q)-.027,h*q,0)
		pole(p+Vector3.FORWARD*.398,p+Vector3.BACK*.398,.033,.033,PLANK,true)
		for s in [-1,1]:
			var joint:Vector3=p+Vector3.BACK*(s*.35)
			pole(joint+Vector3.FORWARD*.02,joint+Vector3.BACK*.02,.038,.038,CAP,false,8)
	var tray:=Vector3(-.642,h+.013,0)
	block(tray,Vector3(.448,.029,.71),STEEL)
	for s in [-1,1]:
		block(tray+Vector3(s*.21,.016,0),Vector3(.025,.033,.71),TRIM)
		block(tray+Vector3(0,.016,s*.34),Vector3(.448,.033,.025),TRIM)
	detail.index()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.roughness=.82
	detail.set_material(mat)
	return detail.commit()
