extends SceneTree
## Independently check the saved population archive against actual species lifespan.
const SPECIES=preload("res://ParkSpecies.gd").DATA
func _initialize():
 var args:=OS.get_cmdline_user_args()
 if args.is_empty():quit(1);return
 var f:=ConfigFile.new()
 if f.load(args[0])!=OK:quit(1);return
 var pop:Dictionary=f.get_value("park","population",{})
 var natural:=0
 for r:Dictionary in pop.get("history",{}).values():
  if r.get("status","")!="死亡":continue
  var limit:float=SPECIES[r.species].lifespan*lerpf(.9,1.1,r.genes.vitality)
  var verified:bool=float(r.age)+.0001>=limit
  natural+=int(verified)
  print("NATURAL30 ",JSON.stringify({"species":r.species,"id":r.id,"age":r.age,"limit":limit,"natural":verified}))
 var deaths:int=pop.get("deaths",0)
 print("AUDIT30 ",JSON.stringify({"deaths":deaths,"verified_natural":natural,"saved_day":f.get_value("park","economy",{}).get("day",0)}))
 quit(0 if natural==deaths else 1)
