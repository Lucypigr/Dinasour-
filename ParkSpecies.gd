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
