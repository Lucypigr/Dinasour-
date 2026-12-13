extends RefCounted
## Game-balanced profiles, not demographic forecasts. Six bounded itineraries.
const TYPES=["恐龍迷","動物迷","休閒客","親子遊客","攝影遊客","教育遊客"]
const PROFILES=[
	{"budget":9,"stay":90.0,"view":1.4,"service":.85,"education":.8,"souvenir":1.65,"scenery":.65,"comfort":.85,"decay":[.9,1.0,.9,.9]},
	{"budget":5,"stay":86.0,"view":1.45,"service":.9,"education":1.25,"souvenir":.9,"scenery":.85,"comfort":.9,"decay":[.95,1.,1.,.9]},
	{"budget":0,"stay":66.0,"view":.8,"service":1.35,"education":.65,"souvenir":.8,"scenery":1.5,"comfort":1.3,"decay":[1.2,1.1,1.,1.1]},
	{"budget":4,"stay":75.0,"view":1.1,"service":1.5,"education":1.1,"souvenir":1.2,"scenery":1.0,"comfort":1.5,"decay":[1.2,1.2,1.3,1.3]},
	{"budget":14,"stay":98.0,"view":1.65,"service":.75,"education":.65,"souvenir":1.1,"scenery":1.6,"comfort":.75,"decay":[.8,1.,.85,.85]},
	{"budget":7,"stay":92.0,"view":1.05,"service":.9,"education":2.5,"souvenir":.8,"scenery":1.0,"comfort":1.0,"decay":[1.,.95,.95,1.]}
]
const SCORE_NAMES=["動物觀賞品質","動物福利","園區景觀","餐飲及公共服務","清潔與舒適度","教育與保育價值"]
const WEIGHTS=[.24,.23,.13,.16,.14,.10]
const OBSTACLES={"indoor":1.0,"cave":.85,"rock_big":.75,"rock_cluster":.55,"shelter":.45,"canopy":.28,"tree":.25,"pine":.25,"oak":.35,"bamboo":.4,"palm":.2}
const SPECIES=preload("res://ParkSpecies.gd")
static func type_of(g:Dictionary)->int:
	return clampi(int(g.get("type",posmod(g.get("id",0),6))),0,5)
static func profile(g:Dictionary)->Dictionary:
	return PROFILES[type_of(g)]
static func lesson(key:String)->String:
	if not SPECIES.DATA.has(key): return "尚未指定物種"
	var data:Dictionary=SPECIES.DATA[key]
	var eco:=SPECIES.ecology(key)
	return "%s｜%s｜%s｜%s｜%s"%[data.name,"史前生態（遊戲推測）" if key in preload("res://ParkSpecies.gd").DINOS else "現生生態",preload("res://ParkSpecies.gd").diet_label(key),"群居" if eco.group else "獨居","適合地表 "+"/".join(eco.biomes.map(func(b):return {"grass":"草地","jungle":"雨林","desert":"乾旱","alpine":"高地"}.get(b,b)))]
static func overall(values:Array)->float:
	var score:=0.0
	for i in mini(values.size(),6): score+=clampf(float(values[i]),0,100)*WEIGHTS[i]
	return score
