extends RefCounted
## Each entry is a distinct original low-poly assembly or previously licensed CC0 model.
## All pieces are decoration; businesses remain in ParkGuests/ParkStaff.
const PARTS={
 "wall":["實木牆",8,"wood"],"brick":["磚牆",11,"brick"],"stone":["石牆",12,"stone"],
 "window":["木窗",12,"window"],"door":["門框",10,"door"],"glass":["玻璃窗",15,"glass"],
 "roof":["平屋頂",12,"roof"],"gable":["斜屋頂",15,"gable"],"canopy":["遮陽棚",12,"canopy"],
 "column":["圓柱",8,"column"],"post":["木方柱",6,"post"],"beam":["橫梁",7,"beam"],
 "floor":["木平台",9,"floor"],"tile":["石平台",10,"tile"],"arch":["拱門",14,"arch"],
 "lattice":["木格柵",9,"lattice"],"rail":["欄杆裝飾",8,"rail"],"planter":["花槽",10,"planter"],
 "sign":["標誌牌",8,"sign"],"lamp":["立燈",12,"lamp"],"bench":["長椅裝飾",10,"bench"],
 "statue":["石雕",16,"statue"],"fern":["蕨類植栽",7,"fern"],"palm":["棕櫚",18,"palm"],
 "boulder":["岩石",10,"boulder"],"cliff":["岩壁裝飾",16,"cliff"],"pond":["裝飾池",14,"pond"],
 "stream":["裝飾溪流",12,"stream"],"waterfall":["裝飾瀑布",22,"waterfall"],"bush":["灌木",7,"bush"],
 "oak":["闊葉樹",15,"oak"],"flowers":["花草",6,"flowers"]
}
const ART=preload("res://ParkFormalArt.gd")
const MODEL={"planter":"planter","sign":"sign","lamp":"lamp","bench":"seat","statue":"statue","fern":"fern","palm":"palm","boulder":"boulder","cliff":"cave","bush":"bush","oak":"oak","flowers":"flowers"}
const WOOD="9d704b"
const DARK="694b37"
const STONE="a5ada6"
static var materials:Dictionary={}
static var meshes:Dictionary={}
static func valid_row(row:Variant)->bool:
 return row is Dictionary and row.get("kind") is String and PARTS.has(row.kind) and row.get("turn") is int and row.turn in range(24) and row.get("scale") is float and row.scale in [.75,1.0,1.25] and row.get("lift") is int and row.lift in range(9)
static func box(n:Node3D,p:Vector3,s:Vector3,color:String,angle:=0.0):
 var key:Vector3=s
 if not meshes.has(key):
  var m:=BoxMesh.new();m.size=s;meshes[key]=m
 if not materials.has(color):
  var mat:=StandardMaterial3D.new();mat.albedo_color=Color(color)
  if mat.albedo_color.a<1:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  materials[color]=mat
 var v:=MeshInstance3D.new();v.mesh=meshes[key];v.material_override=materials[color];n.add_child(v);v.position=p;v.rotation.z=angle
static func build(n:Node3D,kind:String):
 if MODEL.has(kind):
  var row:Array=ART.PROPS[MODEL[kind]]
  ART.add(n,row[0],Vector3.ZERO,row[1]*.75);return
 match kind:
  "wall","brick","stone":
   var color:String=WOOD if kind=="wall" else "aa715e" if kind=="brick" else STONE
   box(n,Vector3(0,.79,0),Vector3(1.35,1.58,.16),color)
   for i in range(1,4):box(n,Vector3(0,i*.39,.09),Vector3(1.35,.025,.025),DARK if kind=="wall" else "d5cbbc")
  "window","door","arch","glass":
   for x in [-.59,.59]:box(n,Vector3(x,.84,0),Vector3(.15,1.68,.16),WOOD)
   box(n,Vector3(0,1.60,0),Vector3(1.35,.16,.16),WOOD)
   if kind in ["window","glass"]:
    box(n,Vector3(0,.84,0),Vector3(1.02,1.35,.07),"79bacd88")
    box(n,Vector3(0,.17,0),Vector3(1.35,.15,.16),WOOD)
    if kind=="window":box(n,Vector3(0,.85,0),Vector3(.08,1.35,.13),WOOD)
   elif kind=="arch":
    for x in [-1,1]:box(n,Vector3(x*.35,1.35,0),Vector3(.62,.15,.18),WOOD,-x*.6)
  "roof","canopy","floor","tile":
   var h:=1.70 if kind in ["roof","canopy"] else .08
   box(n,Vector3(0,h,0),Vector3(1.35,.16,1.35),"6a705a" if kind=="roof" else "d0ae78" if kind=="canopy" else WOOD if kind=="floor" else STONE)
   if kind=="canopy":
    for x in [-.57,.57]:
     for z in [-.57,.57]:box(n,Vector3(x,.8,z),Vector3(.09,1.6,.09),DARK)
  "gable":
   for i in [-1,1]:box(n,Vector3(i*.35,1.81,0),Vector3(.82,.12,1.35),"976651",-i*.44)
  "column","post":
   if kind=="column":ART.add(n,"building/column-wide",Vector3.ZERO,Vector3(.38,1.75,.38))
   else:box(n,Vector3(0,.84,0),Vector3(.23,1.68,.23),WOOD)
  "beam":box(n,Vector3(0,1.65,0),Vector3(1.35,.19,.19),DARK)
  "lattice","rail":
   for i in range(-3,4):box(n,Vector3(i*.19,.72,0),Vector3(.085,1.44 if kind=="lattice" else .86,.085),WOOD)
   for y in [.26,.95,1.4] if kind=="lattice" else [.3,.96]:box(n,Vector3(0,y,0),Vector3(1.35,.08,.12),DARK)
  "pond","stream","waterfall":
   box(n,Vector3(0,.05,0),Vector3(1.38,.10,1.35 if kind=="pond" else .68),"637e83")
   box(n,Vector3(0,.12,0),Vector3(1.28,.045,1.24 if kind=="pond" else .58),"55b8cf")
   if kind=="waterfall":
    box(n,Vector3(0,.66,-.42),Vector3(1.28,1.32,.45),STONE)
    box(n,Vector3(0,.72,-.15),Vector3(.94,1.25,.10),"8dd6e3")
