extends RefCounted
# Gameplay-adjusted space, lifespan and prices; not zoological minimum standards.
const DATA := {
"whale_shark":{"name":"鯨鯊","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":27,"space":40.5,"social":1,"diet":"plankton","price":280,"speed":1.6,"length":7,"rate":0.64,"water_rate":0.0,"upkeep":4,"appeal":1.7000000000000002},
"blacktip_reef_shark":{"name":"黑鰭礁鯊","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":9,"space":13.5,"social":2,"diet":"fish","price":140,"speed":2.25,"length":1.65,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.165},
"scalloped_hammerhead":{"name":"路氏雙髻鯊","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":14,"space":21.0,"social":2,"diet":"fish","price":190,"speed":2.1,"length":3.2,"rate":0.64,"water_rate":0.0,"upkeep":2,"appeal":1.32},
"reef_manta":{"name":"礁蝠魟","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":14,"space":21.0,"social":2,"diet":"plankton","price":185,"speed":1.65,"length":3.6,"rate":0.64,"water_rate":0.0,"upkeep":2,"appeal":1.36},
"bottlenose_dolphin":{"name":"寬吻海豚","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":14,"space":21.0,"social":3,"diet":"fish","price":210,"speed":2.6,"length":2.8,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.28},
"dugong":{"name":"儒艮","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":13,"space":19.5,"social":2,"diet":"seagrass","price":178,"speed":1.0,"length":2.7,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.27},
"california_sea_lion":{"name":"加州海獅","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":11,"space":16.5,"social":3,"diet":"fish","price":136,"speed":1.9,"length":2.2,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.22},
"ringed_seal":{"name":"環斑海豹","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":8,"space":12.0,"social":1,"diet":"fish","price":135,"speed":1.5,"length":1.45,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.145},
"sea_otter":{"name":"海獺","adult":3,"elder":17.3,"lifespan":24,"gestation":90,"incubation":55,"mode":"live","area":8,"space":12.0,"social":2,"diet":"aquatic","price":125,"speed":1.28,"length":1.2,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.12},
"green_sea_turtle":{"name":"綠蠵龜","adult":3,"elder":17.3,"lifespan":24,"gestation":42,"incubation":55,"mode":"egg","area":6,"space":9.0,"social":1,"diet":"seagrass","price":108,"speed":1.25,"length":1.3,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.13},
"hawksbill":{"name":"玳瑁","adult":3,"elder":17.3,"lifespan":24,"gestation":42,"incubation":55,"mode":"egg","area":7,"space":10.5,"social":1,"diet":"aquatic","price":116,"speed":1.15,"length":0.9,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.09},
"ocellaris_clownfish":{"name":"眼斑雙鋸魚","adult":1,"elder":5.8,"lifespan":8,"gestation":42,"incubation":55,"mode":"egg","area":4,"space":6.0,"social":2,"diet":"plankton","price":40,"speed":0.72,"length":0.3,"rate":0.38,"water_rate":0.0,"upkeep":1,"appeal":1.03},
"blue_tang":{"name":"藍倒吊","adult":1,"elder":5.8,"lifespan":8,"gestation":42,"incubation":55,"mode":"egg","area":4,"space":6.0,"social":3,"diet":"algae","price":43,"speed":0.95,"length":0.45,"rate":0.38,"water_rate":0.0,"upkeep":1,"appeal":1.045},
"lionfish":{"name":"獅子魚","adult":1,"elder":5.8,"lifespan":8,"gestation":42,"incubation":55,"mode":"egg","area":4,"space":6.0,"social":1,"diet":"fish","price":50,"speed":0.55,"length":0.48,"rate":0.38,"water_rate":0.0,"upkeep":1,"appeal":1.048},
"threadfin_butterflyfish":{"name":"絲蝴蝶魚","adult":1,"elder":5.8,"lifespan":8,"gestation":42,"incubation":55,"mode":"egg","area":4,"space":6.0,"social":2,"diet":"aquatic","price":45,"speed":0.8,"length":0.36,"rate":0.38,"water_rate":0.0,"upkeep":1,"appeal":1.036},
"giant_pacific_octopus":{"name":"巨型太平洋章魚","adult":1,"elder":3.6,"lifespan":5,"gestation":42,"incubation":55,"mode":"egg","area":9,"space":13.5,"social":1,"diet":"aquatic","price":98,"speed":0.55,"length":2.1,"rate":0.64,"water_rate":0.0,"upkeep":1,"appeal":1.21},
"moon_jelly":{"name":"海月水母","adult":0.5,"elder":2.2,"lifespan":3,"gestation":42,"incubation":55,"mode":"egg","area":4,"space":6.0,"social":3,"diet":"plankton","price":38,"speed":0.32,"length":0.48,"rate":0.38,"water_rate":0.0,"upkeep":1,"appeal":1.048},
"mosasaurus":{"name":"滄龍","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":26,"space":39.0,"social":1,"diet":"fish","price":320,"speed":2.25,"length":8,"rate":0.64,"water_rate":0.0,"upkeep":4,"appeal":1.8},
"plesiosaurus":{"name":"蛇頸龍","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":16,"space":24.0,"social":1,"diet":"fish","price":235,"speed":1.55,"length":4.3,"rate":0.64,"water_rate":0.0,"upkeep":2,"appeal":1.43},
"ichthyosaurus":{"name":"魚龍","adult":5,"elder":32.4,"lifespan":45,"gestation":90,"incubation":55,"mode":"live","area":12,"space":18.0,"social":2,"diet":"fish","price":215,"speed":2.4,"length":3.2,"rate":0.64,"water_rate":0.0,"upkeep":2,"appeal":1.32},

"blue_yellow_macaw":{"name":"藍黃金剛鸚鵡","adult":4,"elder":36,"lifespan":50,"gestation":65,"incubation":58,"mode":"egg","area":24,"space":36,"social":3,"diet":"seed","price":96,"speed":1.1,"length":0.86,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"scarlet_macaw":{"name":"緋紅金剛鸚鵡","adult":4,"elder":36,"lifespan":50,"gestation":65,"incubation":58,"mode":"egg","area":25,"space":38,"social":3,"diet":"seed","price":102,"speed":1.15,"length":0.9,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"sulphur_cockatoo":{"name":"葵花鳳頭鸚鵡","adult":3,"elder":32,"lifespan":45,"gestation":60,"incubation":54,"mode":"egg","area":22,"space":32,"social":3,"diet":"seed","price":84,"speed":1.05,"length":0.49,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"african_grey":{"name":"非洲灰鸚鵡","adult":3,"elder":32,"lifespan":45,"gestation":60,"incubation":54,"mode":"egg","area":20,"space":30,"social":3,"diet":"seed","price":92,"speed":1.02,"length":0.34,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"toco_toucan":{"name":"托哥巨嘴鳥","adult":3,"elder":15,"lifespan":21,"gestation":60,"incubation":54,"mode":"egg","area":24,"space":36,"social":2,"diet":"fruit","price":88,"speed":1.08,"length":0.6,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"indian_peafowl":{"name":"藍孔雀","adult":2,"elder":15,"lifespan":22,"gestation":55,"incubation":50,"mode":"egg","area":30,"space":43,"social":2,"diet":"seed","price":89,"speed":1.32,"length":1.65,"rate":0.69,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"bald_eagle":{"name":"白頭海鵰","adult":5,"elder":23,"lifespan":32,"gestation":70,"incubation":62,"mode":"egg","area":44,"space":64,"social":1,"diet":"fish","price":156,"speed":1.05,"length":0.94,"rate":0.69,"water_rate":0.8,"upkeep":2,"appeal":1.42},
"snowy_owl":{"name":"雪鴞","adult":3,"elder":18,"lifespan":25,"gestation":60,"incubation":54,"mode":"egg","area":32,"space":46,"social":1,"diet":"meat","price":125,"speed":1.02,"length":0.63,"rate":0.69,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"barn_owl":{"name":"倉鴞","adult":2,"elder":14,"lifespan":20,"gestation":55,"incubation":50,"mode":"egg","area":26,"space":38,"social":1,"diet":"meat","price":105,"speed":0.95,"length":0.39,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"great_white_pelican":{"name":"大白鵜鶘","adult":4,"elder":25,"lifespan":35,"gestation":65,"incubation":58,"mode":"egg","area":42,"space":60,"social":3,"diet":"fish","price":128,"speed":0.88,"length":1.65,"rate":0.69,"water_rate":0.8,"upkeep":2,"appeal":1.42},
"white_stork":{"name":"白鸛","adult":3,"elder":21,"lifespan":30,"gestation":60,"incubation":54,"mode":"egg","area":36,"space":52,"social":2,"diet":"insect","price":105,"speed":1.12,"length":1.0,"rate":0.69,"water_rate":0.8,"upkeep":2,"appeal":1.42},
"north_island_kiwi":{"name":"北島褐鷸鴕","adult":3,"elder":25,"lifespan":35,"gestation":60,"incubation":54,"mode":"egg","area":22,"space":34,"social":1,"diet":"insect","price":100,"speed":1.04,"length":0.46,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.42},
"pteranodon":{"name":"無齒翼龍","adult":4,"elder":21,"lifespan":30,"gestation":65,"incubation":58,"mode":"egg","area":56,"space":78,"social":2,"diet":"fish","price":186,"speed":1.1,"length":1.72,"rate":0.69,"water_rate":0.8,"upkeep":2,"appeal":1.9},
"quetzalcoatlus":{"name":"風神翼龍","adult":5,"elder":28,"lifespan":40,"gestation":70,"incubation":62,"mode":"egg","area":76,"space":100,"social":1,"diet":"meat","price":245,"speed":1.26,"length":2.8,"rate":0.69,"water_rate":0.8,"upkeep":2,"appeal":1.9},
"rhamphorhynchus":{"name":"喙嘴翼龍","adult":3,"elder":14,"lifespan":20,"gestation":60,"incubation":54,"mode":"egg","area":28,"space":42,"social":2,"diet":"fish","price":116,"speed":1.13,"length":0.95,"rate":0.48,"water_rate":0.8,"upkeep":1,"appeal":1.9},
"rockhopper":{"name":"南方跳岩企鵝","adult":3,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"egg","area":28,"space":40,"social":3,"diet":"fish","price":75,"speed":1.02,"length":0.5,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"flamingo":{"name":"大紅鶴","adult":3,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"egg","area":30,"space":42,"social":4,"diet":"aquatic","price":72,"speed":1.02,"length":0.7,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"eurasian_otter":{"name":"歐亞水獺","adult":2,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"live","area":30,"space":42,"social":1,"diet":"fish","price":104,"speed":1.4,"length":1.24,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"beaver":{"name":"美洲河狸","adult":2,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"live","area":32,"space":44,"social":2,"diet":"plant","price":85,"speed":0.92,"length":1.12,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"platypus":{"name":"鴨嘴獸","adult":2,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"egg","area":22,"space":34,"social":1,"diet":"aquatic","price":106,"speed":0.86,"length":0.55,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"nile_crocodile":{"name":"尼羅鱷","adult":7,"elder":20,"lifespan":38,"gestation":65,"incubation":45,"mode":"egg","area":54,"space":66,"social":1,"diet":"meat","price":155,"speed":0.85,"length":3.9,"rate":0.78,"water_rate":0.85,"upkeep":3,"appeal":1.65},
"american_alligator":{"name":"美洲短吻鱷","adult":7,"elder":20,"lifespan":38,"gestation":65,"incubation":45,"mode":"egg","area":50,"space":62,"social":1,"diet":"meat","price":145,"speed":0.9,"length":3.5,"rate":0.78,"water_rate":0.85,"upkeep":3,"appeal":1.65},
"green_anaconda":{"name":"綠森蚺","adult":3,"elder":20,"lifespan":38,"gestation":65,"incubation":45,"mode":"live","area":42,"space":54,"social":1,"diet":"meat","price":130,"speed":0.82,"length":3.6,"rate":0.78,"water_rate":0.85,"upkeep":3,"appeal":1.65},
"red_ear_slider":{"name":"紅耳龜","adult":3,"elder":12,"lifespan":22,"gestation":65,"incubation":45,"mode":"egg","area":20,"space":32,"social":1,"diet":"aquatic","price":54,"speed":0.62,"length":0.55,"rate":0.58,"water_rate":0.85,"upkeep":1,"appeal":1.35},
"polar_bear":{"name":"北極熊","adult":5,"elder":20,"lifespan":38,"gestation":65,"incubation":45,"mode":"live","area":60,"space":72,"social":1,"diet":"fish","price":185,"speed":1.15,"length":2.7,"rate":0.78,"water_rate":0.85,"upkeep":3,"appeal":1.65},

"giant_panda":{"name":"大熊貓","adult":4,"elder":22,"lifespan":30,"gestation":90,"incubation":40,"mode":"live","area":38,"space":52,"social":1,"diet":"bamboo","price":145,"speed":1.05,"length":1.7,"rate":0.72,"water_rate":0.9,"upkeep":3,"appeal":1.65},
"red_panda":{"name":"小熊貓","adult":2,"elder":12,"lifespan":17,"gestation":65,"incubation":40,"mode":"live","area":25,"space":35,"social":1,"diet":"bamboo","price":105,"speed":1.3,"length":1.1,"rate":0.58,"water_rate":0.75,"upkeep":2,"appeal":1.45},
"snow_leopard":{"name":"雪豹","adult":3,"elder":14,"lifespan":20,"gestation":69,"incubation":40,"mode":"live","area":45,"space":58,"social":1,"diet":"meat","price":150,"speed":1.8,"length":2.2,"rate":0.74,"water_rate":0.74,"upkeep":3,"appeal":1.6},
"sun_bear":{"name":"馬來熊","adult":3,"elder":19,"lifespan":26,"gestation":75,"incubation":40,"mode":"live","area":33,"space":45,"social":1,"diet":"fruit","price":110,"speed":1.25,"length":1.5,"rate":0.67,"water_rate":0.95,"upkeep":2,"appeal":1.32},
"japanese_macaque":{"name":"日本獼猴","adult":4,"elder":20,"lifespan":28,"gestation":65,"incubation":40,"mode":"live","area":26,"space":38,"social":3,"diet":"primate","price":76,"speed":1.45,"length":0.9,"rate":0.57,"water_rate":0.9,"upkeep":2,"appeal":1.25},
"bactrian_camel":{"name":"雙峰駱駝","adult":4,"elder":25,"lifespan":40,"gestation":100,"incubation":40,"mode":"live","area":46,"space":62,"social":2,"diet":"plant","price":112,"speed":1.35,"length":3.0,"rate":0.7,"water_rate":0.65,"upkeep":2,"appeal":1.3},
"gorilla":{"name":"西部低地大猩猩","adult":8,"elder":32,"lifespan":45,"gestation":100,"incubation":40,"mode":"live","area":48,"space":66,"social":3,"diet":"primate","price":175,"speed":1.12,"length":1.8,"rate":0.9,"water_rate":1.1,"upkeep":3,"appeal":1.75},
"chimpanzee":{"name":"黑猩猩","adult":6,"elder":32,"lifespan":45,"gestation":90,"incubation":40,"mode":"live","area":40,"space":55,"social":3,"diet":"primate","price":150,"speed":1.5,"length":1.4,"rate":0.75,"water_rate":1,"upkeep":3,"appeal":1.65},
"orangutan":{"name":"婆羅洲紅毛猩猩","adult":8,"elder":32,"lifespan":45,"gestation":95,"incubation":40,"mode":"live","area":44,"space":62,"social":1,"diet":"primate","price":170,"speed":1.08,"length":1.6,"rate":0.76,"water_rate":0.95,"upkeep":3,"appeal":1.7},
"ring_tailed_lemur":{"name":"環尾狐猴","adult":2,"elder":16,"lifespan":24,"gestation":58,"incubation":40,"mode":"live","area":22,"space":31,"social":3,"diet":"primate","price":64,"speed":1.55,"length":0.85,"rate":0.49,"water_rate":0.8,"upkeep":1,"appeal":1.28},
"proboscis_monkey":{"name":"長鼻猴","adult":4,"elder":17,"lifespan":25,"gestation":68,"incubation":40,"mode":"live","area":30,"space":44,"social":3,"diet":"primate","price":105,"speed":1.36,"length":1.05,"rate":0.62,"water_rate":1.1,"upkeep":2,"appeal":1.38},
"tufted_capuchin":{"name":"黑帽懸猴","adult":4,"elder":25,"lifespan":35,"gestation":65,"incubation":40,"mode":"live","area":24,"space":34,"social":3,"diet":"primate","price":82,"speed":1.55,"length":0.72,"rate":0.56,"water_rate":0.82,"upkeep":1,"appeal":1.35},
"cheetah":{"name":"獵豹","adult":2,"elder":10,"lifespan":15,"gestation":62,"incubation":40,"mode":"live","area":52,"space":68,"social":1,"diet":"meat","price":135,"speed":2.7,"length":2.3,"rate":0.77,"water_rate":0.85,"upkeep":2,"appeal":1.55},
"cape_buffalo":{"name":"非洲水牛","adult":4,"elder":18,"lifespan":26,"gestation":88,"incubation":40,"mode":"live","area":52,"space":68,"social":3,"diet":"plant","price":120,"speed":1.3,"length":2.9,"rate":0.8,"water_rate":1.2,"upkeep":2,"appeal":1.25},
"meerkat":{"name":"狐獴","adult":1,"elder":9,"lifespan":13,"gestation":45,"incubation":40,"mode":"live","area":18,"space":25,"social":3,"diet":"meat","price":52,"speed":1.35,"length":0.52,"rate":0.43,"water_rate":0.65,"upkeep":1,"appeal":1.35},
"red_kangaroo":{"name":"紅袋鼠","adult":2,"elder":15,"lifespan":23,"gestation":60,"incubation":40,"mode":"live","area":38,"space":50,"social":2,"diet":"plant","price":89,"speed":1.85,"length":1.8,"rate":0.58,"water_rate":0.72,"upkeep":1,"appeal":1.4},
"tree_kangaroo":{"name":"苧麻樹袋鼠","adult":3,"elder":15,"lifespan":23,"gestation":58,"incubation":40,"mode":"live","area":28,"space":42,"social":1,"diet":"fruit","price":102,"speed":1.05,"length":1.1,"rate":0.55,"water_rate":0.85,"upkeep":2,"appeal":1.45},
"eurasian_lynx":{"name":"歐亞猞猁","adult":2,"elder":13,"lifespan":20,"gestation":56,"incubation":40,"mode":"live","area":36,"space":47,"social":1,"diet":"meat","price":107,"speed":1.75,"length":1.3,"rate":0.62,"water_rate":0.8,"upkeep":2,"appeal":1.35},
"cassowary":{"name":"南方食火雞","adult":3,"elder":25,"lifespan":38,"gestation":60,"incubation":52,"mode":"egg","area":35,"space":48,"social":1,"diet":"fruit","price":100,"speed":1.6,"length":1.7,"rate":0.63,"water_rate":1.05,"upkeep":2,"appeal":1.45},
"thomson_gazelle":{"name":"湯氏瞪羚","adult":2,"elder":9,"lifespan":14,"gestation":65,"incubation":40,"mode":"live","area":32,"space":43,"social":3,"diet":"plant","price":76,"speed":2.1,"length":1.3,"rate":0.57,"water_rate":0.77,"upkeep":1,"appeal":1.25},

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
"tapir":{"adult":3,"elder":20,"lifespan":30,"gestation":80,"incubation":40,"mode":"live","area":32,"space":45,"social":1,"diet":"plant","price":85,"speed":1.25,"length":2.5,"rate":0.64,"water_rate":1.15,"upkeep":1,"appeal":1.1,"name":"低地貘"},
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
"gallimimus":{"name":"似雞龍","adult":2,"elder":13,"lifespan":20,"gestation":48,"incubation":45,"mode":"egg","area":32,"space":42,"social":3,"diet":"mixed","price":110,"speed":2.5,"length":2.7,"rate":0.58,"water_rate":0.9,"upkeep":1,"appeal":1.18},
"green_iguana":{"name":"綠鬣蜥","adult":2.0,"elder":13.68,"lifespan":19,"gestation":50,"incubation":60,"mode":"egg","area":12,"space":20,"social":1,"diet":"plant","price":66,"speed":1.1,"length":1.55,"rate":0.32,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"panther_chameleon":{"name":"七彩變色龍","adult":1.0,"elder":5.04,"lifespan":7,"gestation":50,"incubation":60,"mode":"egg","area":5,"space":10,"social":1,"diet":"insect","price":64,"speed":1.1,"length":0.55,"rate":0.32,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"tokay_gecko":{"name":"大壁虎","adult":1.0,"elder":8.64,"lifespan":12,"gestation":50,"incubation":60,"mode":"egg","area":5,"space":10,"social":1,"diet":"insect","price":48,"speed":1.1,"length":0.35,"rate":0.32,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"leopard_gecko":{"name":"豹紋守宮","adult":1.0,"elder":14.399999999999999,"lifespan":20,"gestation":50,"incubation":60,"mode":"egg","area":5,"space":10,"social":1,"diet":"insect","price":42,"speed":1.1,"length":0.28,"rate":0.32,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"ball_python":{"name":"球蟒","adult":2.0,"elder":18.0,"lifespan":25,"gestation":50,"incubation":60,"mode":"egg","area":10,"space":18,"social":1,"diet":"rodent","price":64,"speed":0.9,"length":1.35,"rate":0.26,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"green_tree_python":{"name":"綠樹蟒","adult":2.0,"elder":14.399999999999999,"lifespan":20,"gestation":50,"incubation":60,"mode":"egg","area":10,"space":18,"social":1,"diet":"rodent","price":82,"speed":0.9,"length":1.65,"rate":0.26,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"red_foot_tortoise":{"name":"紅腿陸龜","adult":1.0,"elder":32.4,"lifespan":45,"gestation":50,"incubation":60,"mode":"egg","area":10,"space":18,"social":1,"diet":"fruit","price":58,"speed":0.55,"length":0.45,"rate":0.32,"water_rate":0.75,"upkeep":1,"appeal":1.1},
"amazon_milk_frog":{"name":"亞馬遜牛奶蛙","adult":1.0,"elder":7.199999999999999,"lifespan":10,"gestation":35,"incubation":35,"mode":"egg","area":4,"space":8,"social":2,"diet":"insect","price":38,"speed":1.1,"length":0.12,"rate":0.32,"water_rate":0.95,"upkeep":1,"appeal":1.1},
"white_lipped_tree_frog":{"name":"白唇樹蛙","adult":1.0,"elder":8.64,"lifespan":12,"gestation":35,"incubation":35,"mode":"egg","area":4,"space":8,"social":2,"diet":"insect","price":40,"speed":1.1,"length":0.14,"rate":0.32,"water_rate":0.95,"upkeep":1,"appeal":1.1},
"dyeing_dart_frog":{"name":"染色箭毒蛙","adult":1.0,"elder":8.64,"lifespan":12,"gestation":35,"incubation":35,"mode":"egg","area":4,"space":8,"social":2,"diet":"insect","price":45,"speed":1.1,"length":0.055,"rate":0.32,"water_rate":0.95,"upkeep":1,"appeal":1.1}
}

# Social/landscape preferences are game-scale values, not real zoo husbandry minima.
# [group, ideal, max adults, territory, activity, aggression, biomes, trees, ponds,
#  shelter, enrichments, visitor sensitivity, slope preference, habitat guild]
const ECOLOGY := {
"green_iguana":[false,1,2,0.56,0.52,0.27,["jungle","grass"],1,0,1,["arboreal","shelter"],0.35,"flat","exhibit"],
"panther_chameleon":[false,1,2,0.74,0.35,0.48,["jungle"],1,0,1,["arboreal","shelter"],0.51,"flat","exhibit"],
"tokay_gecko":[false,1,2,0.64,0.44,0.52,["jungle","leaf"],1,0,1,["arboreal","shelter"],0.46,"flat","exhibit"],
"leopard_gecko":[false,1,2,0.32,0.43,0.2,["desert"],0,0,1,["shelter","log"],0.3,"flat","exhibit"],
"ball_python":[false,1,2,0.44,0.24,0.19,["grass","jungle"],0,0,1,["shelter","log"],0.42,"flat","exhibit"],
"green_tree_python":[false,1,2,0.58,0.27,0.38,["jungle"],1,0,1,["arboreal","shelter"],0.48,"flat","exhibit"],
"red_foot_tortoise":[false,1,3,0.17,0.31,0.12,["jungle","grass"],0,1,1,["log","shelter"],0.2,"flat","exhibit"],
"amazon_milk_frog":[true,2,4,0.18,0.5,0.12,["jungle"],1,1,1,["arboreal","bath"],0.32,"flat","exhibit"],
"white_lipped_tree_frog":[true,2,4,0.21,0.6,0.14,["jungle"],1,1,1,["arboreal","bath"],0.37,"flat","exhibit"],
"dyeing_dart_frog":[true,2,4,0.29,0.69,0.29,["jungle","leaf"],0,1,1,["log","bath"],0.44,"flat","exhibit"],

"whale_shark":[false,1,4,0.18,0.571,0.15,["grass"],0,0,0,["feeder"],0.26,"flat","marine"],
"blacktip_reef_shark":[true,2,5,0.551,0.804,0.8,["grass"],0,0,0,["feeder"],0.279,"flat","marine"],
"scalloped_hammerhead":[true,2,5,0.572,0.75,0.8,["grass"],0,0,0,["feeder"],0.298,"flat","marine"],
"reef_manta":[true,2,5,0.273,0.589,0.15,["grass"],0,0,0,["feeder"],0.317,"flat","marine"],
"bottlenose_dolphin":[true,3,6,0.304,0.929,0.15,["grass"],0,0,0,["feeder"],0.336,"flat","marine"],
"dugong":[true,2,5,0.335,0.357,0.15,["grass"],0,0,0,["feeder"],0.355,"flat","marine"],
"california_sea_lion":[true,3,6,0.366,0.679,0.15,["grass"],0,0,0,["feeder"],0.374,"flat","marine"],
"ringed_seal":[false,1,4,0.397,0.536,0.15,["grass"],0,0,0,["feeder"],0.393,"flat","marine"],
"sea_otter":[true,2,5,0.428,0.457,0.15,["grass"],0,0,0,["feeder"],0.412,"flat","marine"],
"green_sea_turtle":[false,1,4,0.459,0.446,0.15,["grass"],0,0,0,["feeder"],0.431,"flat","marine"],
"hawksbill":[false,1,4,0.49,0.411,0.15,["grass"],0,0,0,["feeder"],0.45,"flat","marine"],
"ocellaris_clownfish":[true,2,5,0.521,0.257,0.15,["grass"],0,0,0,["feeder"],0.469,"flat","marine"],
"blue_tang":[true,3,6,0.552,0.339,0.15,["grass"],0,0,0,["feeder"],0.488,"flat","marine"],
"lionfish":[false,1,4,0.803,0.196,0.8,["grass"],0,0,0,["feeder"],0.507,"flat","marine"],
"threadfin_butterflyfish":[true,2,5,0.614,0.286,0.15,["grass"],0,0,0,["feeder"],0.526,"flat","marine"],
"giant_pacific_octopus":[false,1,4,0.845,0.196,0.8,["grass"],0,0,0,["feeder"],0.545,"flat","marine"],
"moon_jelly":[true,3,6,0.676,0.18,0.15,["grass"],0,0,0,["feeder"],0.564,"flat","marine"],
"mosasaurus":[false,1,4,0.887,0.804,0.8,["grass"],0,0,0,["feeder"],0.583,"flat","marine"],
"plesiosaurus":[false,1,4,0.908,0.554,0.8,["grass"],0,0,0,["feeder"],0.602,"flat","marine"],
"ichthyosaurus":[true,2,5,0.929,0.857,0.8,["grass"],0,0,0,["feeder"],0.621,"flat","marine"],

"blue_yellow_macaw":[true,3,6,0.28,0.82,0.18,["jungle","grass"],4,0,2,["feeder","log"],0.52,"flat","parrot"],
"scarlet_macaw":[true,3,6,0.33,0.86,0.2,["jungle"],4,0,2,["feeder","log"],0.59,"flat","parrot"],
"sulphur_cockatoo":[true,4,7,0.29,0.8,0.25,["grass","jungle"],3,0,2,["feeder","log"],0.48,"flat","parrot"],
"african_grey":[true,4,8,0.34,0.72,0.19,["jungle"],4,0,3,["feeder","log"],0.78,"flat","parrot"],
"toco_toucan":[true,2,4,0.46,0.68,0.24,["grass","jungle"],4,0,2,["feeder","log"],0.57,"flat","canopy"],
"indian_peafowl":[true,2,5,0.39,0.62,0.25,["grass","jungle"],1,0,2,["feeder","log"],0.42,"flat","groundbird"],
"bald_eagle":[false,1,2,0.81,0.73,0.82,["grass","alpine"],1,1,2,["feeder"],0.7,"varied","raptorbird"],
"snowy_owl":[false,1,2,0.75,0.55,0.76,["snow","alpine"],0,0,2,["feeder","log"],0.75,"flat","raptorbird"],
"barn_owl":[false,1,2,0.65,0.6,0.68,["grass","alpine"],1,0,3,["feeder"],0.84,"flat","raptorbird"],
"great_white_pelican":[true,4,8,0.24,0.66,0.18,["grass","mud"],0,3,1,["feeder","bath"],0.46,"flat","waterbird"],
"white_stork":[true,2,5,0.42,0.74,0.25,["grass","mud"],1,2,1,["feeder","bath"],0.55,"flat","waterbird"],
"north_island_kiwi":[false,1,2,0.62,0.54,0.14,["leaf","jungle"],3,0,4,["feeder","log"],0.86,"varied","groundbird"],
"pteranodon":[true,2,5,0.4,0.81,0.53,["grass","alpine"],0,1,2,["feeder"],0.62,"flat","pterosaur"],
"quetzalcoatlus":[false,1,2,0.8,0.63,0.83,["grass","alpine"],0,0,2,["feeder","log"],0.72,"flat","pterosaur"],
"rhamphorhynchus":[true,2,4,0.36,0.89,0.48,["grass","mud"],1,1,2,["feeder"],0.66,"flat","pterosaur"],
"rockhopper":[true,3,4,0.25,0.62,0.18,["snow","alpine"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"flamingo":[true,4,5,0.22,0.62,0.12,["mud","grass"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"eurasian_otter":[false,1,2,0.62,0.62,0.32,["mud","grass","leaf"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"beaver":[true,2,4,0.35,0.62,0.19,["mud","grass","leaf"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"platypus":[false,1,2,0.5,0.62,0.18,["mud","leaf"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"nile_crocodile":[false,1,2,0.8,0.62,0.9,["mud","jungle"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"american_alligator":[false,1,2,0.7,0.62,0.75,["mud","grass"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"green_anaconda":[false,1,2,0.73,0.62,0.72,["mud","jungle"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"red_ear_slider":[false,1,3,0.22,0.62,0.15,["mud","grass"],1,0,2,["log","feeder"],0.6,"flat","wet"],
"polar_bear":[false,1,2,0.85,0.62,0.81,["snow","alpine"],1,0,2,["log","feeder"],0.6,"flat","wet"],

"giant_panda":[false,1,2,0.72,0.32,0.35,["alpine","jungle"],4,0,2,["log","feeder"],0.75,"varied","forest"],
"red_panda":[false,1,2,0.65,0.48,0.17,["alpine","jungle"],4,0,3,["arboreal","feeder"],0.85,"varied","arboreal"],
"snow_leopard":[false,1,2,0.83,0.66,0.65,["alpine"],1,0,3,["log","feeder"],0.8,"varied","predator"],
"sun_bear":[false,1,2,0.65,0.58,0.48,["jungle"],4,0,2,["arboreal","log","feeder"],0.73,"varied","arboreal"],
"japanese_macaque":[true,4,8,0.36,0.68,0.35,["alpine","jungle"],3,0,2,["arboreal","ball","feeder"],0.55,"varied","arboreal"],
"bactrian_camel":[true,3,6,0.3,0.54,0.27,["desert","grass"],1,0,2,["log","feeder"],0.42,"flat","large"],
"gorilla":[true,4,7,0.55,0.4,0.47,["jungle"],3,0,3,["ball","log","feeder"],0.8,"flat","forest"],
"chimpanzee":[true,4,8,0.52,0.74,0.55,["jungle"],4,0,3,["arboreal","ball","feeder"],0.65,"varied","arboreal"],
"orangutan":[false,1,3,0.6,0.42,0.32,["jungle"],5,0,4,["arboreal","feeder"],0.85,"varied","arboreal"],
"ring_tailed_lemur":[true,4,9,0.38,0.7,0.22,["jungle","desert"],3,0,2,["arboreal","ball","feeder"],0.6,"varied","arboreal"],
"proboscis_monkey":[true,4,8,0.39,0.55,0.25,["jungle"],4,1,3,["arboreal","feeder"],0.82,"varied","arboreal"],
"tufted_capuchin":[true,4,9,0.44,0.82,0.35,["jungle"],4,0,2,["arboreal","ball","feeder"],0.6,"varied","arboreal"],
"cheetah":[true,2,4,0.58,0.83,0.4,["grass","desert"],1,0,2,["ball","feeder"],0.73,"flat","predator"],
"cape_buffalo":[true,4,8,0.48,0.46,0.64,["grass","jungle"],1,1,2,["log","feeder"],0.4,"flat","large"],
"meerkat":[true,4,10,0.3,0.78,0.22,["desert","grass"],0,0,2,["log","ball"],0.48,"flat","predator"],
"red_kangaroo":[true,3,8,0.35,0.72,0.28,["grass","desert"],1,0,2,["log","ball"],0.47,"flat","grass"],
"tree_kangaroo":[false,1,2,0.6,0.38,0.19,["jungle"],5,0,3,["arboreal","feeder"],0.85,"varied","arboreal"],
"eurasian_lynx":[false,1,2,0.73,0.57,0.45,["alpine","jungle"],3,0,2,["log","feeder"],0.8,"varied","predator"],
"cassowary":[false,1,2,0.78,0.48,0.65,["jungle"],4,0,3,["log","feeder"],0.77,"varied","forest"],
"thomson_gazelle":[true,4,10,0.25,0.78,0.15,["grass"],0,0,1,["log","feeder"],0.53,"flat","grass"],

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
	# New paints are additional suitable options, never remove legacy preferences.
	result.biomes=result.biomes.duplicate()
	if key in ["snow_leopard","moose","wolf","fox","eurasian_lynx","japanese_macaque"]:result.biomes.append("snow")
	if "jungle" in result.biomes and key not in DINOS:result.biomes.append("leaf")
	if result.guild in ["wet","large"] and "grass" in result.biomes:result.biomes.append("mud")
	return result

# 0 safe, 1 conditional (monitor), 2 forbidden. Existing predator restriction remains absolute.
static func mixing(a: String,b: String) -> Dictionary:
	if not DATA.has(a) or not DATA.has(b): return {"level":2,"reason":"未知物種"}
	var x:=ecology(a)
	var y:=ecology(b)
	if a==b:
		return {"level":0,"reason":"同類群居"} if x.group else {"level":1,"reason":"獨居領域，僅短期配對或親代照護"}
	if a in REPTILES_11 or b in REPTILES_11:return {"level":2,"reason":"展示箱個別物種管理，禁止跨物種混養"}
	if a in PHASE245 or b in PHASE245:
		if a not in PHASE245 or b not in PHASE245:return {"level":2,"reason":"海洋與陸棲需求不相容"}
		if MARINE[a].predator or MARINE[b].predator:return {"level":2,"reason":"海洋捕食風險"}
		if absf(MARINE[a].temperature-MARINE[b].temperature)>5:return {"level":2,"reason":"海水溫度需求不同"}
		if minf(DATA[a].length,DATA[b].length)*4<maxf(DATA[a].length,DATA[b].length):return {"level":2,"reason":"海洋體型差異過大"}
		return {"level":1,"reason":"監測海洋混養及資源競爭"}
	if a in PHASE244 or b in PHASE244:
		if maxf(x.aggression,y.aggression)>.65:return {"level":2,"reason":"捕食與翼展安全風險"}
		if a not in PHASE244 or b not in PHASE244:return {"level":1,"reason":"鳥園與地面動物需求不同"}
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
const PHASE242=["giant_panda","red_panda","snow_leopard","sun_bear","japanese_macaque","bactrian_camel","gorilla","chimpanzee","orangutan","ring_tailed_lemur","proboscis_monkey","tufted_capuchin","cheetah","cape_buffalo","meerkat","red_kangaroo","tree_kangaroo","eurasian_lynx","cassowary","thomson_gazelle"]
const PHASE243=["rockhopper","flamingo","eurasian_otter","beaver","platypus","nile_crocodile","american_alligator","green_anaconda","red_ear_slider","polar_bear"]
const BIRDS_244=["blue_yellow_macaw","scarlet_macaw","sulphur_cockatoo","african_grey","toco_toucan","indian_peafowl","bald_eagle","snowy_owl","barn_owl","great_white_pelican","white_stork","north_island_kiwi"]
const PTEROSAURS=["pteranodon","quetzalcoatlus","rhamphorhynchus"]
const PHASE244=BIRDS_244+PTEROSAURS
const FLIGHT={"blue_yellow_macaw":[1.15,4,38,2.8,false,"nest_box"],"scarlet_macaw":[1.18,4,42,3.0,false,"nest_box"],"sulphur_cockatoo":[0.95,4,32,2.5,false,"nest_box"],"african_grey":[0.7,4,28,2.3,false,"nest_box"],"toco_toucan":[0.9,4,30,2.1,false,"nest_box"],"indian_peafowl":[1.35,4,30,1.8,false,"ground_nest"],"bald_eagle":[2.35,6,100,3.6,false,"high_nest"],"snowy_owl":[1.62,6,64,2.8,false,"ground_nest"],"barn_owl":[1.05,4,36,2.8,true,"nest_box"],"great_white_pelican":[2.9,6,105,3.1,false,"ground_nest"],"white_stork":[2.0,6,70,3.2,false,"high_nest"],"north_island_kiwi":[0,0,0,0,true,"ground_nest"],"pteranodon":[4.0,8,180,4.2,false,"high_nest"],"quetzalcoatlus":[5.2,10,320,4.5,false,"ground_nest"],"rhamphorhynchus":[1.65,4,55,3.0,false,"high_nest"]}
const REPTILES_11=["green_iguana","panther_chameleon","tokay_gecko","leopard_gecko","ball_python","green_tree_python","red_foot_tortoise","amazon_milk_frog","white_lipped_tree_frog","dyeing_dart_frog"]
const EXHIBIT={"green_iguana":{"box":"arboreal","temperature":29,"humidity":75,"activity":"day","motion":"climb"},"panther_chameleon":{"box":"arboreal","temperature":27,"humidity":70,"activity":"day","motion":"climb"},"tokay_gecko":{"box":"arboreal","temperature":27,"humidity":75,"activity":"night","motion":"climb"},"leopard_gecko":{"box":"dry","temperature":29,"humidity":35,"activity":"night","motion":"crawl"},"ball_python":{"box":"ground","temperature":28,"humidity":65,"activity":"night","motion":"slither"},"green_tree_python":{"box":"arboreal","temperature":28,"humidity":75,"activity":"night","motion":"slither"},"red_foot_tortoise":{"box":"ground","temperature":27,"humidity":75,"activity":"day","motion":"crawl"},"amazon_milk_frog":{"box":"humid","temperature":25,"humidity":85,"activity":"night","motion":"hop"},"white_lipped_tree_frog":{"box":"humid","temperature":26,"humidity":80,"activity":"night","motion":"hop"},"dyeing_dart_frog":{"box":"humid","temperature":25,"humidity":90,"activity":"day","motion":"hop"}}
const EXTRA_MODERN=["koala"]+PHASE242+PHASE243+BIRDS_244+MARINE_MODERN+REPTILES_11
const EXTRA_DINOS=["allosaurus","dilophosaurus","iguanodon","gallimimus"]
const DINOS=["triceratops","raptor","stegosaurus","parasaurolophus","apatosaurus","brachiosaurus","trex","spinosaurus"]+NEW_DINOS+EXTRA_DINOS
const MARINE_REPTILES=["mosasaurus","plesiosaurus","ichthyosaurus"]
const MARINE_MODERN=["whale_shark","blacktip_reef_shark","scalloped_hammerhead","reef_manta","bottlenose_dolphin","dugong","california_sea_lion","ringed_seal","sea_otter","green_sea_turtle","hawksbill","ocellaris_clownfish","blue_tang","lionfish","threadfin_butterflyfish","giant_pacific_octopus","moon_jelly"]
const PHASE245=MARINE_MODERN+MARINE_REPTILES
const MARINE={"whale_shark":{"depth":6,"volume":420,"temperature":25,"salinity":35,"radius":3.8500000000000005,"air":false,"shore":false,"style":"shark","predator":false},"blacktip_reef_shark":{"depth":3,"volume":68,"temperature":26,"salinity":35,"radius":0.9075,"air":false,"shore":false,"style":"shark","predator":true},"scalloped_hammerhead":{"depth":4,"volume":150,"temperature":25,"salinity":35,"radius":1.7600000000000002,"air":false,"shore":false,"style":"shark","predator":true},"reef_manta":{"depth":4,"volume":150,"temperature":26,"salinity":35,"radius":1.9800000000000002,"air":false,"shore":false,"style":"ray","predator":false},"bottlenose_dolphin":{"depth":4,"volume":150,"temperature":22,"salinity":35,"radius":1.54,"air":true,"shore":false,"style":"cetacean","predator":false},"dugong":{"depth":3,"volume":100,"temperature":26,"salinity":35,"radius":1.4850000000000003,"air":true,"shore":false,"style":"cetacean","predator":false},"california_sea_lion":{"depth":3,"volume":86,"temperature":17,"salinity":35,"radius":1.2100000000000002,"air":true,"shore":true,"style":"seal","predator":false},"ringed_seal":{"depth":3,"volume":62,"temperature":4,"salinity":35,"radius":0.7975,"air":true,"shore":true,"style":"seal","predator":false},"sea_otter":{"depth":2,"volume":42,"temperature":12,"salinity":35,"radius":0.66,"air":true,"shore":true,"style":"otter","predator":false},"green_sea_turtle":{"depth":3,"volume":48,"temperature":25,"salinity":35,"radius":0.7150000000000001,"air":true,"shore":true,"style":"turtle","predator":false},"hawksbill":{"depth":2,"volume":35,"temperature":26,"salinity":35,"radius":0.49500000000000005,"air":true,"shore":true,"style":"turtle","predator":false},"ocellaris_clownfish":{"depth":2,"volume":10,"temperature":26,"salinity":35,"radius":0.2,"air":false,"shore":false,"style":"fish","predator":false},"blue_tang":{"depth":2,"volume":14,"temperature":26,"salinity":35,"radius":0.24750000000000003,"air":false,"shore":false,"style":"fish","predator":false},"lionfish":{"depth":2,"volume":16,"temperature":25,"salinity":35,"radius":0.264,"air":false,"shore":false,"style":"fish","predator":true},"threadfin_butterflyfish":{"depth":2,"volume":12,"temperature":26,"salinity":35,"radius":0.2,"air":false,"shore":false,"style":"fish","predator":false},"giant_pacific_octopus":{"depth":2,"volume":48,"temperature":11,"salinity":35,"radius":1.1550000000000002,"air":false,"shore":false,"style":"octopus","predator":true},"moon_jelly":{"depth":2,"volume":14,"temperature":18,"salinity":35,"radius":0.264,"air":false,"shore":false,"style":"jelly","predator":false},"mosasaurus":{"depth":7,"volume":480,"temperature":23,"salinity":35,"radius":4.4,"air":true,"shore":false,"style":"mosasaur","predator":true},"plesiosaurus":{"depth":5,"volume":210,"temperature":20,"salinity":35,"radius":2.365,"air":true,"shore":false,"style":"plesiosaur","predator":true},"ichthyosaurus":{"depth":4,"volume":125,"temperature":21,"salinity":35,"radius":1.7600000000000002,"air":true,"shore":false,"style":"ichthyosaur","predator":true}}
const PREHISTORIC=DINOS+PTEROSAURS+MARINE_REPTILES
const META={
"green_iguana":{"english":"Green iguana","scientific":"Iguana iguana","region":"中南美洲熱帶林"},
"panther_chameleon":{"english":"Panther chameleon","scientific":"Furcifer pardalis","region":"馬達加斯加林地"},
"tokay_gecko":{"english":"Tokay gecko","scientific":"Gekko gecko","region":"東南亞熱帶林"},
"leopard_gecko":{"english":"Leopard gecko","scientific":"Eublepharis macularius","region":"南亞乾燥岩地"},
"ball_python":{"english":"Ball python","scientific":"Python regius","region":"西非與中非草地林緣"},
"green_tree_python":{"english":"Green tree python","scientific":"Morelia viridis","region":"新幾內亞及澳洲熱帶林"},
"red_foot_tortoise":{"english":"Red-footed tortoise","scientific":"Chelonoidis carbonarius","region":"南美洲林地及草原"},
"amazon_milk_frog":{"english":"Amazon milk frog","scientific":"Trachycephalus resinifictrix","region":"亞馬遜雨林樹冠"},
"white_lipped_tree_frog":{"english":"White-lipped tree frog","scientific":"Nyctimystes infrafrenatus","region":"新幾內亞與澳洲北部"},
"dyeing_dart_frog":{"english":"Dyeing poison dart frog","scientific":"Dendrobates tinctorius","region":"南美洲圭亞那地盾雨林"},

"whale_shark":{"english":"Whale shark","scientific":"Rhincodon typus","region":"熱帶及暖溫帶遠洋"},
"blacktip_reef_shark":{"english":"Blacktip reef shark","scientific":"Carcharhinus melanopterus","region":"印度太平洋近岸礁區"},
"scalloped_hammerhead":{"english":"Scalloped hammerhead","scientific":"Sphyrna lewini","region":"暖海大陸棚與外海"},
"reef_manta":{"english":"Reef manta ray","scientific":"Mobula alfredi","region":"熱帶珊瑚礁及外海"},
"bottlenose_dolphin":{"english":"Common bottlenose dolphin","scientific":"Tursiops truncatus","region":"溫暖至溫帶海岸及遠洋"},
"dugong":{"english":"Dugong","scientific":"Dugong dugon","region":"印度太平洋海草床"},
"california_sea_lion":{"english":"California sea lion","scientific":"Zalophus californianus","region":"北美太平洋海岸"},
"ringed_seal":{"english":"Ringed seal","scientific":"Pusa hispida","region":"北極及亞北極海域"},
"sea_otter":{"english":"Sea otter","scientific":"Enhydra lutris","region":"北太平洋沿岸海藻林"},
"green_sea_turtle":{"english":"Green sea turtle","scientific":"Chelonia mydas","region":"熱帶及亞熱帶海草床"},
"hawksbill":{"english":"Hawksbill turtle","scientific":"Eretmochelys imbricata","region":"熱帶珊瑚礁"},
"ocellaris_clownfish":{"english":"Ocellaris clownfish","scientific":"Amphiprion ocellaris","region":"印度太平洋珊瑚礁海葵"},
"blue_tang":{"english":"Blue tang","scientific":"Paracanthurus hepatus","region":"印度太平洋珊瑚礁"},
"lionfish":{"english":"Red lionfish","scientific":"Pterois volitans","region":"印度太平洋岩礁"},
"threadfin_butterflyfish":{"english":"Threadfin butterflyfish","scientific":"Chaetodon auriga","region":"印度太平洋珊瑚礁"},
"giant_pacific_octopus":{"english":"Giant Pacific octopus","scientific":"Enteroctopus dofleini","region":"北太平洋岩礁海底"},
"moon_jelly":{"english":"Moon jelly","scientific":"Aurelia aurita","region":"近岸浮游水域"},
"mosasaurus":{"english":"Mosasaurus","scientific":"Mosasaurus hoffmannii","region":"晚白堊紀海域（推測）"},
"plesiosaurus":{"english":"Plesiosaurus","scientific":"Plesiosaurus dolichodeirus","region":"早侏羅紀海域（推測）"},
"ichthyosaurus":{"english":"Ichthyosaurus","scientific":"Ichthyosaurus communis","region":"早侏羅紀海域（推測）"},

"blue_yellow_macaw":{"english":"Blue-and-yellow macaw","scientific":"Ara ararauna","region":"南美熱帶森林"},
"scarlet_macaw":{"english":"Scarlet macaw","scientific":"Ara macao","region":"中南美熱帶森林"},
"sulphur_cockatoo":{"english":"Sulphur-crested cockatoo","scientific":"Cacatua galerita","region":"澳洲及新幾內亞林地"},
"african_grey":{"english":"African grey parrot","scientific":"Psittacus erithacus","region":"西中非森林"},
"toco_toucan":{"english":"Toco toucan","scientific":"Ramphastos toco","region":"南美林地及草原邊緣"},
"indian_peafowl":{"english":"Indian peafowl","scientific":"Pavo cristatus","region":"南亞林地與開闊地"},
"bald_eagle":{"english":"Bald eagle","scientific":"Haliaeetus leucocephalus","region":"北美河湖與海岸"},
"snowy_owl":{"english":"Snowy owl","scientific":"Bubo scandiacus","region":"北極苔原"},
"barn_owl":{"english":"Barn owl","scientific":"Tyto alba","region":"開闊草原與農地"},
"great_white_pelican":{"english":"Great white pelican","scientific":"Pelecanus onocrotalus","region":"非洲與歐亞湖泊濕地"},
"white_stork":{"english":"White stork","scientific":"Ciconia ciconia","region":"歐亞非開闊濕地"},
"north_island_kiwi":{"english":"North Island brown kiwi","scientific":"Apteryx mantelli","region":"紐西蘭北島森林"},
"pteranodon":{"english":"Pteranodon","scientific":"Pteranodon longiceps","region":"晚白堊紀北美海岸（推測）"},
"quetzalcoatlus":{"english":"Quetzalcoatlus","scientific":"Quetzalcoatlus northropi","region":"晚白堊紀北美內陸（推測）"},
"rhamphorhynchus":{"english":"Rhamphorhynchus","scientific":"Rhamphorhynchus muensteri","region":"晚侏羅紀歐洲潟湖（推測）"},
"rockhopper":{"english":"Southern rockhopper penguin","scientific":"Eudyptes chrysocome","region":"南大洋島嶼"},
"flamingo":{"english":"Greater flamingo","scientific":"Phoenicopterus roseus","region":"非洲、南歐與西南亞潟湖"},
"eurasian_otter":{"english":"Eurasian otter","scientific":"Lutra lutra","region":"歐亞河流及濕地"},
"beaver":{"english":"American beaver","scientific":"Castor canadensis","region":"北美河流與池塘"},
"platypus":{"english":"Platypus","scientific":"Ornithorhynchus anatinus","region":"澳洲東部淡水河流"},
"nile_crocodile":{"english":"Nile crocodile","scientific":"Crocodylus niloticus","region":"非洲暖水河湖"},
"american_alligator":{"english":"American alligator","scientific":"Alligator mississippiensis","region":"美國東南部淡水沼澤"},
"green_anaconda":{"english":"Green anaconda","scientific":"Eunectes murinus","region":"南美熱帶濕地"},
"red_ear_slider":{"english":"Red-eared slider","scientific":"Trachemys scripta elegans","region":"北美淡水池塘"},
"polar_bear":{"english":"Polar bear","scientific":"Ursus maritimus","region":"北極及海冰"},

"giant_panda":{"english":"Giant Panda","scientific":"Ailuropoda melanoleuca","region":"中國山地竹林"},
"red_panda":{"english":"Red Panda","scientific":"Ailurus fulgens","region":"喜馬拉雅山地森林"},
"snow_leopard":{"english":"Snow Leopard","scientific":"Panthera uncia","region":"中亞高山"},
"sun_bear":{"english":"Sun Bear","scientific":"Helarctos malayanus","region":"東南亞雨林"},
"japanese_macaque":{"english":"Japanese Macaque","scientific":"Macaca fuscata","region":"日本森林及山地"},
"bactrian_camel":{"english":"Bactrian Camel","scientific":"Camelus bactrianus","region":"中亞乾旱草原及荒漠"},
"gorilla":{"english":"Western Lowland Gorilla","scientific":"Gorilla gorilla gorilla","region":"中非低地雨林"},
"chimpanzee":{"english":"Chimpanzee","scientific":"Pan troglodytes","region":"非洲森林與林地"},
"orangutan":{"english":"Bornean Orangutan","scientific":"Pongo pygmaeus","region":"婆羅洲雨林"},
"ring_tailed_lemur":{"english":"Ring-tailed Lemur","scientific":"Lemur catta","region":"馬達加斯加乾燥森林"},
"proboscis_monkey":{"english":"Proboscis Monkey","scientific":"Nasalis larvatus","region":"婆羅洲河岸及紅樹林"},
"tufted_capuchin":{"english":"Tufted Capuchin","scientific":"Sapajus apella","region":"南美熱帶森林"},
"cheetah":{"english":"Cheetah","scientific":"Acinonyx jubatus","region":"非洲草原"},
"cape_buffalo":{"english":"Cape Buffalo","scientific":"Syncerus caffer","region":"非洲草原及林地"},
"meerkat":{"english":"Meerkat","scientific":"Suricata suricatta","region":"非洲南部乾旱地帶"},
"red_kangaroo":{"english":"Red Kangaroo","scientific":"Osphranter rufus","region":"澳洲內陸草原與半荒漠"},
"tree_kangaroo":{"english":"Lumholtz’s Tree-kangaroo","scientific":"Dendrolagus lumholtzi","region":"澳洲昆士蘭雨林"},
"eurasian_lynx":{"english":"Eurasian Lynx","scientific":"Lynx lynx","region":"歐亞森林與山地"},
"cassowary":{"english":"Southern Cassowary","scientific":"Casuarius casuarius","region":"新幾內亞及澳洲熱帶森林"},
"thomson_gazelle":{"english":"Thomson’s Gazelle","scientific":"Eudorcas thomsonii","region":"東非草原"},

"hippo":{"english":"Hippopotamus","scientific":"Hippopotamus amphibius","region":"撒哈拉以南非洲河流與草原"},
"rhino":{"english":"White rhinoceros","scientific":"Ceratotherium simum","region":"非洲草原"},
"jaguar":{"english":"Jaguar","scientific":"Panthera onca","region":"中南美洲森林"},
"tapir":{"english":"Lowland tapir","scientific":"Tapirus terrestris","region":"南美洲低地森林"},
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

const CATEGORIES=["全部","哺乳類","鳥類","草食動物","肉食動物","雜食動物","恐龍","已解鎖","未解鎖","靈長類","亞洲動物","濕地動物","爬蟲類","翼龍","鳥園","海洋動物","史前海洋爬行動物","魚類","海洋無脊椎","兩棲類","生態展示箱"]
static func diet_label(key:String)->String:
	if key=="tree_kangaroo":return "嫩葉蔬果（葉食）"
	if key=="sun_bear":return "雜食（蔬果配方）"
	if key=="cassowary":return "果食（蔬果配方）"
	return {"plant":"草食","rodent":"囓齒類獵物配方","meat":"肉食","mixed":"雜食","eucalyptus":"桉葉專食","bamboo":"竹葉專食","fruit":"蔬果專食","primate":"靈長混合飼料","fish":"魚類配方","aquatic":"水生無脊椎配方","seed":"種子配方","insect":"昆蟲配方","algae":"藻類配方","seagrass":"海草配方","plankton":"浮游生物配方"}[DATA[key].diet]
static func is_dinosaur(key:String)->bool:
	return key in DINOS
static func matches(key:String,category:int,query:String,unlocked:bool)->bool:
	var d:Dictionary=DATA[key]
	var m:Dictionary=META.get(key,{})
	var e:Dictionary=ecology(key)
	var terrain_text: String=" ".join(e.biomes.map(func(v):return {"grass":"草地 草原","jungle":"雨林 森林","desert":"沙漠 乾旱","alpine":"高山 高地","snow":"雪地 寒冷","leaf":"落葉 森林","mud":"泥土"}[v]))
	var hay: String=(terrain_text+" "+d.name+" "+key+" "+str(m.get("english",""))+" "+str(m.get("scientific",""))+" "+str(m.get("region",""))+" "+str(d.price)+" "+str(e.biomes)+" "+str(e.guild)).to_lower()
	if not query.strip_edges().is_empty() and not hay.contains(query.strip_edges().to_lower()):return false
	match category:
		1:return (key in ["bottlenose_dolphin","dugong","california_sea_lion","ringed_seal","sea_otter"]) or key not in REPTILES_11 and key not in PHASE245 and key not in PHASE244 and not is_dinosaur(key) and key not in ["ostrich","cassowary","rockhopper","flamingo","nile_crocodile","american_alligator","green_anaconda","red_ear_slider"]
		2:return key in BIRDS_244 or key in ["ostrich","cassowary","rockhopper","flamingo"]
		3:return d.diet in ["plant","eucalyptus","bamboo","seagrass","algae"] or key=="tree_kangaroo"
		4:return d.diet in ["meat","fish","insect","rodent"] or key in ["platypus","flamingo"]
		5:return d.diet in ["mixed","fruit","primate","seed"] and key!="tree_kangaroo"
		6:return is_dinosaur(key)
		7:return unlocked
		8:return not unlocked
		9:return key in PRIMATES
		10:return key in PHASE242.slice(0,6) or key in ["orangutan","proboscis_monkey","eurasian_lynx","tiger"]
		11:return key in ["great_white_pelican","white_stork"] or key in PHASE243 or key in ["capybara","hippo","tapir"]
		12:return key in ["nile_crocodile","american_alligator","green_anaconda","red_ear_slider"] or key in REPTILES_11.slice(0,7)
		13:return key in PTEROSAURS
		14:return key in PHASE244
		15:return key in PHASE245
		16:return key in MARINE_REPTILES
		17:return key in PHASE245 and MARINE[key].style in ["fish","shark","ray"]
		18:return key in ["giant_pacific_octopus","moon_jelly"]
		19:return key in REPTILES_11.slice(7)
		20:return key in REPTILES_11
	return true

const THUMB_KEYS=["ankylosaurus","apatosaurus","capybara","carnotaurus","deer","dingo","elephant","fox","giraffe","hippo","hyena","impala","jaguar","leopard","lion","moose","ostrich","oviraptor","pachycephalosaurus","parasaurolophus","raptor","rhino","spinosaurus","stegosaurus","tapir","tasmanian_devil","tiger","trex","triceratops","warthog","wild_boar","wildebeest","wolf","zebra","brachiosaurus","koala","allosaurus","dilophosaurus","iguanodon","gallimimus"]+PHASE242+PHASE243+PHASE244+PHASE245+REPTILES_11

static func thumbnail(key:String)->Texture2D:
	var i:=THUMB_KEYS.find(key)
	if i<0:return null
	var t:=AtlasTexture.new()
	t.atlas=load("res://art/reptile_atlas.png")
	t.region=Rect2((i%8)*64,(i/8)*64,64,64)
	return t

const TEMPERATURE={
"green_iguana":29,
"panther_chameleon":27,
"tokay_gecko":27,
"leopard_gecko":29,
"ball_python":28,
"green_tree_python":28,
"red_foot_tortoise":27,
"amazon_milk_frog":25,
"white_lipped_tree_frog":26,
"dyeing_dart_frog":25,

"whale_shark":25,
"blacktip_reef_shark":26,
"scalloped_hammerhead":25,
"reef_manta":26,
"bottlenose_dolphin":22,
"dugong":26,
"california_sea_lion":17,
"ringed_seal":4,
"sea_otter":12,
"green_sea_turtle":25,
"hawksbill":26,
"ocellaris_clownfish":26,
"blue_tang":26,
"lionfish":25,
"threadfin_butterflyfish":26,
"giant_pacific_octopus":11,
"moon_jelly":18,
"mosasaurus":23,
"plesiosaurus":20,
"ichthyosaurus":21,

"blue_yellow_macaw":26,
"scarlet_macaw":26,
"sulphur_cockatoo":23,
"african_grey":25,
"toco_toucan":25,
"indian_peafowl":24,
"bald_eagle":15,
"snowy_owl":3,
"barn_owl":18,
"great_white_pelican":22,
"white_stork":18,
"north_island_kiwi":15,
"pteranodon":23,
"quetzalcoatlus":24,
"rhamphorhynchus":23,
"rockhopper":5,
"flamingo":21,
"eurasian_otter":15,
"beaver":15,
"platypus":15,
"nile_crocodile":27,
"american_alligator":24,
"green_anaconda":27,
"red_ear_slider":25,
"polar_bear":2,
"giant_panda":12,"red_panda":10,"snow_leopard":3,"sun_bear":27,"japanese_macaque":13,"bactrian_camel":19,"gorilla":25,"chimpanzee":25,"orangutan":26,"ring_tailed_lemur":23,"proboscis_monkey":27,"tufted_capuchin":25,"cheetah":24,"cape_buffalo":24,"meerkat":25,"red_kangaroo":23,"tree_kangaroo":22,"eurasian_lynx":9,"cassowary":26,"thomson_gazelle":23}
const PRIMATES=["japanese_macaque","gorilla","chimpanzee","orangutan","ring_tailed_lemur","proboscis_monkey","tufted_capuchin"]
static func preferred_temperature(key:String)->float:
	return float(TEMPERATURE.get(key,20))

const CONSERVATION_FOCUS={"giant_panda":"連通山地竹林","red_panda":"維持高山樹冠與竹林","snow_leopard":"高山棲地與獵物族群","sun_bear":"東南亞森林連通","japanese_macaque":"保存森林與群體社交","bactrian_camel":"乾旱棲地與遺傳多樣性","gorilla":"低地森林與群體完整","chimpanzee":"森林及社群延續","orangutan":"婆羅洲連續樹冠","ring_tailed_lemur":"馬達加斯加森林","proboscis_monkey":"河岸林與紅樹林","tufted_capuchin":"熱帶森林結構","cheetah":"開放草原及繁殖血統","cape_buffalo":"草地水源與群體","meerkat":"乾旱棲地與群體照護","red_kangaroo":"草原與乾旱適應","tree_kangaroo":"雨林樹冠連通","eurasian_lynx":"森林連通及遮蔽","cassowary":"雨林果樹與種子傳播","thomson_gazelle":"草原遷移空間"}
