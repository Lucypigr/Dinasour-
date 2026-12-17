extends RefCounted
## Phase 21 data: legacy defaults keep original prices and safety.
const ROADS={"legacy":["原步道",4,"d5c1a0",0],"gravel":["碎石",5,"b3aa91",1],"boardwalk":["木板",8,"a67c4f",1],"pavers":["石磚",9,"a3a7a2",1],"concrete":["混凝土",10,"c3c8c4",1],"staff":["員工道路",6,"697e75",1]}
# Label, cost, height, security, transparency, daily upkeep per ten segments.
const FENCES={"legacy":["原圍欄",6,1.0,100,.7,0],"wood":["木製",8,1.15,35,.45,1],"mesh":["金屬網",12,1.55,60,.85,2],"steel":["強化鋼",22,2.1,100,.6,3],"glass":["玻璃",20,1.8,75,.95,3],"wall":["混凝土牆",18,2.2,100,.0,2]}
const THEMES={"forest":"自然森林","modern":"現代生態","prehistoric":"史前探險"}
const PALETTES={"forest":["775a3d","52704c","d4ba8a"],"modern":["637a83","b2c9bf","e0e6d9"],"prehistoric":["9a6541","a88b4e","e1b773"]}
const CLIMATE=["climate_heater","climate_cooler","rain_shelter","climate_rest","climate_lamp"]
const PROPS={
"climate_heater":["棲地加熱器",56,"thermal"],"climate_cooler":["棲地降溫器",62,"thermal"],"rain_shelter":["防雨棚",38,"shelter"],"climate_rest":["保暖休息屋",52,"shelter"],"climate_lamp":["園區照明",25,"decor"],
"rope_high":["高架繩索", 36, "arboreal"],
"tree_bridge":["樹間吊橋", 46, "arboreal"],
"climb_tower":["複合攀爬塔", 58, "arboreal"],
"hanging_feeder":["吊掛式餵食器", 42, "arboreal"],
"primate_nest":["靈長類休息巢", 35, "arboreal"],
"puzzle_feeder":["益智餵食箱", 29, "feeder"],
"cool_zone":["冷卻休息區", 44, "thermal"],
"warm_zone":["保暖休息區", 44, "thermal"],

"wallow":["浸水池",45,"bath"],
"eucalyptus":["桉樹",35,"arboreal"],"climb_trunk":["攀爬樹幹",26,"arboreal"],"arboreal_frame":["木製攀爬架",38,"arboreal"],"high_platform":["高架休息平台",42,"arboreal"],"leaf_rack":["樹棲餵食架",40,"arboreal"],
"ball":["玩具球",18,"ball"],"log":["氣味木",22,"log"],"feeder":["枝葉架",25,"feeder"],
"tree":["樹木",14,"tree"],"rock":["岩石",10,"rock"],"pond":["水景",30,"pond"],"shelter":["遮蔭棚",28,"shelter"],
"grass_tuft":["草叢",5,"tree"],"bush":["灌木",9,"tree"],"flowers":["野花",8,"tree"],"oak":["闊葉樹",20,"tree"],"pine":["針葉樹",20,"tree"],"palm":["棕櫚樹",23,"tree"],"bamboo":["竹林",18,"tree"],"fern":["蕨類",9,"tree"],"cactus":["仙人掌",12,"tree"],"reeds":["蘆葦",8,"tree"],
"pebbles":["石塊",6,"rock"],"boulder":["巨石",19,"rock"],"pillar":["岩柱",18,"rock"],"rockery":["岩石群",24,"rock"],"cave":["岩洞裝飾",38,"shelter"],
"lily_pool":["睡蓮池",36,"pond"],"spring":["自然泉景",40,"pond"],"fountain":["噴泉",45,"pond"],
"seat":["裝飾長椅",12,"decor"],"lamp":["路燈",15,"decor"],"planter":["花圃",16,"tree"],"sign":["導覽牌",12,"decor"],"flag":["旗幟",10,"decor"],"statue":["雕塑",28,"decor"],"arch":["入口拱門",30,"decor"],"lantern":["庭園燈",14,"decor"],"urn":["花瓶",10,"decor"],
"fallen_tree":["倒木",24,"log"],"climber":["攀爬架",34,"log"],"stumps":["木樁",16,"log"],"canopy":["遮蔭設施",32,"shelter"],"indoor":["室內遮蔽",50,"shelter"],"puzzle":["益智箱",28,"ball"],"meat_rack":["肉食豐容架",32,"feeder"],"hanging":["吊掛玩具",26,"ball"],"scratch":["磨蹭柱",18,"log"],"nest":["巢台",24,"shelter"],"sandpit":["沙坑",18,"ball"],"tunnel":["穿越隧道",30,"log"]}
const PAGES=[["grass","jungle","desert","alpine","mud","snow","leaf"],["ball","log","feeder"],["tree","rock","pond","shelter"],[],["grass_tuft","bush","flowers","oak","pine","palm","bamboo","fern","cactus","reeds"],["pebbles","boulder","pillar","rockery","cave"],["lily_pool","spring","fountain"],["seat","lamp","planter","sign","flag","statue","arch","lantern","urn"],["fallen_tree","climber","stumps","canopy","indoor","puzzle","meat_rack","hanging","scratch","nest","sandpit","tunnel","wallow","eucalyptus","climb_trunk","arboreal_frame","high_platform","leaf_rack","rope_high","tree_bridge","climb_tower","hanging_feeder","primate_nest","puzzle_feeder","cool_zone","warm_zone"]]
static func group(kind:String)->String:
	return PROPS.get(kind,["",0,"decor"])[2]
static func public_prop(kind:String)->bool:
	return kind=="climate_lamp" or kind in PAGES[2] or kind in PAGES[4] or kind in PAGES[5] or kind in PAGES[6] or kind in PAGES[7]
static func theme(value:Variant)->String:
	return str(value) if THEMES.has(value) else "forest"
