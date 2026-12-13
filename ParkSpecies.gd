extends RefCounted
# Gameplay-adjusted space, lifespan and prices; not zoological minimum standards.
const DATA := {
"hippo":{"name":"河馬","adult":5.0,"elder":32.0,"lifespan":45.0,"gestation":85.0,"incubation":40.0,"mode":"live","area":60.0,"space":76.0,"social":2,"diet":"plant","price":160,"speed":1.0,"length":3.6,"rate":.86,"water_rate":1.25,"upkeep":3,"appeal":1.3},
"capybara":{"name":"水豚","adult":1.5,"elder":9.0,"lifespan":12.0,"gestation":45.0,"incubation":40.0,"mode":"live","area":24.0,"space":32.0,"social":2,"diet":"plant","price":45,"speed":1.2,"length":1.5,"rate":0.52},
"wolf":{"name":"灰狼","adult":2.0,"elder":10.0,"lifespan":14.0,"gestation":55.0,"incubation":40.0,"mode":"live","area":32.0,"space":40.0,"social":2,"diet":"meat","price":75,"speed":1.8,"length":1.9,"rate":0.65},
"deer":{"name":"鹿","adult":2.0,"elder":12.0,"lifespan":18.0,"gestation":65.0,"incubation":40.0,"mode":"live","area":28.0,"space":36.0,"social":2,"diet":"plant","price":55,"speed":1.8,"length":2.1,"rate":0.54},
"fox":{"name":"赤狐","adult":1.0,"elder":7.0,"lifespan":11.0,"gestation":40.0,"incubation":40.0,"mode":"live","area":20.0,"space":28.0,"social":1,"diet":"meat","price":50,"speed":1.6,"length":1.4,"rate":0.5},
"lion":{"name":"獅子","adult":3.0,"elder":13.0,"lifespan":18.0,"gestation":70.0,"incubation":40.0,"mode":"live","area":40.0,"space":50.0,"social":2,"diet":"meat","price":110,"speed":1.5,"length":2.8,"rate":0.7},
"tiger":{"name":"老虎","adult":3.0,"elder":14.0,"lifespan":20.0,"gestation":70.0,"incubation":40.0,"mode":"live","area":44.0,"space":56.0,"social":1,"diet":"meat","price":120,"speed":1.6,"length":3.0,"rate":0.72},
"elephant":{"name":"大象","adult":5.0,"elder":45.0,"lifespan":62.0,"gestation":100.0,"incubation":40.0,"mode":"live","area":60.0,"space":72.0,"social":2,"diet":"plant","price":150,"speed":1.05,"length":4.0,"rate":0.8},
"giraffe":{"name":"長頸鹿","adult":4.0,"elder":20.0,"lifespan":27.0,"gestation":85.0,"incubation":40.0,"mode":"live","area":40.0,"space":52.0,"social":2,"diet":"plant","price":105,"speed":1.4,"length":3.0,"rate":0.65},
"zebra":{"name":"斑馬","adult":3.0,"elder":19.0,"lifespan":26.0,"gestation":75.0,"incubation":40.0,"mode":"live","area":32.0,"space":40.0,"social":2,"diet":"plant","price":70,"speed":1.7,"length":2.5,"rate":0.6},
"triceratops":{"name":"三角龍","adult":4.0,"elder":23.0,"lifespan":32.0,"gestation":65.0,"incubation":55.0,"mode":"egg","area":48.0,"space":60.0,"social":2,"diet":"plant","price":135,"speed":1.1,"length":4.1,"rate":0.7},
"apatosaurus":{"name":"迷惑龍","adult":5.0,"elder":29.0,"lifespan":40.0,"gestation":80.0,"incubation":75.0,"mode":"egg","area":64.0,"space":80.0,"social":2,"diet":"plant","price":180,"speed":0.9,"length":5.0,"rate":0.85},
"brachiosaurus":{"name":"腕龍","adult":5.0,"elder":32.0,"lifespan":45.0,"gestation":85.0,"incubation":75.0,"mode":"egg","area":64.0,"space":88.0,"social":2,"diet":"plant","price":190,"speed":0.85,"length":5.0,"rate":0.88},
"stegosaurus":{"name":"劍龍","adult":4.0,"elder":20.0,"lifespan":30.0,"gestation":65.0,"incubation":55.0,"mode":"egg","area":44.0,"space":56.0,"social":2,"diet":"plant","price":130,"speed":1.0,"length":4.0,"rate":0.67},
"trex":{"name":"暴龍","adult":5.0,"elder":23.0,"lifespan":32.0,"gestation":75.0,"incubation":65.0,"mode":"egg","area":64.0,"space":88.0,"social":1,"diet":"meat","price":220,"speed":1.35,"length":5.2,"rate":0.95},
"raptor":{"name":"迅猛龍","adult":2.0,"elder":12.0,"lifespan":18.0,"gestation":45.0,"incubation":45.0,"mode":"egg","area":32.0,"space":44.0,"social":2,"diet":"meat","price":95,"speed":2.0,"length":2.8,"rate":0.7},
"parasaurolophus":{"name":"副櫛龍","adult":3.0,"elder":20.0,"lifespan":30.0,"gestation":60.0,"incubation":50.0,"mode":"egg","area":44.0,"space":52.0,"social":2,"diet":"plant","price":120,"speed":1.4,"length":3.8,"rate":0.65},
"spinosaurus":{"name":"棘龍","adult":5.0,"elder":24.0,"lifespan":34.0,"gestation":75.0,"incubation":65.0,"mode":"egg","area":64.0,"space":88.0,"social":1,"diet":"meat","price":210,"speed":1.3,"length":5.2,"rate":0.9},
"rhino":{"adult":5,"elder":30,"lifespan":45,"gestation":95,"incubation":40,"mode":"live","area":60,"space":78,"social":1,"diet":"plant","price":165,"speed":1.35,"length":4.1,"rate":0.86,"water_rate":1.35,"upkeep":3,"appeal":1.3,"name":"白犀牛"},
"jaguar":{"adult":3,"elder":13,"lifespan":20,"gestation":65,"incubation":40,"mode":"live","area":42,"space":55,"social":1,"diet":"meat","price":125,"speed":1.65,"length":2.6,"rate":0.7,"water_rate":1.0,"upkeep":2,"appeal":1.2,"name":"美洲豹"},
"tapir":{"adult":3,"elder":20,"lifespan":30,"gestation":80,"incubation":40,"mode":"live","area":32,"space":45,"social":1,"diet":"plant","price":85,"speed":1.25,"length":2.5,"rate":0.64,"water_rate":1.15,"upkeep":1,"appeal":1.1,"name":"馬來貘"},
"moose":{"adult":3,"elder":15,"lifespan":24,"gestation":75,"incubation":40,"mode":"live","area":42,"space":54,"social":1,"diet":"plant","price":100,"speed":1.55,"length":3.2,"rate":0.72,"water_rate":1.2,"upkeep":2,"appeal":1.1,"name":"駝鹿"},
"wildebeest":{"adult":2,"elder":15,"lifespan":22,"gestation":70,"incubation":40,"mode":"live","area":32,"space":40,"social":3,"diet":"plant","price":65,"speed":1.95,"length":2.5,"rate":0.63,"water_rate":1.0,"upkeep":1,"appeal":1.0,"name":"牛羚"},
"impala":{"adult":2,"elder":12,"lifespan":18,"gestation":60,"incubation":40,"mode":"live","area":26,"space":34,"social":3,"diet":"plant","price":58,"speed":2.15,"length":1.8,"rate":0.53,"water_rate":0.9,"upkeep":1,"appeal":1.0,"name":"黑斑羚"},
"warthog":{"adult":2,"elder":11,"lifespan":17,"gestation":50,"incubation":40,"mode":"live","area":26,"space":34,"social":2,"diet":"mixed","price":55,"speed":1.6,"length":1.8,"rate":0.55,"water_rate":0.9,"upkeep":1,"appeal":0.95,"name":"疣豬"},
"leopard":{"adult":3,"elder":13,"lifespan":19,"gestation":60,"incubation":40,"mode":"live","area":42,"space":52,"social":1,"diet":"meat","price":115,"speed":1.8,"length":2.4,"rate":0.68,"water_rate":1.0,"upkeep":2,"appeal":1.18,"name":"花豹"},
"hyena":{"adult":3,"elder":16,"lifespan":24,"gestation":65,"incubation":40,"mode":"live","area":38,"space":48,"social":3,"diet":"meat","price":95,"speed":1.8,"length":2.1,"rate":0.65,"water_rate":1.0,"upkeep":2,"appeal":1.1,"name":"斑鬣狗"},
"ostrich":{"adult":3,"elder":30,"lifespan":44,"gestation":40,"incubation":55,"mode":"egg","area":36,"space":45,"social":2,"diet":"mixed","price":85,"speed":2.5,"length":2.7,"rate":0.6,"water_rate":0.85,"upkeep":1,"appeal":1.15,"name":"鴕鳥"},
"dingo":{"adult":2,"elder":9,"lifespan":14,"gestation":45,"incubation":40,"mode":"live","area":30,"space":38,"social":2,"diet":"meat","price":65,"speed":1.9,"length":1.8,"rate":0.56,"water_rate":0.9,"upkeep":1,"appeal":1.0,"name":"澳洲野犬"},
"tasmanian_devil":{"adult":2,"elder":5,"lifespan":8,"gestation":35,"incubation":40,"mode":"live","area":20,"space":28,"social":1,"diet":"meat","price":60,"speed":1.4,"length":1.15,"rate":0.5,"water_rate":0.85,"upkeep":1,"appeal":1.0,"name":"袋獾"},
"wild_boar":{"adult":2,"elder":10,"lifespan":16,"gestation":50,"incubation":40,"mode":"live","area":30,"space":40,"social":2,"diet":"mixed","price":60,"speed":1.6,"length":1.9,"rate":0.58,"water_rate":0.95,"upkeep":1,"appeal":0.95,"name":"野豬"},
"ankylosaurus":{"adult":4,"elder":22,"lifespan":32,"gestation":70,"incubation":60,"mode":"egg","area":48,"space":60,"social":1,"diet":"plant","price":150,"speed":0.85,"length":4.0,"rate":0.73,"water_rate":1.1,"upkeep":2,"appeal":1.25,"name":"甲龍"},
"carnotaurus":{"adult":4,"elder":20,"lifespan":30,"gestation":70,"incubation":60,"mode":"egg","area":56,"space":70,"social":1,"diet":"meat","price":185,"speed":1.95,"length":4.7,"rate":0.85,"water_rate":1.2,"upkeep":3,"appeal":1.4,"name":"食肉牛龍"},
"pachycephalosaurus":{"adult":3,"elder":16,"lifespan":25,"gestation":55,"incubation":50,"mode":"egg","area":36,"space":45,"social":2,"diet":"plant","price":110,"speed":1.5,"length":3.0,"rate":0.59,"water_rate":1.0,"upkeep":1,"appeal":1.15,"name":"厚頭龍"},
"oviraptor":{"adult":2,"elder":10,"lifespan":18,"gestation":45,"incubation":45,"mode":"egg","area":26,"space":35,"social":2,"diet":"mixed","price":105,"speed":1.8,"length":2.0,"rate":0.55,"water_rate":0.95,"upkeep":1,"appeal":1.15,"name":"竊蛋龍"},
"koala":{"name":"無尾熊","adult":2,"elder":10,"lifespan":16,"gestation":50,"incubation":40,"mode":"live","area":24,"space":34,"social":1,"diet":"eucalyptus","price":90,"speed":0.85,"length":0.9,"rate":0.45,"water_rate":0.85,"upkeep":1,"appeal":1.25},
"allosaurus":{"name":"異特龍","adult":4,"elder":22,"lifespan":32,"gestation":70,"incubation":60,"mode":"egg","area":60,"space":78,"social":1,"diet":"meat","price":195,"speed":1.5,"length":4.8,"rate":0.87,"water_rate":1.15,"upkeep":3,"appeal":1.35},
"dilophosaurus":{"name":"雙冠龍","adult":3,"elder":15,"lifespan":23,"gestation":55,"incubation":50,"mode":"egg","area":36,"space":48,"social":1,"diet":"meat","price":125,"speed":1.8,"length":3.2,"rate":0.68,"water_rate":0.95,"upkeep":2,"appeal":1.2},
"iguanodon":{"name":"禽龍","adult":4,"elder":21,"lifespan":30,"gestation":70,"incubation":60,"mode":"egg","area":48,"space":62,"social":2,"diet":"plant","price":145,"speed":1.2,"length":4.0,"rate":0.72,"water_rate":1.1,"upkeep":2,"appeal":1.2},
"gallimimus":{"name":"似雞龍","adult":2,"elder":13,"lifespan":20,"gestation":48,"incubation":45,"mode":"egg","area":32,"space":42,"social":3,"diet":"mixed","price":110,"speed":2.5,"length":2.7,"rate":0.58,"water_rate":0.9,"upkeep":1,"appeal":1.18}
}

# Social/landscape preferences are game-scale values, not real zoo husbandry minima.
# [group, ideal, max adults, territory, activity, aggression, biomes, trees, ponds,
#  shelter, enrichments, visitor sensitivity, slope preference, habitat guild]
const ECOLOGY := {
"hippo":[true,3,5,.85,.35,.85,["grass","jungle"],1,2,1,["bath","feeder"],.60,"flat","wet"],
	"capybara":[true,3,7,.25,.45,.20,["grass","jungle"],1,1,1,["ball","feeder"],.45,"flat","wet"],
	"wolf":[true,4,6,.75,.85,.65,["grass","alpine"],2,0,1,["log","ball"],.55,"varied","predator"],
	"deer":[true,4,7,.30,.75,.25,["grass","jungle"],2,0,1,["feeder","ball"],.85,"varied","wood"],
	"fox":[false,1,2,.70,.90,.45,["grass","alpine"],1,0,1,["log","ball"],.70,"varied","predator"],
	"lion":[true,3,5,.80,.50,.75,["grass","desert"],1,0,2,["log","ball"],.35,"flat","predator"],
	"tiger":[false,1,2,.95,.70,.90,["jungle","grass"],3,1,2,["log","ball"],.75,"varied","predator"],
	"elephant":[true,3,5,.35,.60,.40,["grass","jungle"],2,1,1,["ball","feeder"],.35,"flat","large"],
	"giraffe":[true,3,6,.20,.65,.20,["grass","desert"],3,0,1,["feeder","ball"],.55,"flat","savanna"],
	"zebra":[true,4,8,.30,.85,.40,["grass","desert"],1,0,1,["ball","feeder"],.60,"flat","savanna"],
	"triceratops":[true,3,5,.55,.45,.55,["grass","jungle"],1,0,1,["ball","feeder"],.45,"flat","horned"],
	"apatosaurus":[true,3,5,.20,.30,.15,["jungle","grass"],3,1,1,["feeder"],.30,"flat","sauropod"],
	"brachiosaurus":[true,2,4,.25,.30,.20,["jungle","grass"],4,0,1,["feeder"],.25,"flat","sauropod"],
	"stegosaurus":[true,2,4,.45,.40,.45,["grass","alpine"],2,0,1,["ball","feeder"],.60,"varied","armoured"],
	"trex":[false,1,2,1.0,.65,.95,["grass","jungle"],1,0,2,["log"],.50,"flat","predator"],
	"raptor":[true,3,5,.75,.95,.75,["desert","grass"],1,0,1,["ball","log"],.80,"varied","predator"],
	"parasaurolophus":[true,4,7,.20,.70,.20,["grass","jungle"],2,1,1,["ball","feeder"],.65,"flat","hadrosaur"],
	"spinosaurus":[false,1,2,.90,.55,.85,["jungle","grass"],2,2,1,["log"],.60,"flat","predator"],
"rhino":[false,1,2,0.8,0.45,0.75,["grass","desert"],1,1,1,["ball","feeder"],0.5,"flat","large"],
"jaguar":[false,1,2,0.95,0.75,0.9,["jungle"],3,1,2,["log","ball"],0.8,"varied","predator"],
"tapir":[false,1,2,0.65,0.6,0.3,["jungle"],3,1,2,["bath","log","feeder"],0.85,"flat","wood"],
"moose":[false,1,2,0.7,0.6,0.55,["alpine","jungle"],3,1,2,["feeder","log"],0.75,"varied","wood"],
"wildebeest":[true,4,8,0.2,0.85,0.25,["grass","desert"],1,0,1,["feeder","ball"],0.55,"flat","savanna"],
"impala":[true,5,9,0.25,0.95,0.2,["grass"],2,0,2,["feeder","ball"],0.8,"flat","savanna"],
"warthog":[true,3,6,0.5,0.7,0.45,["grass","desert"],1,1,1,["log","feeder"],0.45,"flat","omnivore"],
"leopard":[false,1,2,0.95,0.8,0.85,["jungle","grass"],3,0,2,["log","ball"],0.8,"varied","predator"],
"hyena":[true,4,7,0.7,0.85,0.7,["grass","desert"],1,0,1,["log","ball"],0.5,"flat","predator"],
"ostrich":[true,3,6,0.45,0.95,0.5,["grass","desert"],1,0,1,["ball","feeder"],0.6,"flat","omnivore"],
"dingo":[true,3,5,0.7,0.85,0.65,["grass","desert"],1,0,1,["log","ball"],0.6,"varied","predator"],
"tasmanian_devil":[false,1,2,0.75,0.75,0.7,["jungle","alpine"],3,0,2,["log","ball"],0.9,"varied","predator"],
"wild_boar":[true,3,6,0.6,0.75,0.55,["jungle","grass"],3,1,1,["log","feeder"],0.65,"varied","omnivore"],
"ankylosaurus":[false,1,3,0.55,0.25,0.5,["grass","jungle"],2,0,1,["feeder","ball"],0.4,"flat","armoured"],
"carnotaurus":[false,1,2,0.95,0.9,0.95,["grass","desert"],1,0,2,["log","ball"],0.55,"flat","predator"],
"pachycephalosaurus":[true,3,5,0.65,0.65,0.55,["grass","jungle"],2,0,1,["ball","feeder"],0.7,"varied","horned"],
"oviraptor":[true,3,6,0.4,0.85,0.4,["desert","grass"],1,0,1,["log","feeder"],0.7,"flat","omnivore"],
"koala":[false,1,2,0.7,0.24,0.25,["jungle"],2,0,2,["arboreal"],0.85,"varied","arboreal"],
"allosaurus":[false,1,2,0.92,0.73,0.9,["grass","jungle"],2,0,2,["log","ball"],0.62,"varied","predator"],
"dilophosaurus":[false,1,2,0.78,0.84,0.72,["jungle","grass"],2,0,1,["log","ball"],0.8,"varied","predator"],
"iguanodon":[true,3,6,0.37,0.54,0.32,["grass","jungle"],2,0,1,["feeder","ball"],0.55,"flat","hadrosaur"],
"gallimimus":[true,4,8,0.26,0.96,0.22,["grass","desert"],1,0,1,["ball","feeder"],0.82,"flat","omnivore"]
}
const ECO_FIELDS := ["group","ideal","max_group","territory","activity","aggression","biomes","trees","ponds","shelter","enrich","sensitivity","slope","guild"]

static func ecology(key: String) -> Dictionary:
	var values: Array=ECOLOGY.get(key,ECOLOGY.capybara)
	var result: Dictionary={}
	for i in ECO_FIELDS.size(): result[ECO_FIELDS[i]]=values[i]
	return result

# 0 safe, 1 conditional (monitor), 2 forbidden. Existing predator restriction remains absolute.
static func mixing(a: String,b: String) -> Dictionary:
	if not DATA.has(a) or not DATA.has(b): return {"level":2,"reason":"未知物種"}
	var x:=ecology(a)
	var y:=ecology(b)
	if a==b:
		return {"level":0,"reason":"同類群居"} if x.group else {"level":1,"reason":"獨居領域，僅短期配對或親代照護"}
	if a=="hippo" or b=="hippo":return {"level":2,"reason":"河馬領域與水域安全需求，不宜混養"}
	if DATA[a].diet!="plant" or DATA[b].diet!="plant":
		return {"level":2,"reason":"肉食及雜食物種不得與其他物種混養"}
	if (x.guild in ["large","sauropod"] and y.guild=="wet") or (y.guild in ["large","sauropod"] and x.guild=="wet"):
		return {"level":2,"reason":"體型差異及水域空間需求過大"}
	if x.guild==y.guild and maxf(x.aggression,y.aggression)<.5:
		return {"level":0,"reason":"環境與群體需求相近"}
	return {"level":1,"reason":"地表、體型或領域需求不同；增加空間及遮蔽"}

const NEW_MODERN=["hippo","rhino","jaguar","tapir","moose","wildebeest","impala","warthog","leopard","hyena","ostrich","dingo","tasmanian_devil","wild_boar"]
const NEW_DINOS=["ankylosaurus","carnotaurus","pachycephalosaurus","oviraptor"]
const EXTRA_MODERN=["koala"]
const EXTRA_DINOS=["allosaurus","dilophosaurus","iguanodon","gallimimus"]
const DINOS=["triceratops","raptor","stegosaurus","parasaurolophus","apatosaurus","brachiosaurus","trex","spinosaurus"]+NEW_DINOS+EXTRA_DINOS
const META={
"hippo":{"english":"Hippopotamus","scientific":"Hippopotamus amphibius","region":"撒哈拉以南非洲河流與草原"},
"rhino":{"english":"White rhinoceros","scientific":"Ceratotherium simum","region":"非洲草原"},
"jaguar":{"english":"Jaguar","scientific":"Panthera onca","region":"中南美洲森林"},
"tapir":{"english":"Malayan tapir","scientific":"Tapirus indicus","region":"東南亞森林"},
"moose":{"english":"Moose","scientific":"Alces alces","region":"北半球森林"},
"wildebeest":{"english":"Blue wildebeest","scientific":"Connochaetes taurinus","region":"非洲草原"},
"impala":{"english":"Impala","scientific":"Aepyceros melampus","region":"非洲稀樹草原"},
"warthog":{"english":"Common warthog","scientific":"Phacochoerus africanus","region":"非洲草原"},
"leopard":{"english":"Leopard","scientific":"Panthera pardus","region":"非洲及亞洲森林"},
"hyena":{"english":"Spotted hyena","scientific":"Crocuta crocuta","region":"非洲草原"},
"ostrich":{"english":"Common ostrich","scientific":"Struthio camelus","region":"非洲草原及半乾旱地區"},
"dingo":{"english":"Dingo","scientific":"Canis dingo","region":"澳洲森林及草原"},
"tasmanian_devil":{"english":"Tasmanian devil","scientific":"Sarcophilus harrisii","region":"塔斯馬尼亞"},
"wild_boar":{"english":"Wild boar","scientific":"Sus scrofa","region":"歐亞森林"},
"ankylosaurus":{"english":"Ankylosaurus","scientific":"Ankylosaurus magniventris","region":"晚白堊紀北美"},
"carnotaurus":{"english":"Carnotaurus","scientific":"Carnotaurus sastrei","region":"晚白堊紀南美"},
"pachycephalosaurus":{"english":"Pachycephalosaurus","scientific":"Pachycephalosaurus wyomingensis","region":"晚白堊紀北美"},
"oviraptor":{"english":"Oviraptor","scientific":"Oviraptor philoceratops","region":"晚白堊紀蒙古"},
"koala":{"english":"Koala","scientific":"Phascolarctos cinereus","region":"澳洲桉樹林"},
"allosaurus":{"english":"Allosaurus","scientific":"Allosaurus fragilis","region":"晚侏羅紀北美"},
"dilophosaurus":{"english":"Dilophosaurus","scientific":"Dilophosaurus wetherilli","region":"早侏羅紀北美"},
"iguanodon":{"english":"Iguanodon","scientific":"Iguanodon bernissartensis","region":"早白堊紀歐洲"},
"gallimimus":{"english":"Gallimimus","scientific":"Gallimimus bullatus","region":"晚白堊紀蒙古"}
}

const CATEGORIES=["全部","哺乳類","鳥類","草食動物","肉食動物","雜食動物","恐龍","已解鎖","未解鎖"]
static func diet_label(key:String)->String:
	return {"plant":"草食","meat":"肉食","mixed":"雜食","eucalyptus":"桉葉專食"}[DATA[key].diet]
static func is_dinosaur(key:String)->bool:
	return key in DINOS
static func matches(key:String,category:int,query:String,unlocked:bool)->bool:
	var d:Dictionary=DATA[key]
	var m:Dictionary=META.get(key,{})
	var e:Dictionary=ecology(key)
	var terrain_text: String=" ".join(e.biomes.map(func(v):return {"grass":"草地 草原","jungle":"雨林 森林","desert":"沙漠 乾旱","alpine":"高山 高地"}[v]))
	var hay: String=(terrain_text+" "+d.name+" "+key+" "+str(m.get("english",""))+" "+str(m.get("scientific",""))+" "+str(m.get("region",""))+" "+str(d.price)+" "+str(e.biomes)+" "+str(e.guild)).to_lower()
	if not query.strip_edges().is_empty() and not hay.contains(query.strip_edges().to_lower()):return false
	match category:
		1:return not is_dinosaur(key) and key!="ostrich"
		2:return key=="ostrich"
		3:return d.diet in ["plant","eucalyptus"]
		4:return d.diet=="meat"
		5:return d.diet=="mixed"
		6:return is_dinosaur(key)
		7:return unlocked
		8:return not unlocked
	return true

const THUMB_KEYS=["ankylosaurus","apatosaurus","capybara","carnotaurus","deer","dingo","elephant","fox","giraffe","hippo","hyena","impala","jaguar","leopard","lion","moose","ostrich","oviraptor","pachycephalosaurus","parasaurolophus","raptor","rhino","spinosaurus","stegosaurus","tapir","tasmanian_devil","tiger","trex","triceratops","warthog","wild_boar","wildebeest","wolf","zebra","brachiosaurus","koala","allosaurus","dilophosaurus","iguanodon","gallimimus"]

static func thumbnail(key:String)->Texture2D:
	var i:=THUMB_KEYS.find(key)
	if i<0:return null
	var t:=AtlasTexture.new()
	t.atlas=load("res://art/species_atlas.png")
	t.region=Rect2((i%8)*64,(i/8)*64,64,64)
	return t
