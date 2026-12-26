extends "res://tests/marine_suite.gd"
func buy(k:String,c:Vector2i,sex:String="F")->int:
 p.market.select_species(k);p.market.sex=sex;p.market.target=c
 check(p.market.buy(),k+" actual purchase "+sex)
 return p.animals.size()-1
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 await fresh("user://marine-breeding.cfg")
 p.sandbox=true
 var c:=build_enclosure();setup_tank("ocellaris_clownfish",c)
 var i:=buy("ocellaris_clownfish",c)
 var j:=buy("ocellaris_clownfish",c,"M")
 for n in [i,j]:
  p.population.records[n].age=2.0;p.population.records[n].cooldown=0.0;p.hunger[n]=100
  p.welfare.individuals[n]={"water":100.0,"energy":100.0,"health":100.0,"stress":0.0}
 var ids:Array=[p.population.records[i].id,p.population.records[j].id]
 var id:int=p.habitats.region_at(c)
 check(p.aquarium.school_partner(j,id)==i and p.aquarium.school_partner(i,id)==-1,"school follows lower stable ID only")
 check(p.aquarium.school_partner(j,id+1)==-1,"school excludes another tank")
 var old_mate:int=p.population.records[i].mate
 p.population.records[i].mate=ids[1]
 check(p.aquarium.school_partner(i,id)==j,"mate takes priority over school order")
 p.population.records[i].mate=old_mate
 check(p.market.rejection("lionfish",id)!="", "predatory mixed exhibit forbidden")
 check(p.population.compatible(i,j),"marine breeding eligibility "+str(p.welfare_scores(i))+" / "+str(p.welfare_scores(j)))
 check(p.population.conceive(i,j),"marine pair conception reserves slot")
 if not p.population.records[i].pregnancy.is_empty():
  var pending:int=p.population.pending_count()
  p.population.finish_pregnancy(i)
  check(p.population.eggs.size()==1 and p.population.pending_count()==pending,"real aquatic egg reserves capacity")
  p.population.eggs[0].remaining=.01;p.population.step(.1)
  check(p.population.records[-1].parents==ids and p.animals[-1].position.y>0,"offspring inherits parents and enters water")
 check(p.staff.build("prep"),"staff preparation room")
 p.food_supply("plankton")[c]=0
 check(p.staff.hire("keeper"),"hire actual keeper")
 for n in 1800:
  p.staff.step(.1)
  if p.food_supply("plankton").get(c,0)>0:break
 check(p.food_supply("plankton").get(c,0)>0,"keeper actually walks to feeder and refills")
 await fresh("user://marine-shore.cfg");p.sandbox=true;c=build_enclosure();setup_tank("california_sea_lion",c)
 i=buy("california_sea_lion",c)
 var shore:=false;var returned:=false
 for n in 1800:
  p.hunger[i]=100;p.step_animal(i,.1)
  var uid:int=p.population.records[i].id;var state:Dictionary=p.aquarium.states.get(uid,{})
  if state.get("onshore",false):shore=true
  elif shore and not state.get("going_shore",false) and p.aquarium.water(p.construction.cell(p.animals[i].position)):returned=true;break
 check(shore,"actual half-aquatic animal reaches shore")
 check(returned,"actual shore to water return")
 await fresh("user://marine-embryo.cfg");p.sandbox=true;c=build_enclosure();setup_tank("mosasaurus",c)
 p.research.hatchery_built=true
 check(p.research.hatch("mosasaurus","F",c),"fossil genome produces aquatic embryo")
 if not p.population.eggs.is_empty():
  check(p.population.eggs[0].get("marine_embryo",false) and not p.population.egg_nodes.has(p.population.eggs[0].child.id),"no fictitious terrestrial egg")
  p.population.eggs[0].remaining=.01;p.population.step(.1)
  check(p.population.records[-1].species=="mosasaurus" and p.animals[-1].position.y>0,"prehistoric marine juvenile remains in water")
 p.queue_free();await process_frame;print("Phase 44: %d failures"%fails);quit(1 if fails else 0)
