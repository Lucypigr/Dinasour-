extends RefCounted
## Gameplay ranges, not veterinary limits. The species catalog and ECOLOGY_SOURCES
## establish the qualitative biomes; extinct taxa are always speculative.
const S=preload("res://ParkSpecies.gd")
const BASE={"hippo":25,"capybara":24,"wolf":11,"deer":14,"fox":14,"lion":25,"tiger":22,"elephant":25,"giraffe":25,"zebra":23,"triceratops":21,"apatosaurus":24,"brachiosaurus":25,"stegosaurus":21,"trex":22,"raptor":22,"parasaurolophus":21,"spinosaurus":26,"rhino":24,"jaguar":26,"tapir":25,"moose":5,"wildebeest":23,"impala":24,"warthog":24,"leopard":24,"hyena":24,"ostrich":24,"dingo":22,"tasmanian_devil":16,"wild_boar":16,"ankylosaurus":21,"carnotaurus":23,"pachycephalosaurus":21,"oviraptor":23,"koala":20,"allosaurus":22,"dilophosaurus":23,"iguanodon":22,"gallimimus":22}
const COLD=["moose","polar_bear","snow_leopard","snowy_owl","rockhopper","ringed_seal","sea_otter","giant_pacific_octopus","eurasian_lynx","red_panda","wolf","giant_panda"]
const DRY=["lion","giraffe","zebra","rhino","wildebeest","impala","warthog","hyena","ostrich","dingo","bactrian_camel","cheetah","meerkat","red_kangaroo","thomson_gazelle","leopard_gecko"]
const HUMID=["hippo","capybara","jaguar","tapir","sun_bear","gorilla","chimpanzee","orangutan","proboscis_monkey","tufted_capuchin","tree_kangaroo","cassowary","blue_yellow_macaw","scarlet_macaw","african_grey","toco_toucan","nile_crocodile","american_alligator","green_anaconda","green_iguana","panther_chameleon","tokay_gecko","green_tree_python","red_foot_tortoise","amazon_milk_frog","white_lipped_tree_frog","dyeing_dart_frog"]
static func profile(key:String)->Dictionary:
 var ideal:float=float(S.TEMPERATURE.get(key,BASE.get(key,21)))
 var cold:=key in COLD
 var dry:=key in DRY
 var humid:=key in HUMID
 var marine:=S.MARINE.has(key)
 var exhibit:=S.EXHIBIT.has(key)
 var span_cold:=16.0 if cold else 12.0 if dry else 8.0 if humid else 13.0
 var span_heat:=9.0 if cold else 13.0 if dry else 11.0
 var rh:=float(S.EXHIBIT.get(key,{}).get("humidity",76 if humid else 35 if dry else 55))
 if marine:span_cold=4.0;span_heat=4.0
 if exhibit:span_cold=5.0;span_heat=5.0
 return {"ideal":ideal,"low":ideal-span_cold,"high":ideal+span_heat,"humidity":rh,"humidity_span":20.0 if exhibit or humid else 35.0,"shade":.85 if cold or humid or exhibit else .55 if dry else .40,"water":marine,"speculative":key in S.PREHISTORIC}
