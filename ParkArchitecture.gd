extends RefCounted
## Third-party building shells and modular/furniture details; simulation is unchanged.
const ART=preload("res://ParkFormalArt.gd")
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
	ART.add(n,"building/floor",Vector3(0,0,0),Vector3(1.94,.06,1.94))
	if key in ["pavilion","education"]:
		ART.add(n,"survival/structure-roof",Vector3(0,.06,0),Vector3(1.92,1.72,1.88))
		ART.add(n,"furniture/bench" if key=="pavilion" else "furniture/bookcaseOpenLow",Vector3(0,.08,.25),Vector3(1.2,.62,.64))
		if key=="education":ART.add(n,"survival/signpost",Vector3(.65,.06,.63),Vector3(.42,1.1,.35))
	else:
		var shell:String=ART.HOUSES.get(key,"building-type-i")
		ART.add(n,"suburban/"+shell,Vector3(0,.06,-.13),Vector3(1.86,1.78,1.57))
		# Visible front approach and actual furniture selected by service role.
		var detail:String={"ticket":"furniture/kitchenBar","food":"furniture/kitchenBar","drink":"furniture/kitchenCoffeeMachine","toilet":"furniture/toilet","restaurant":"furniture/tableRound","souvenir":"furniture/pottedPlant","prep":"survival/box-open","rest":"furniture/bench","maintenance":"survival/workbench","cleaning":"roads/dumpster","lab":"furniture/computerScreen","hatchery":"survival/box-open","vet":"furniture/pottedPlant","visitor":"furniture/pottedPlant"}.get(key,"furniture/pottedPlant")
		ART.add(n,detail,Vector3(.61,.07,.70),Vector3(.47,.56,.42))
		ART.add(n,"building/border",Vector3(0,.065,.78),Vector3(.66,.045,.38))
		if key in ["lab","vet","hatchery"]:ART.add(n,"building/roof-flat-square",Vector3(.38,1.82,-.18),Vector3(.48,.11,.48))
	# Original lettering mounted on a third-party border model; no placeholder building.
	var plaque:MeshInstance3D=ART.add(n,"building/border",Vector3(0,1.33,.74),Vector3(1.48,.30,.11))
	if plaque!=null:
		var material:=StandardMaterial3D.new()
		material.albedo_color=Color(color)
		plaque.material_override=material
	if font!=null:
		var sign:=Label3D.new()
		sign.font=font
		sign.font_size=48
		sign.pixel_size=.0046
		sign.outline_size=4
		sign.text=LABELS.get(key,key)
		sign.modulate=Color("fff1cf")
		sign.position=Vector3(0,1.48,.812)
		n.add_child(sign)
	return n
