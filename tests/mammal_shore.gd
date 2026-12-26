extends "res://tests/phase44.gd"

func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(2);return
 seed(470)
 for k in ["california_sea_lion","ringed_seal","sea_otter","green_sea_turtle","hawksbill"]:
  await fresh("user://shore-"+k+".cfg")
  p.sandbox=true
  var c:=build_enclosure()
  setup_tank(k,c)
  var i:=buy(k,c)
  var a:Node3D=p.animals[i]
  var uid:int=p.population.records[i].id
  var rest:=0
  var returned:=false
  var samples:=[0,0]
  var aligned:=[0,0]
  var walking:=true
  var stationary:=true
  var contact:=true
  var model:Node3D=a.get_meta("motion_model")
  for n in 1800:
   var before:Vector3=a.position
   var prev:Dictionary=p.aquarium.states.get(uid,{})
   var approaching:bool=prev.get("going_shore",false)
   var returning:bool=prev.get("returning",false)
   p.hunger[i]=100
   p.step_animal(i,.1)
   var st:Dictionary=p.aquarium.states.get(uid,{})
   var clip:String=a.get_meta("motion_semantic","")
   var delta:=a.position-before
   delta.y=0
   if clip=="bask":
    rest+=1
    if rest>3:
     var y:float=a.position.y+(model.position.y-model.get_meta("base_y"))*a.scale.y
     contact=contact and absf(y-p.aquarium.deck_height(c+Vector2i(2,1)))<.005
    stationary=stationary and delta.length()<.001 and st.get("onshore",false)
   if (approaching or returning) and delta.length()>.001:
    var idx:=int(returning)
    samples[idx]+=1
    walking=walking and clip=="walk"
    if a.basis.z.normalized().dot(delta.normalized())>.97:aligned[idx]+=1
   if rest>0 and not st.get("onshore",false) and p.aquarium.water(p.construction.cell(a.position)):
    returned=true
    break
  print(k," aligned/total ",aligned,"/",samples," rest ",rest)
  check(stationary and rest>=38,k+" stationary bask on platform")
  check(walking and samples.min()>5,k+" walk to and from shore")
  for d in 2:check(aligned[d]>=samples[d]-5 and aligned[d]>0,k+" faces travel after turn "+str(d))
  check(contact and rest>3,k+" visual rests on dry deck")
  check(absf(model.position.y-model.get_meta("base_y"))<.005,k+" no lift remains in water")
  check(returned,k+" returns to water")
 p.queue_free()
 await process_frame
 quit(int(fails>0))
