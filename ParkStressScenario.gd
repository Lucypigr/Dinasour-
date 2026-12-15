extends RefCounted
## Deterministic isolated mixed-habitat benchmark. Never call on a player save.
static func build(p:Node,tier:int)->bool:
 if not p.save_path.begins_with("user://phase26-"):print("FIXTURE FAILED line 4");return false
 p.sandbox=true;p.cash=1000000
 if tier>0:
  if not p.expand_park(tier):print("FIXTURE FAILED line 7");return false
  p.capacity.set_experimental(true)
 var d:RefCounted=p.construction
 var count:int=p.capacity.animal_limit()
 var plots:int=[4,8,12][tier]
 var cells:Array[Vector2i]=[]
 var cols:int=[2,4,4][tier]
 var rows:=ceili(float(plots)/cols)
 var spacing_x:int=[10,13,20][tier]
 var spacing_z:int=[10,19,30][tier]
 if not d.commit(d.path_preview(Vector2i(6,1),Vector2i(6,1+(rows-1)*spacing_z)),p.cash):return false
 for z in rows:
  var road:=Vector2i(6,1+z*spacing_z)
  for x in cols:
   var c:=Vector2i(7+x*spacing_x,2+z*spacing_z)
   var end:=Vector2i(c.x+7,c.y-1)
   if not d.commit(d.path_preview(road,end),p.cash):return false
   road=end
   var corners:=[c,c+Vector2i(8,0),c+Vector2i(8,8),c+Vector2i(0,8)]
   for j in 4:
    if not d.commit(d.fence_preview(corners[j],corners[(j+1)%4]),p.cash):return false
   if not d.commit(d.gate_preview(d.edge_center(Vector3i(c.x,c.y,0))),p.cash):return false
   cells.append(c)
 p.habitats.rebuild();p.reconcile_habitats();p.staff.reconcile();p.guests.reconcile()
 for i in cells.size():
  var c:=cells[i]
  if i%4==1:
   if not p.wetland.edit(c+Vector2i(3,3),"shallow",true):print("FIXTURE FAILED line 30");return false
   p.wetland.place(c+Vector2i(2,1),"fish_feeder")
  elif i%4==2:
   if not p.aviary.build_wall(c,"metal_mesh") or not p.aviary.build_roof(c,"dome") or not p.aviary.build_door(c,"double"):print("FIXTURE FAILED line 33");return false
  elif i%4==3:
   if not p.aquarium.preset(c,"reef"):print("FIXTURE FAILED line 35");return false
  else:
   p.welfare.facilities[c+Vector2i(2,1)]="water"
 for i in range(count-p.animals.size()):
  var j:=i%cells.size()
  var c:=cells[j]
  var k:String=["deer","flamingo","blue_yellow_macaw","blue_tang"][j%4]
  var r:Dictionary=p.population.founder(p.population.next_id,"Benchmark "+str(i),"F" if i%2==0 else "M",6.0,.5,k)
  p.population.next_id+=1;p.population.records.append(r)
  p.append_individual(r,d.cell_world(c+Vector2i(1+i%5,1+i%5)),true)
 p.population_changed()
 p.staff.build("prep");p.staff.build("rest")
 for i in p.capacity.staff_limit():p.staff.hire(["keeper","vet","cleaner","mechanic"][i%4])
 for i in p.capacity.guest_limit():
  if p.guests.spawn(false).is_empty():print("FIXTURE FAILED line 49");return false
 p.construction_view.rebuild();p.construction_view.show_facilities(p.welfare.facilities)
 p.camera_control.center=d.cell_world(Vector2i(7+(cols-1)*spacing_x/2,2+(rows-1)*spacing_z/2))
 p.camera_control.overview_size=36.0+float(tier)*24.0;p.set_view(false)
 return p.animals.size()==count and p.staff.workers.size()==p.capacity.staff_limit() and p.visitors.size()==p.capacity.guest_limit()
