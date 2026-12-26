extends RefCounted
## Cedar service modules and existing furniture. Preserve simulation footprints.
const ART=preload("res://ParkFormalArt.gd")
const LABELS={"ticket":"售票","food":"小食","drink":"飲料","toilet":"廁所","restaurant":"餐廳","souvenir":"紀念品","pavilion":"休憩亭","education":"解說站","prep":"備料室","rest":"員工室","maintenance":"維修站","cleaning":"清潔站","lab":"研究室","hatchery":"孵化中心","vet":"獸醫中心","visitor":"遊客中心"}
const ACCENTS={"ticket":"56755d","food":"b4764a","drink":"508b91","toilet":"69878a","restaurant":"885e43","souvenir":"a77a4d","pavilion":"5d774e","education":"6e8b6b","prep":"927447","rest":"507c5e","maintenance":"637d86","cleaning":"7d925f","lab":"507c82","hatchery":"bc9054","vet":"728f84","visitor":"5d805f"}
static var paving:ShaderMaterial
static func draw(park:Node,parent:Node3D,key:String,p:Vector3,foot:Vector3,yaw:float=0.0,font:Font=null)->Node3D:
	var n:=Node3D.new()
	n.name="Architecture_"+key
	n.add_to_group("view_obstacles")
	parent.add_child(n)
	n.position=p
	n.rotation.y=yaw
	n.scale=Vector3(foot.x/2,foot.y,foot.z/2)
	var color:String=ACCENTS.get(key,"62806a")
	if paving==null:paving=ART.terrain_material("pavers")
	var slab:=ART.add(n,"building/floor",Vector3(0,0,0),Vector3(1.94,.06,1.94))
	if slab!=null:slab.material_override=paving
	preload("res://ParkEcoStation.gd").mount(n,key,Color(color))
	# Threshold, floor and service furniture retain the original asset sources.
	ART.add(n,"building/border",Vector3(-.258,.061,.796),Vector3(.45,.022,.338))
	var details={
		"ticket":["furniture/pottedPlant",.68,.694,.23,.37,.226],
		"food":["furniture/kitchenBar",.49,.733,.481,.354,.264],
		"drink":["furniture/kitchenCoffeeMachine",.624,.493,.205,.266,.213],
		"toilet":["furniture/trashcan",.675,.567,.217,.342,.209],
		"restaurant":["furniture/tableRound",.447,.706,.393,.299,.41],
		"souvenir":["furniture/bookcaseOpenLow",.505,.731,.479,.436,.201],
		"pavilion":["furniture/bench",0.,-.162,1.238,.522,.487],
		"education":["furniture/bookcaseOpenLow",0.,.054,1.14,.362,.34],
		"prep":["survival/box-open",.647,.655,.346,.33,.34],
		"rest":["furniture/bench",.412,.685,.694,.348,.336],
		"maintenance":["survival/workbench",.504,.701,.577,.401,.307],
		"cleaning":["roads/dumpster",.578,.597,.453,.36,.303],
		"lab":["furniture/computerScreen",.412,.475,.209,.186,.166],
		"hatchery":["furniture/pottedPlant",.686,.738,.223,.334,.222],
		"vet":["furniture/pottedPlant",.69,.558,.292,.372,.243],
		"visitor":["furniture/bench",.428,.665,.696,.402,.318]}
	var f:Array=details.get(key,details.visitor)
	var level:float=.546 if key=="drink" else .394 if key=="lab" else .071
	ART.add(n,f[0],Vector3(f[1],level,f[2]),Vector3(f[3],f[4],f[5]))
	if font!=null:
		var sign:=Label3D.new()
		sign.font=font
		sign.font_size=48
		sign.shaded=false
		sign.pixel_size=.0044
		sign.outline_size=4
		sign.text=LABELS.get(key,key)
		sign.modulate=Color("fff1cf")
		sign.position=Vector3(0,1.06,.992)
		n.add_child(sign)
	return n
