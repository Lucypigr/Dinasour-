extends RefCounted
# Gameplay-adjusted space, lifespan and prices; not zoological minimum standards.
const DATA := {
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
"spinosaurus":{"name":"棘龍","adult":5.0,"elder":24.0,"lifespan":34.0,"gestation":75.0,"incubation":65.0,"mode":"egg","area":64.0,"space":88.0,"social":1,"diet":"meat","price":210,"speed":1.3,"length":5.2,"rate":0.9}
}

# Social/landscape preferences are game-scale values, not real zoo husbandry minima.
# [group, ideal, max adults, territory, activity, aggression, biomes, trees, ponds,
#  shelter, enrichments, visitor sensitivity, slope preference, habitat guild]
const ECOLOGY := {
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
	"spinosaurus":[false,1,2,.90,.55,.85,["jungle","grass"],2,2,1,["log"],.60,"flat","predator"]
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
	if DATA[a].diet=="meat" or DATA[b].diet=="meat":
		return {"level":2,"reason":"肉食物種不得與其他物種混養"}
	if (x.guild in ["large","sauropod"] and y.guild=="wet") or (y.guild in ["large","sauropod"] and x.guild=="wet"):
		return {"level":2,"reason":"體型差異及水域空間需求過大"}
	if x.guild==y.guild and maxf(x.aggression,y.aggression)<.5:
		return {"level":0,"reason":"環境與群體需求相近"}
	return {"level":1,"reason":"地表、體型或領域需求不同；增加空間及遮蔽"}
