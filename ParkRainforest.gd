extends Node3D
## Paid modular enclosure overlays on the existing habitat/road topology.
const S=preload("res://ParkSpecies.gd")
const TYPES={"ground":["地棲展示箱",28,70,1.65],"arboreal":["樹棲展示箱",28,75,2.65],"humid":["潮濕展示箱",26,85,2.25],"dry":["乾燥展示箱",29,35,1.65],"hall":["熱帶雨林館",27,78,5.0]}
const EQUIPMENT={"heat":"加熱","mist":"加濕","vent":"通風","light":"照明"}
const MAX_CELLS=256
var park:Node
var rooms:Dictionary={}
var canopies:Dictionary={}
var cell_rooms:Dictionary={}
var glass_edges:Dictionary={}
var solids:=Node3D.new()
var roofs:=Node3D.new()
var roof_mode:=0 # automatic, hidden, shown (overview only)
var update_clock:=0.0
var hidden:Dictionary={}
var branch_cells:Dictionary={}
func _init(p:Node):park=p
func _ready():
 add_child(solids);add_child(roofs)
func region(c:Variant)->int:return park.habitats.region_at(c) if c is Vector2i else -1
func room_for(id:int)->Variant:
 for c in rooms:
  if region(c)==id:return c
 return null
func cost(cells:int,kind:String)->int:return cells*(24 if kind=="hall" else 18)+85
func total_cells()->int:return cell_rooms.size()+canopies.size()
func charge(amount:int)->bool:
 if park.crisis.closed() or park.cash<amount or not park.economy.allows("build",amount):return false
 park.cash-=amount;park.ledger[2]+=amount;return true
func valid_room(id:int,kind:String)->bool:
 if not park.habitats.usable(id):return false
 var r:Dictionary=park.habitats.regions[id]
 if r.cells.size()<4 or r.cells.size()>MAX_CELLS:return false
 for c in r.cells:
  if park.construction.decks.has(park.construction.upper_node(c)) or not park.construction.flat_cell(c) or park.aquarium.occupied(c) or park.aviary.roofs.has(c) or park.aviary.props.has(c):return false
  if kind!="hall" and park.construction.wet_cells.has(c):return false
 return not r.entries.is_empty()
func register_box(c:Variant,kind:String,prepaid:=false)->bool:
 if not TYPES.has(kind) or not c is Vector2i:return false
 var id:=region(c)
 if not valid_room(id,kind) or room_for(id)!=null:return false
 var cells:Array=park.habitats.regions[id].cells
 if total_cells()+cells.size()>MAX_CELLS:return false
 for i in park.animals.size():
  if not park.relocated[i] or park.crisis.home_id(i)!=id:continue
  var k:String=park.population.records[i].species
  if kind!="hall" and (not S.EXHIBIT.has(k) or S.EXHIBIT[k].box!=kind):return false
  if kind=="hall" and S.EXHIBIT.has(k):return false
 for egg in park.population.eggs:
  if egg.relocated and region(park.construction.cell(egg.position))==id:
   var k:String=egg.child.species
   if (kind=="hall" and S.EXHIBIT.has(k)) or (kind!="hall" and (not S.EXHIBIT.has(k) or S.EXHIBIT[k].box!=kind)):return false
 if not prepaid and not charge(cost(cells.size(),kind)):return false
 var t:Array=TYPES[kind]
 rooms[c]={"kind":kind,"cells":cells.duplicate(),"temperature":float(t[1]),"humidity":float(t[2]),"target_t":float(t[1]),"target_h":float(t[2]),"heat":true,"mist":kind!="dry","vent":true,"light":true,"condition":100.0}
 reconcile()
 return true
func rejection(key:String,id:int,exclude:int=-1)->String:
 var anchor:Variant=room_for(id)
 if S.EXHIBIT.has(key):
  if anchor==null or rooms[anchor].kind!=S.EXHIBIT[key].box:return "此物種需要"+TYPES[S.EXHIBIT[key].box][0]
  # Existing population space and mixing checks continue after this check.
 elif anchor!=null and rooms[anchor].kind!="hall":return "大型動物不可安置於生態展示箱"
 return ""
func topology_cost()->int:
 var count:=canopies.size()
 var used:Dictionary={}
 var total:=0
 for a in rooms:
  var id:=region(a)
  if not valid_room(id,rooms[a].kind) or used.has(id):return -1
  used[id]=true
  var cells:Array=park.habitats.regions[id].cells
  for c in rooms[a].cells:
   if not cells.has(c):return -1 # protect occupied enclosure, remove shell first
  count+=cells.size()
  total+=(cells.size()-rooms[a].cells.size())*(24 if rooms[a].kind=="hall" else 18)
 for c in canopies:
  if not park.construction.paths.has(c):return -1
 return total if count<=MAX_CELLS else -1
func glass(e:Vector3i)->bool:return glass_edges.has(e)
func occupied(c:Vector2i)->bool:return cell_rooms.has(c) or canopies.has(c)
func reconcile():
 cell_rooms.clear();glass_edges.clear();branch_cells.clear()
 for a in rooms.keys():
  var id:=region(a)
  if not valid_room(id,rooms[a].kind):continue
  var r:Dictionary=rooms[a]
  r.cells=park.habitats.regions[id].cells.duplicate()
  for c in r.cells:cell_rooms[c]=a
  for e in park.aviary.edges(id):glass_edges[e]=a
  var spots:Array=r.cells.filter(func(c):return not park.habitats.regions[id].entries.has(c) and not park.welfare.facilities.has(c) and not park.habitat_art.items.has(c))
  spots.sort_custom(func(a,b):return a.x<b.x or a.x==b.x and a.y<b.y)
  if not spots.is_empty():
   branch_cells[spots[-1]]=a
   if r.kind=="hall":
    for n in range(4,spots.size(),12):branch_cells[spots[n]]=a
 draw()
 if park.ecology!=null:park.ecology.invalidate()
func edit(c:Variant,action:String)->bool:
 if not c is Vector2i:return park.habitat_art.fail("請先點選實際棲地或公共步道")
 var a:Variant=cell_rooms.get(c)
 if TYPES.has(action):
  if not register_box(c,action):return park.habitat_art.fail("需有獨立可達的封閉棲地、相容動物及足夠預算")
 elif action=="canopy":
  if not park.guests.reachable.has(c) or not park.construction.paths.has(c) or canopies.has(c) or total_cells()>=MAX_CELLS:return park.habitat_art.fail("請選可達公共道路空格")
  if not park.habitats.DIRECTIONS.any(func(d):return cell_rooms.has(c+d) or canopies.has(c+d)):return park.habitat_art.fail("屋頂需連接雨林館、展示箱或既有屋頂")
  if not charge(28):return park.habitat_art.fail("資金不足")
  canopies[c]=true;draw()
 elif action=="remove":
  if canopies.has(c):canopies.erase(c);draw()
  elif a!=null:
   var id:=region(a)
   for i in park.animals.size():
    if park.crisis.home_id(i)==id and S.EXHIBIT.has(park.population.records[i].species):return park.habitat_art.fail("先轉移展示箱動物")
   for egg in park.population.eggs:
    if egg.relocated and region(park.construction.cell(egg.position))==id:return park.habitat_art.fail("先等待孵化")
   rooms.erase(a);reconcile()
  else:return false
 elif action=="roof":
  roof_mode=(roof_mode+1)%3
 elif a!=null:
  var r:Dictionary=rooms[a]
  if EQUIPMENT.has(action):
   r[action]=not r[action]
   if action=="light":draw()
  elif action=="warm":r.target_t=clampf(r.target_t+1,16,36)
  elif action=="cool":r.target_t=clampf(r.target_t-1,16,36)
  elif action=="moist":r.target_h=clampf(r.target_h+5,25,95)
  elif action=="dry_air":r.target_h=clampf(r.target_h-5,25,95)
  else:return false
 else:return park.habitat_art.fail("請選已建造的場館")
 park.guests.refresh_views()
 return park.habitat_art.finish("雨林館／展示箱已更新")
func step(dt:float):
 if rooms.is_empty():return
 update_clock+=dt
 if update_clock<1:return
 var elapsed:=update_clock;update_clock=0
 var night:bool=park.economy.day_time>park.economy.DAY_SECONDS*.65
 for a in rooms:
  var r:Dictionary=rooms[a]
  var dynamic:bool=park.climate!=null and park.climate.active()
  var outdoor:float=park.climate.temp if dynamic else 20.0 if night else 24.0
  var outside_h:float=park.climate.humidity if dynamic else 52.0
  var power:float=clampf(r.condition/100.0,0,1)
  var temp:float=lerpf(outdoor,r.target_t,power) if r.heat else outdoor
  var humidity:float=lerpf(outside_h,r.target_h,power) if r.mist or r.vent and r.kind=="dry" else outside_h
  if not r.vent:humidity=minf(100,humidity+12)
  r.temperature=move_toward(r.temperature,temp,elapsed*.12)
  r.humidity=move_toward(r.humidity,humidity,elapsed*.4)
  r.condition=maxf(0,r.condition-elapsed*.025*(1+float(r.heat)+float(r.mist)))
func score(i:int)->float:
 var k:String=park.population.records[i].species
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var a:Variant=cell_rooms.get(c)
 if a==null:return 20.0 if S.EXHIBIT.has(k) else 100.0
 var r:Dictionary=rooms[a]
 var profile:Dictionary=S.EXHIBIT.get(k,{"temperature":S.TEMPERATURE.get(k,23),"humidity":68 if "jungle" in S.ecology(k).biomes else 50})
 var value:=100.0-absf(r.temperature-float(profile.temperature))*7-absf(r.humidity-float(profile.humidity))*.65
 if not r.vent:value-=18
 if not r.light:value-=12
 return clampf(value,0,100)
func service_target(c:Vector2i)->bool:return rooms.has(c) and rooms[c].condition<75 and park.staff.serviceable(c)
func maintain(c:Vector2i):
 if rooms.has(c):rooms[c].condition=100.0;park.ecology.invalidate()
func upkeep()->int:
 var result:=ceili(canopies.size()/8.0)
 for a in rooms:
  var r:Dictionary=rooms[a];result+=ceili(r.cells.size()/6.0)+int(r.heat)+int(r.mist)+int(r.vent)+int(r.light)
 return result
func awake(k:String)->bool:
 return (S.EXHIBIT[k].activity=="night")== (park.economy.day_time>park.economy.DAY_SECONDS*.65)
func leisure(i:int)->bool:
 var k:String=park.population.records[i].species
 if not S.EXHIBIT.has(k):return false
 var b=park.brains[i]
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var a:Variant=cell_rooms.get(c)
 if a==null:return false
 if not awake(k):
  # Seek the actual shelter/branch before hiding; essential needs already won.
  for spot in branch_cells:
   if branch_cells[spot]==a and c!=spot:
    park.plan_goal(i,"explore",spot)
    if b.intent=="explore":b.activity="hide";return true
  b.intent="idle";b.state="active";b.remaining=3.0;b.activity="relax";return true
 if b.rng.randf()<.45:
  for spot in branch_cells:
   if branch_cells[spot]==a and spot!=c:
    park.plan_goal(i,"explore",spot)
    if b.intent=="explore":b.activity="browse";return true
 return false
func motion_clip(i:int,clip:String)->String:
 if i>=park.population.records.size():return clip
 var k:String=park.population.records[i].species
 if not S.EXHIBIT.has(k):return clip
 var p:Dictionary=S.EXHIBIT[k]
 if clip in ["walk","run"]:
  if p.motion=="hop":return "hop"
  if p.motion=="slither":return "slither"
  if p.motion=="climb" and branch_cells.has(park.construction.cell(park.animals[i].position)):return "climb"
 if clip in ["idle","rest"] and park.eating[i]<=0:
  return "hide" if not awake(k) else "bask" if p.motion!="hop" else clip
 return clip
func pose(i:int,active:String,_dt:float)->float:
 var k:String=park.population.records[i].species
 if not S.EXHIBIT.has(k):return 0.0
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var p:Dictionary=S.EXHIBIT[k]
 var anim:String=park.players[i].current_animation
 var uid:int=park.population.records[i].id
 hidden[uid]=anim=="hide" and branch_cells.has(c)
 if anim=="hide":park.actions[i]="躲藏休息"
 elif anim=="bask":park.actions[i]="曬暖休息"
 elif anim=="hop":park.actions[i]="跳躍移動"
 elif anim=="slither":park.actions[i]="蜿蜒移動"
 elif anim=="climb":park.actions[i]="攀爬枝條"
 if anim=="hop":return absf(sin(park.elapsed*6.0))*maxf(.05,S.DATA[k].length*.45)
 if branch_cells.has(c) and p.box in ["arboreal","humid"] and active not in ["water","food"] and park.eating[i]<=0 and park.brains[i].intent not in ["food","water","rest"]:return .65
 return 0.0
func visibility(i:int)->float:return .12 if hidden.get(park.population.records[i].id,false) else 1.0
func details(c:Variant)->String:
 if c is Vector2i and canopies.has(c):return "室內公共步道｜遊客沿原有道路通行"
 var a:Variant=cell_rooms.get(c) if c is Vector2i else null
 if a==null:return "雨林館／展示箱｜點選封閉棲地建造；點選相鄰道路加設透明屋頂。"
 var r:Dictionary=rooms[a]
 return "%s｜%d 格｜%.1f°C／%.0f%% RH（設定 %.0f°C／%.0f%%）｜設備 %.0f%%\n%s"%[TYPES[r.kind][0],r.cells.size(),r.temperature,r.humidity,r.target_t,r.target_h,r.condition,"・".join(EQUIPMENT.keys().map(func(k):return EQUIPMENT[k]+("開" if r[k] else "關")))]
func _process(_dt:float):
 roofs.visible=roof_mode!=1 and (roof_mode==2 or park.camera_control.overview_size>=11.0) and not park.watching and not park.habitat_mode and park.build_mode.is_empty() and not park.habitat_art.active
func add_box(arr:Array,p:Vector3,size:Vector3):arr.append(Transform3D(Basis.from_scale(size),p))
func batch(parent:Node3D,items:Array,color:Color,transparent:=false):
 if items.is_empty():return
 var m:PrimitiveMesh=BoxMesh.new()
 if color==Color("4c914b") or color==Color("777974"):
  m=SphereMesh.new();m.radial_segments=8;m.rings=4;m.radius=.5;m.height=1
 else:m.size=Vector3.ONE
 var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=.58
 if transparent:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.material=mat
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=m;mm.instance_count=items.size()
 for j in items.size():mm.set_instance_transform(j,items[j])
 var node:=MultiMeshInstance3D.new();node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;parent.add_child(node)
func draw():
 if not is_instance_valid(solids):return
 for parent in [solids,roofs]:
  for n in parent.get_children():parent.remove_child(n);n.queue_free()
 var frame:Array=[];var walls:Array=[];var cap:Array=[];var top:Array=[];var substrate:Array=[];var sand:Array=[];var wood:Array=[];var leaves:Array=[];var rocks:Array=[];var water:Array=[];var devices:Array=[];var lights:Array=[]
 for e in glass_edges:
  var r:Dictionary=rooms[glass_edges[e]];var h:float=TYPES[r.kind][3];var p:Vector3=park.construction.edge_center(e)
  var along:=Vector3.RIGHT if e.z==0 else Vector3.BACK
  for side in [-1,1]:add_box(frame,p+along*side*.98+Vector3.UP*h*.5,Vector3(.06,h,.06))
  add_box(frame,p+Vector3.UP*(h-.04),Vector3(.07,.08,.07)+along*1.95)
  if not park.construction.gates.has(e):add_box(walls,p+Vector3.UP*h*.5,Vector3(.025,h-.12,.025)+along*1.92)
 for c in cell_rooms:
  var r:Dictionary=rooms[cell_rooms[c]];var h:float=TYPES[r.kind][3]
  var p:Vector3=park.construction.cell_world(c)
  add_box(sand if r.kind=="dry" else substrate,p+Vector3.UP*.028,Vector3(1.98,.035,1.98))
  var q:=p+Vector3.UP*h
  add_box(top,q,Vector3(1.94,.024,1.94))
  for side in [-1,1]:
   add_box(cap,q+Vector3.RIGHT*.97*side,Vector3(.06,.07,2))
   add_box(cap,q+Vector3.BACK*.97*side,Vector3(2,.07,.06))
  if c==cell_rooms[c]:
   add_box(devices,p+Vector3(.65,.25,-.68),Vector3(.38,.5,.38))
   if r.light:add_box(lights,p+Vector3(0,h-.18,0),Vector3(.72,.09,.23))
  if branch_cells.has(c):
   add_box(wood,p+Vector3(.0,.58,.0),Vector3(1.6,.12,.25))
   add_box(wood,p+Vector3(-.65,.3,0),Vector3(.18,.6,.18))
   add_box(wood,p+Vector3(.65,.3,0),Vector3(.18,.6,.18))
   add_box(rocks,p+Vector3(.45,.15,.55),Vector3(.55,.30,.52))
   add_box(leaves,p+Vector3(-.55,.7,-.5),Vector3(.52,.52,.5))
   if r.kind=="humid" or r.kind=="hall":add_box(water,p+Vector3(.5,.065,-.52),Vector3(.65,.05,.55))
 for c in canopies:
  var p:Vector3=park.construction.cell_world(c)
  var q:=p+Vector3.UP*5
  add_box(top,q,Vector3(1.94,.025,1.94))
  for side in [-1,1]:
   add_box(cap,q+Vector3.RIGHT*.97*side,Vector3(.06,.07,2))
   add_box(cap,q+Vector3.BACK*.97*side,Vector3(2,.07,.06))
   add_box(frame,p+Vector3(side*.96,2.5,.96),Vector3(.08,5,.08))
  for d in park.habitats.DIRECTIONS:
   var n:Vector2i=c+d
   if canopies.has(n) or cell_rooms.has(n):continue
   var point:=p+Vector3(d.x,2.5,d.y)
   var along:=Vector3.RIGHT if d.y!=0 else Vector3.BACK
   # Open doors at real road ends and service entrances; no simulated teleport.
   for side in [-1,1]:add_box(frame,point+along*.96*side,Vector3(.07,5,.07))
   if not park.guests.reachable.has(n) and not park.guests.facilities.has(n):
    add_box(walls,point,Vector3(.022,4.84,.022)+along*1.92)
 batch(solids,frame,Color("5b7772"));batch(solids,walls,Color(.65,.88,.84,.16),true)
 batch(solids,substrate,Color("615947"));batch(solids,sand,Color("c4ac76"));batch(solids,wood,Color("8c6240"));batch(solids,leaves,Color("4c914b"));batch(solids,rocks,Color("777974"));batch(solids,water,Color("62b3af"));batch(solids,devices,Color("81989c"));batch(solids,lights,Color("f9e9b2"))
 batch(roofs,cap,Color("72908a"));batch(roofs,top,Color(.74,.94,.90,.19),true)
func snapshot()->Dictionary:return {"rooms":rooms.duplicate(true),"canopies":canopies.duplicate(),"roof_mode":roof_mode}
func restore(value:Variant):
 rooms.clear();canopies.clear();hidden.clear()
 if value is Dictionary:
  var saved:Variant=value.get("rooms",{})
  if saved is Dictionary:
   for a in saved:
    var r:Variant=saved[a]
    if not a is Vector2i or not r is Dictionary or not TYPES.has(r.get("kind")) or not valid_room(region(a),r.kind) or room_for(region(a))!=null:continue
    var cells:Array=park.habitats.regions[region(a)].cells
    if rooms.values().reduce(func(n,v):return n+v.cells.size(),0)+cells.size()>MAX_CELLS:continue
    var t:Array=TYPES[r.kind]
    var data:Dictionary={"kind":r.kind,"cells":cells.duplicate(),"temperature":float(t[1]),"humidity":float(t[2]),"target_t":float(t[1]),"target_h":float(t[2]),"condition":100.0}
    for k in ["temperature","target_t","humidity","target_h","condition"]:
     if r.get(k) is float or r.get(k) is int:data[k]=clampf(r[k],0,100)
    for k in EQUIPMENT:data[k]=r.get(k,k!="mist" or r.kind!="dry")==true
    rooms[a]=data
  var paths:Variant=value.get("canopies",{})
  if paths is Dictionary:
   for c in paths:
    if c is Vector2i and park.construction.paths.has(c) and canopies.size()+rooms.values().reduce(func(n,v):return n+v.cells.size(),0)<MAX_CELLS:canopies[c]=true
  roof_mode=clampi(int(value.get("roof_mode",0)),0,2) if value.get("roof_mode",0) is int else 0
 reconcile()
