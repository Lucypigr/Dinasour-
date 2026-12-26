extends Node3D
## Stable grid/edge IDs, conservative flight corridors. Geometry changes invalidate
## cached corridors and return occupants safely before any new flight begins.
const SPEC=preload("res://ParkSpecies.gd")
const ART=preload("res://ParkFormalArt.gd")
const WALLS={"wood_mesh":[4.0,7,"木網圍欄"],"metal_mesh":[6.0,11,"金屬網圍欄"],"reinforced":[10.0,18,"強化翼龍圍欄"]}
const ROOFS={"mesh":[4.0,4,"網狀屋頂"],"glass":[6.0,7,"玻璃穹頂"],"dome":[10.0,11,"翼龍穹頂"]}
const DOORS={"double":[26,"雙重防逃入口"],"keeper":[32,"員工專用入口"]}
# name, price, top height, existing licensed model, food, capacity/wing class
const PROPS={
 "small_perch":["小型棲木",14,1.15,"world/log","",1.4],
 "large_perch":["大型棲木",23,1.65,"nature/log_large","",3.0],
 "high_roost":["高空停靠架",36,2.45,"nature/log_large","",3.0],
 "branch_platform":["樹枝平台",28,1.8,"nature/stump_roundDetailed","",2.4],
 "parrot_puzzle":["鸚鵡益智玩具",22,1.25,"platformer/crate","seed",1.4],
 "hanging_forage":["吊掛覓食器",24,1.7,"survival/box-open","seed",1.4],
 "fruit_rack":["果實餵食架",20,1.45,"survival/box-open","fruit",1.5],
 "seed_feeder":["種子餵食器",18,1.1,"survival/box-open","seed",1.5],
 "insect_feeder":["昆蟲餵食器",18,.3,"survival/box-open","insect",2.2],
 "raptor_feed":["猛禽餵食平台",33,1.45,"nature/stump_roundDetailed","meat",5.5],
 "nest_box":["樹洞巢箱",25,1.55,"platformer/crate","",1.8],
 "high_nest":["高架巢穴",38,2.1,"nature/stump_roundDetailed","",5.5],
 "ground_nest":["地面隱蔽巢穴",18,.2,"nature/cliff_cave_rock","",5.5],
 "bird_bath":["鳥類浴池",19,.18,"nature/pot_large","",2.0],
 "ptero_ledge":["翼龍岩壁休息台",42,2.5,"world/rock_tallB","",5.5],
 "ptero_platform":["大型翼龍停棲台",58,3.1,"nature/bridge_woodNarrow","",5.5],
 "high_walk":["高架鳥園觀景步道",40,1.45,"nature/bridge_woodNarrow","",0.0]
}
const THEMES={
 "rainforest":["熱帶雨林鳥園","wood_mesh","mesh",["small_perch","fruit_rack","nest_box"]],
 "raptors":["猛禽岩山鳥園","metal_mesh","glass",["high_roost","raptor_feed","high_nest"]],
 "wetbirds":["濕地水鳥園","metal_mesh","glass",["bird_bath","large_perch","ground_nest"]],
 "prehistoric":["史前翼龍研究園區","reinforced","dome",["ptero_ledge","ptero_platform","high_nest"]]
}
const LIMIT=256
var park:Node
var walls:Dictionary={}
var roofs:Dictionary={}
var doors:Dictionary={}
var props:Dictionary={}
var states:Dictionary={}
var reservations:Dictionary={}
var cache:Dictionary={}
var structures:Dictionary={}
var cooldown:Dictionary={}
var flights:=0
var landings:=0
var meals:=0
var hint_seen:=false
var root:Node3D
func _init(p:Node):park=p
func _ready():
 root=Node3D.new();add_child(root)
func region(c:Variant)->int:
 return park.habitats.region_at(c) if c is Vector2i else -1
func edges(id:int)->Array:
 var out:Array=[]
 if not park.habitats.usable(id):return out
 for c:Vector2i in park.habitats.regions[id].cells:
  for d:Vector2i in park.habitats.DIRECTIONS:
   if region(c+d)!=id:
    var e:Vector3i=park.habitats.edge(c,c+d)
    if not out.has(e):out.append(e)
 return out
func charge(cost:int)->bool:
 if park.crisis.closed() or park.cash<cost or not park.economy.allows("build",cost):return false
 park.cash-=cost;park.ledger[2]+=cost
 return true
func finish(msg:String)->bool:
 invalidate();draw();park.population.reconcile_nests();park.guests.refresh_views()
 return park.habitat_art.finish(msg)
func fail(msg:String)->bool:return park.habitat_art.fail(msg)
func build_wall(c:Variant,kind:String)->bool:
 var id:=region(c);var boundary:=edges(id)
 if boundary.is_empty() or not WALLS.has(kind) or park.rainforest.room_for(id)!=null:return fail("先建造有道路入口的封閉棲地")
 var cost:=0
 for e in boundary:
  if walls.get(e)!=kind:cost+=int(WALLS[kind][1])
 if not charge(cost):return fail("建設預算不足")
 for e in boundary:walls[e]=kind
 return finish("鳥園框架已更新")
func build_roof(c:Variant,kind:String)->bool:
 var id:=region(c)
 if not park.habitats.usable(id) or not ROOFS.has(kind) or park.rainforest.room_for(id)!=null:return fail("先選擇封閉棲地")
 var cells:Array=park.habitats.regions[id].cells
 if cells.any(func(v):return park.construction.decks.has(park.construction.upper_node(v))):return fail("棲地上方已有高架道路")
 if cells.size()>park.capacity.scaled_limit(LIMIT) or roofs.size()+cells.size()-cells.filter(func(v):return roofs.has(v)).size()>park.capacity.scaled_limit(LIMIT):return fail("已達園區屋頂格數上限")
 var cost:=0
 for v in cells:
  if roofs.get(v)!=kind:cost+=int(ROOFS[kind][1])
 if not charge(cost):return fail("建設預算不足")
 for v in cells:roofs[v]=kind
 return finish("鳥園屋頂已更新")
func build_door(c:Variant,kind:String)->bool:
 var id:=region(c)
 if not DOORS.has(kind):return false
 var gate_edges:Array=edges(id).filter(func(e):return park.construction.gates.has(e))
 if gate_edges.is_empty():return fail("先連接道路入口")
 # The selected inner gate cell allows upgrading one entrance separately.
 var selected_edges:Array=gate_edges.filter(func(e):return park.construction.adjacent_cells(e).has(c))
 if not selected_edges.is_empty():gate_edges=selected_edges
 var cost:=0
 for e in gate_edges:
  if doors.get(e)!=kind:cost+=int(DOORS[kind][0])
 if not charge(cost):return fail("建設預算不足")
 for e in gate_edges:doors[e]=kind
 return finish("入口已加裝防逃雙門")
func preset(c:Variant,k:String)->bool:
 var id:=region(c)
 if not THEMES.has(k) or not park.habitats.usable(id) or (park.aquarium!=null and not park.aquarium.tank_cells(id).is_empty()) or park.rainforest.room_for(id)!=null:return fail("請選擇封閉棲地")
 var d:Array=THEMES[k];var rim:=edges(id);var cells:Array=park.habitats.regions[id].cells
 if roofs.size()+cells.size()-cells.filter(func(v):return roofs.has(v)).size()>park.capacity.scaled_limit(LIMIT):return fail("已達園區屋頂格數上限")
 var total:=0
 for e in rim:
  if walls.get(e)!=d[1]:total+=int(WALLS[d[1]][1])
  if park.construction.gates.has(e) and not doors.has(e):total+=int(DOORS.double[0])
 for v in cells:
  if roofs.get(v)!=d[2]:total+=int(ROOFS[d[2]][1])
 # Place a small set of themed facilities on unoccupied interior cells only.
 var planned:Dictionary={}
 for kind in d[3]:
  for v in cells:
   if not planned.has(v) and valid_prop(v,kind) and not park.animals.any(func(a):return park.construction.cell(a.position)==v):
    planned[v]=kind;total+=int(PROPS[kind][1]);break
 if props.size()+planned.size()>96 or not charge(total):return fail("建設預算或設施容量不足")
 for e in rim:
  walls[e]=d[1]
  if park.construction.gates.has(e) and not doors.has(e):doors[e]="double"
 for v in cells:roofs[v]=d[2]
 for v in planned:props[v]=planned[v]
 return finish("已建造 "+d[0])
func remove_roof(c:Variant)->bool:
 if not roofs.has(c) or park.crisis.closed():return false
 roofs.erase(c)
 return finish("屋頂已拆除；飛行暫停")
func valid_prop(c:Variant,k:String,existing:=false)->bool:
 if not c is Vector2i or not PROPS.has(k):return false
 if not existing and (props.has(c) or park.population.eggs.any(func(egg):return park.construction.cell(egg.position)==c)):return false
 if (park.aquarium!=null and park.aquarium.occupied(c)) or park.wetland.props.has(c) or park.habitat_art.items.has(c) or park.welfare.facilities.has(c) or park.guests.facilities.has(c):return false
 if k=="high_walk":
  if not park.guests.reachable.has(c) or park.guests.platforms.has(c):return false
  for d:Vector2i in park.habitats.DIRECTIONS:
   if park.habitats.usable(region(c+d)) and walls.has(park.habitats.edge(c,c+d)):return true
  return false
 return park.habitats.usable(region(c)) and not park.habitats.regions[region(c)].entries.has(c) and park.construction.flat_cell(c) and not park.construction.wet_cells.has(c) and park.staff.serviceable(c)
func place(c:Variant,k:String)->bool:
 if props.size()>=96 or not valid_prop(c,k):return fail("選擇可達空地或鳥園旁道路")
 if not charge(PROPS[k][1]):return fail("建設預算不足")
 props[c]=k;return finish("已建造 "+PROPS[k][0])
func remove(c:Variant)->bool:
 if not props.has(c) or park.crisis.closed():return false
 for supply in park.specialist_food.values():supply.erase(c)
 park.habitat_meat.erase(c)
 props.erase(c)
 return finish("鳥園設施已拆除")
func sealed(id:int)->Dictionary:
 if structures.has(id):return structures[id]
 var result:Dictionary={"closed":false,"height":0.0,"volume":0.0,"area":0.0}
 if not park.habitats.usable(id):return result
 var cells:Array=park.habitats.regions[id].cells
 var boundary:=edges(id)
 var height:=INF
 var high:=0.0
 var gate_count:=0
 for c in cells:
  if not ROOFS.has(roofs.get(c)):structures[id]=result;return result
  var h:float=ROOFS[roofs[c]][0]
  height=minf(height,h);high=maxf(high,h)
 for e in boundary:
  if not WALLS.has(walls.get(e)) or float(WALLS[walls[e]][0])<high:structures[id]=result;return result
  if park.construction.gates.has(e):
   if not DOORS.has(doors.get(e)):structures[id]=result;return result
   gate_count+=1
 if gate_count==0:structures[id]=result;return result
 result={"closed":true,"height":height,"volume":cells.size()*4.0*height,"area":cells.size()*4.0}
 structures[id]=result
 return result
func obstacle(c:Vector2i)->float:
 var floor_y:float=park.construction.height_at(park.construction.cell_world(c))
 var h:=0.0
 if park.habitat_art.items.has(c):
  var k:String=park.habitat_art.items[c]
  h=float(ART.PROPS[k][1].y) if ART.PROPS.has(k) else 2.8
  if park.arboreal.HEIGHTS.has(k):h=maxf(h,float(park.arboreal.HEIGHTS[k])+.45)
 if park.welfare.facilities.has(c):h=maxf(h,1.5)
 if park.wetland.props.has(c):h=maxf(h,1.3)
 if props.has(c):h=maxf(h,float(PROPS[props[c]][2])+.25)
 return floor_y+h
func clear_at(point:Vector3,boundary:Array,radius:float)->bool:
 for e:Vector3i in boundary:
  var mid:Vector3=park.construction.edge_center(e)
  var dx:=absf(point.x-mid.x);var dz:=absf(point.z-mid.z)
  if e.z==0:dx=maxf(0,dx-1)
  else:dz=maxf(0,dz-1)
  if Vector2(dx,dz).length()<radius:return false
 return true
func corridor(id:int,key:String)->Dictionary:
 var token:=[id,key]
 if cache.has(token):return cache[token]
 var out:Dictionary={"cells":{},"ground":[],"volume":0.0,"low":0.0,"high":0.0}
 if not SPEC.FLIGHT.has(key) or float(SPEC.FLIGHT[key][0])<=0:return out
 var info:=sealed(id);var spec:Array=SPEC.FLIGHT[key]
 if not info.closed or info.height<float(spec[1]):cache[token]=out;return out
 var radius:float=float(spec[0])*.56+.12
 var top_margin:float=maxf(.65,float(spec[0])*.56+float(SPEC.DATA[key].length)*.45)
 var ceiling:float=info.height-top_margin
 var boundary:=edges(id)
 var cells:Dictionary={}
 var floors:Dictionary={}
 var dry:Array=[]
 for c:Vector2i in park.habitats.regions[id].cells:
  var p:Vector3=park.construction.cell_world(c)
  if not clear_at(p,boundary,radius):continue
  var floor_y:float=park.construction.height_at(p)
  var low:=floor_y+.7
  var clean:bool=not park.construction.wet_cells.has(c)
  # Clearance is conservative: any prop in the swept wingspan footprint is overflown.
  var reach:=ceili((radius+1)/2.0)
  for dx in range(-reach,reach+1):
   for dz in range(-reach,reach+1):
    var n:=c+Vector2i(dx,dz)
    if region(n)!=id or Vector2(maxf(0,absf(dx)*2-1),maxf(0,absf(dz)*2-1)).length()>radius:continue
    var terrain_y:float=park.construction.height_at(park.construction.cell_world(n))
    var ob:=obstacle(n)
    low=maxf(low,ob+.55)
    if ob>terrain_y+.1 or park.construction.wet_cells.has(n):clean=false
  if ceiling-low<.3:continue
  floors[c]=low
  if clean and not park.habitats.regions[id].entries.has(c):dry.append(c)
  cells[c]=true
 # Only connected corridors with a safe takeoff/landing cell count.
 var visited:Dictionary={};var best:Array=[];var best_ground:Array=[]
 for start in cells:
  if visited.has(start):continue
  var queue:Array=[start];visited[start]=true;var head:=0;var grounds:Array=[]
  while head<queue.size():
   var c:Vector2i=queue[head];head+=1
   if dry.has(c):grounds.append(c)
   for d:Vector2i in park.habitats.DIRECTIONS:
    var n:Vector2i=c+d
    if cells.has(n) and not visited.has(n) and clear_at(park.construction.cell_world(c).lerp(park.construction.cell_world(n),.5),boundary,radius):
     visited[n]=true;queue.append(n)
  if not grounds.is_empty() and queue.size()>best.size():best=queue;best_ground=grounds
 if best.is_empty():cache[token]=out;return out
 var low:=0.0
 for c in best:low=maxf(low,float(floors[c]))
 for c in best:out.cells[c]=low
 out.ground=best_ground;out.low=low;out.high=ceiling;out.volume=best.size()*4.0*(ceiling-low)
 cache[token]=out;return out
func rejection(key:String,id:int,exclude:=-1)->String:
 if key not in SPEC.PHASE244:return ""
 if id<0:return "需要獨立棲地"
 if float(SPEC.FLIGHT[key][0])<=0:return ""
 if not sealed(id).closed:return "需要完整鳥園圍欄、屋頂及防逃入口"
 var required:float=SPEC.FLIGHT[key][2]
 for i in park.animals.size():
  if i==exclude or not park.relocated[i] or region(park.construction.cell(park.animals[i].position))!=id:continue
  var k:String=park.population.records[i].species
  if SPEC.FLIGHT.has(k):required+=float(SPEC.FLIGHT[k][2])*.45
 var space:=corridor(id,key)
 if space.ground.is_empty() or space.volume<required:return "有效飛行體積不足或沒有安全起降點"
 return ""
func habitat_score(i:int)->float:
 var k:String=park.population.records[i].species
 if k not in SPEC.PHASE244:return 100.
 var id:=region(park.construction.cell(park.animals[i].position))
 var n:Variant=nest_for(i)
 if float(SPEC.FLIGHT[k][0])==0:return 75.0+25.0*int(n!=null)
 var space:=corridor(id,k)
 var base:=minf(100.,100.*float(space.volume)/float(SPEC.FLIGHT[k][2]))
 var perch:=false
 for c in props:
  if region(c)==id and PROPS[props[c]][5]>=SPEC.FLIGHT[k][0] and PROPS[props[c]][2]>.6:perch=true;break
 return base*.75+15.*int(perch)+10.*int(n!=null) if sealed(id).closed else 0.
func route(space:Dictionary,a:Vector2i,b:Vector2i)->Array:
 if not space.cells.has(a) or not space.cells.has(b):return []
 var queue:Array=[a];var prev:Dictionary={a:a};var head:=0
 while head<queue.size():
  var c:Vector2i=queue[head];head+=1
  if c==b:
   var path:Array=[b]
   while path[-1]!=a:path.append(prev[path[-1]])
   path.reverse();return path
  for d:Vector2i in park.habitats.DIRECTIONS:
   var n:=c+d
   if space.cells.has(n) and not prev.has(n):prev[n]=c;queue.append(n)
 return []
func safe_perch(i:int,c:Vector2i,space:Dictionary)->bool:
 if not props.has(c) or not space.cells.has(c):return false
 var k:String=park.population.records[i].species
 var radius:float=float(SPEC.FLIGHT[k][0])*.56+.12
 var top:float=PROPS[props[c]][2]
 var reach:=ceili((radius+1)/2.0)
 for dx in range(-reach,reach+1):
  for dz in range(-reach,reach+1):
   var n:=c+Vector2i(dx,dz)
   if n==c or Vector2(maxf(0,absf(dx)*2-1),maxf(0,absf(dz)*2-1)).length()>radius:continue
   if obstacle(n)>top+.1:return false
 return true
func eligible(i:int)->bool:
 var k:String=park.population.records[i].species
 return SPEC.FLIGHT.has(k) and SPEC.FLIGHT[k][0]>0 and park.relocated[i] and not park.crisis.ill(i) and not park.crisis.escaped(i)
func ground(i:int,preferred:Variant=null):
 if i<0 or i>=park.animals.size():return
 var a:Node3D=park.animals[i]
 var c:Vector2i=park.construction.cell(a.position)
 var id:=region(c)
 if preferred is Vector2i and region(preferred)==id and not park.construction.wet_cells.has(preferred):c=preferred
 if park.relocated[i] and park.habitats.usable(id):
  if park.construction.wet_cells.has(c):
   for v in park.habitats.regions[id].cells:
    if not park.construction.wet_cells.has(v):c=v;break
  a.position=park.construction.grounded(park.construction.cell_world(c))
 elif park.relocated[i]:
  park.relocated[i]=false;a.position=park.starter_birth_slot(i)
 else:a.position=park.construction.grounded(a.position)
 a.rotation.z=0.0
 a.get_meta("contact_shadow").visible=true
 park.brains[i].reset()
func release(uid:int):
 if not states.has(uid):return
 var state:Dictionary=states[uid]
 for c in reservations.keys():
  if reservations[c]==uid:reservations.erase(c)
 states.erase(uid)
 var i:int=park.population.index_of(uid)
 if i>=0 and i<park.animals.size() and int(park.animals[i].get_meta("population_uid",-1))==uid:ground(i,state.get("landing"))
 cooldown[uid]=park.elapsed+2.0
func invalidate():
 cache.clear();structures.clear()
 for uid in states.keys():release(uid)
 if park.ecology!=null:park.ecology.invalidate()
func reconcile():
 for e in walls.keys():
  if not park.construction.fences.has(e):walls.erase(e)
 for e in doors.keys():
  if not park.construction.gates.has(e):doors.erase(e)
 for c in roofs.keys():
  if not park.habitats.usable(region(c)):roofs.erase(c)
 for c in props.keys():
  if not valid_prop(c,props[c],true):props.erase(c)
 invalidate();draw()
func feeder(id:int,kind:String)->Variant:
 for c in props:
  var p:Array=PROPS[props[c]]
  if region(c)==id and (p[4]==kind or props[c]=="raptor_feed" and kind=="fish") and park.staff.serviceable(c):return c
 return null
func nest_for(i:int)->Variant:
 var k:String=park.population.records[i].species
 if not SPEC.FLIGHT.has(k) or not park.relocated[i]:return null
 var id:=region(park.construction.cell(park.animals[i].position))
 var uid:int=park.population.records[i].id
 for c in props:
  if region(c)!=id or props[c]!=SPEC.FLIGHT[k][5] or not park.staff.serviceable(c):continue
  if reservations.has(c) and reservations[c]!=uid:continue
  var busy:=false
  for r in park.population.records:
   if r.id!=uid and r.pregnancy.get("nest")==c:busy=true;break
  for egg in park.population.eggs:
   if egg.get("nest")==c:busy=true;break
  if not busy:return c
 return null
func nest_busy(c:Vector2i,uid:int)->bool:
 for r in park.population.records:
  if r.id!=uid and r.pregnancy.get("nest")==c:return true
 for egg in park.population.eggs:
  if egg.get("nest")==c:return true
 return false
func perch_for(i:int,space:Dictionary,food:bool)->Variant:
 var k:String=park.population.records[i].species
 var uid:int=park.population.records[i].id
 var span:float=SPEC.FLIGHT[k][0]
 for c in props:
  if not space.cells.has(c) or reservations.has(c) or park.arboreal.reservations.has(c) or nest_busy(c,uid):continue
  var p:Array=PROPS[props[c]]
  if p[2]<.65 or p[5]<span or p[2]+.2>space.low or not park.staff.serviceable(c) or not safe_perch(i,c,space):continue
  if food:
   if (p[4]!=park.diet(i) and not (props[c]=="raptor_feed" and park.diet(i)=="fish")) or park.food_supply(park.diet(i)).get(c,0)<=0:continue
  elif p[4]!="" or props[c] in ["nest_box","high_nest"]:continue
  return c
 return null
func start(i:int)->bool:
 if not eligible(i):return false
 var uid:int=park.population.records[i].id
 if states.has(uid) or park.wetland.states.has(uid):return false
 var key:String=park.population.records[i].species
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var id:=region(c);var space:=corridor(id,key)
 if space.ground.is_empty():return false
 var path:Array=[];var takeoff:Variant=null
 # Select nearest safe connected launch point with a reachable ground route.
 var candidates:Array=space.ground.duplicate()
 candidates.sort_custom(func(a,b):return a.distance_squared_to(c)<b.distance_squared_to(c))
 for n in candidates:
  path=park.habitats.route(c,n)
  if not path.is_empty():takeoff=n;break
 if takeoff==null:return false
 var hungry:bool=park.hunger[i]<70
 var nest:Variant=park.population.records[i].pregnancy.get("nest")
 var nesting:bool=not hungry and nest is Vector2i and props.has(nest) and space.cells.has(nest) and PROPS[props[nest]][2]>.65 and not reservations.has(nest) and safe_perch(i,nest,space)
 var perch:Variant=nest if nesting else perch_for(i,space,hungry)
 if hungry and perch==null:return false
 if perch==null:perch=perch_for(i,space,false)
 if perch!=null:reservations[perch]=uid
 var loop_count:=1 if key in ["indian_peafowl","toco_toucan"] else 3 if key in ["bald_eagle","pteranodon","quetzalcoatlus"] else 2
 states[uid]={"phase":"approach","home":takeoff,"landing":takeoff,"path":path,"perch":perch,"food":hungry,"nesting":nesting,"loops":0 if nesting else loop_count,"waypoints":[],"height":space.low,"time":0.0}
 park.brains[i].reset()
 return true
func next_route(i:int,s:Dictionary,space:Dictionary):
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var options:Array=space.cells.keys()
 var goal:Vector2i=s.landing
 if s.loops>0:
  options.sort_custom(func(a,b):return a.distance_squared_to(c)>b.distance_squared_to(c))
  goal=options[mini(options.size()-1,park.population.records[i].id%mini(4,options.size()))]
  s.loops-=1
 elif s.perch!=null:goal=s.perch
 var path:=route(space,c,goal)
 if path.size()>1:path.pop_front()
 s.waypoints=path
 s.goal=goal
 s.height=lerpf(space.low,space.high,.35+.35*float((park.population.records[i].id+s.loops)%3)/2.0)
 s.phase="cruise"
func move_air(i:int,target:Vector3,dt:float,speed:float)->bool:
 var a:Node3D=park.animals[i]
 var diff:=target-a.position
 if Vector2(diff.x,diff.z).length()>.03:a.rotation.y=lerp_angle(a.rotation.y,atan2(-diff.z,diff.x),minf(1,dt*5))
 a.position=a.position.move_toward(target,speed*dt)
 return a.position.distance_to(target)<.025
func step_animal(i:int,dt:float)->Variant:
 var r:Dictionary=park.population.records[i];var uid:int=r.id
 if r.species not in SPEC.PHASE244:return null
 var nest:Variant=r.pregnancy.get("nest")
 if not states.has(uid) and nest is Vector2i and props.has(nest) and float(PROPS[props[nest]][2])<.65 and park.relocated[i] and not park.crisis.ill(i) and not park.crisis.escaped(i) and park.hunger[i]>65 and park.welfare.individuals[i].water>60:
  var cell:Vector2i=park.construction.cell(park.animals[i].position)
  if region(cell)==region(nest) and region(cell)>=0:
   if cell==nest:
    park.actions[i]="巢穴活動";park.animate(i,"nest");return "rest"
   var path:Array=park.habitats.route(cell,nest)
   if path.size()>1:
    park.move_animal(i,park.construction.cell_world(path[1]),dt);park.actions[i]="前往巢穴";return "flight"
 if not eligible(i):
  if states.has(uid):release(uid)
  if r.species=="north_island_kiwi" and park.relocated[i] and not park.crisis.ill(i) and not park.crisis.escaped(i):
   var daylight:bool=park.economy.day_time<park.economy.DAY_SECONDS*.65
   if daylight and park.hunger[i]>55 and park.welfare.individuals[i].water>50:
    var hide:Variant=nest_for(i)
    if hide is Vector2i:
     var at:Vector2i=park.construction.cell(park.animals[i].position)
     var trail:Array=park.habitats.route(at,hide)
     if trail.size()>1:
      park.move_animal(i,park.construction.cell_world(trail[1]),dt);park.actions[i]="前往隱蔽巢穴";return "flight"
    park.actions[i]="白天隱蔽休息";park.animate(i,"rest")
    return "rest"
  return null
 var p:Array=SPEC.FLIGHT[r.species]
 var nocturnal:bool=p[4];var night:bool=fmod(park.economy.day_time,park.economy.DAY_SECONDS)>park.economy.DAY_SECONDS*.65
 if not states.has(uid):
  if park.wetland.states.has(uid):return null
  if park.welfare.individuals[i].water<45 or park.welfare.individuals[i].energy<32 or (night!=nocturnal and r.species!="snowy_owl"):return null
  if r.species=="indian_peafowl" and (r.court>0 or park.population.records.any(func(m):return m.mate==uid and m.court>0)):return null
  if park.elapsed<float(cooldown.get(uid,0.0)) or fmod(park.elapsed+uid*.17,1.5)>.10:return null
  if not start(i):cooldown[uid]=park.elapsed+3.0;return null
 var s:Dictionary=states[uid]
 var id:=region(s.home);var space:=corridor(id,r.species)
 if not space.cells.has(s.home) or not sealed(id).closed:
  release(uid);return null
 var a:Node3D=park.animals[i];var speed:float=p[3]
 var launch:Vector3=park.construction.grounded(park.construction.cell_world(s.home))
 s.time+=dt
 match s.phase:
  "approach":
   park.actions[i]="前往起飛點";park.animate(i,"walk")
   if not s.path.is_empty():
    if park.move_animal(i,park.construction.cell_world(s.path[0]),dt):s.path.pop_front()
    if s.time>16:release(uid)
    return ""
   if not park.move_animal(i,launch,dt):return ""
   s.phase="takeoff";s.time=0.0
   a.get_meta("contact_shadow").visible=false
  "takeoff":
   park.actions[i]="展翅起飛";park.animate(i,"takeoff")
   if move_air(i,Vector3(launch.x,space.low,launch.z),dt,speed*.65):
    flights+=1;next_route(i,s,space)
  "cruise":
   park.actions[i]="空中盤旋" if s.loops>0 else "飛向停靠點"
   var glide:bool=r.species in ["bald_eagle","great_white_pelican","white_stork","pteranodon","quetzalcoatlus"] and fmod(s.time,4.0)>1.3
   park.animate(i,"glide" if glide else "flap")
   if not s.waypoints.is_empty():
    var target:Vector3=park.construction.cell_world(s.waypoints[0]);target.y=s.height
    if move_air(i,target,dt,speed):s.waypoints.pop_front()
   elif s.loops>0:next_route(i,s,space)
   elif s.perch!=null and s.goal!=s.perch:next_route(i,s,space)
   elif s.perch==null and s.goal!=s.landing:next_route(i,s,space)
   else:s.phase="land";s.time=0.0
  "land":
   var c:Vector2i=s.perch if s.perch!=null else s.landing
   var p0:Vector3=park.construction.grounded(park.construction.cell_world(c))
   if s.perch!=null:p0.y+=float(PROPS[props[c]][2])
   park.actions[i]="降落";park.animate(i,"land")
   if move_air(i,p0,dt,speed*.55):
    landings+=1
    if s.perch==null:release(uid);return null
    s.phase="perch";s.time=0.0
  "perch":
   park.animate(i,"eat" if s.food else "nest" if s.get("nesting",false) else "perch")
   park.actions[i]="高處進食" if s.food else "巢穴活動" if s.get("nesting",false) else "棲木休息"
   if s.food and s.time>=1.2:
    var supply:Dictionary=park.food_supply(park.diet(i))
    if supply.get(s.perch,0)>0:
     supply[s.perch]-=1;park.hunger[i]=minf(100.,park.hunger[i]+30.);meals+=1
    s.food=false
   if s.time>3.0:
    s.home=s.perch;s.perch=null;s.nesting=false;s.loops=0;s.phase="takeoff";s.time=0.0
    for cell in reservations.keys():
     if reservations[cell]==uid:reservations.erase(cell)
   return "rest"
 return "flight"
func use_bath(i:int,dt:float)->bool:
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 if props.get(c)!="bird_bath" or park.crisis.ill(i):return false
 var k:String=park.population.records[i].species
 if k not in SPEC.BIRDS_244:return false
 if park.welfare.individuals[i].water<94:
  park.welfare.individuals[i].water=minf(100.,park.welfare.individuals[i].water+dt*11.)
  park.animate(i,"drink");park.actions[i]="鳥浴與飲水"
  return true
 return false
func details(c:Variant)->String:
 var id:=region(c);var a:=sealed(id)
 return "鳥園｜%s｜屋頂 %.1f m｜空間 %.0f m³｜飛行 %d\n%s"%["完整封閉" if a.closed else "尚未封閉",a.height,a.volume,flights,"設施 "+PROPS[props[c]][0] if props.has(c) else "先圈選棲地，再升級圍欄、屋頂及雙門"]
func batch(items:Array,color:Color):
 if items.is_empty():return
 var m:=BoxMesh.new();m.size=Vector3.ONE
 var mat:=StandardMaterial3D.new();mat.albedo_color=color;mat.roughness=.85
 if color.a<1:mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.material=mat
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=m;mm.instance_count=items.size()
 for i in items.size():mm.set_instance_transform(i,items[i])
 var node:=MultiMeshInstance3D.new();node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 root.add_child(node)
func net_batch(items:Array):
 if items.is_empty():return
 var mesh:=QuadMesh.new();mesh.size=Vector2.ONE
 var shader:=Shader.new()
 # Use local 2D coordinates and scale along actual world panel dimensions. A varying
 # normal chooses the two surface axes, so a constant plane coordinate cannot fill holes.
 shader.code="shader_type spatial; render_mode cull_disabled, shadows_disabled; varying vec3 wp; varying vec3 wn; void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);} void fragment(){vec3 g=abs(fract(wp*4.0+.5)-.5); vec3 n=abs(wn); vec2 v=n.y>.7?g.xz:(n.x>.7?g.yz:g.xy); if (min(v.x,v.y)>.04) discard; ALBEDO=vec3(.25,.31,.31); ROUGHNESS=.9;}"
 var mat:=ShaderMaterial.new();mat.shader=shader;mesh.material=mat
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=items.size()
 for i in items.size():mm.set_instance_transform(i,items[i])
 var node:=MultiMeshInstance3D.new();node.multimesh=mm;node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;root.add_child(node)
func bar(arr:Array,p:Vector3,size:Vector3):arr.append(Transform3D(Basis.from_scale(size),p))
func draw():
 if not is_instance_valid(root):return
 for n in root.get_children():root.remove_child(n);n.queue_free()
 var wood:Array=[];var steel:Array=[];var wire:Array=[];var glass:Array=[];var net:Array=[]
 for e in walls:
  var mid:Vector3=park.construction.edge_center(e);var h:float=WALLS[walls[e]][0]
  var along:=Vector3.RIGHT if e.z==0 else Vector3.BACK
  var cross:=Vector3.BACK if e.z==0 else Vector3.RIGHT
  var bars:Array=wood if walls[e]=="wood_mesh" else steel
  for s in [-1,1]:bar(bars,mid+along*s*.97+Vector3.UP*h*.5,Vector3(.09,h,.09))
  for y in [1.32,h-.06]:bar(bars,mid+Vector3.UP*y,Vector3(.085,.075,.085)+along*1.98)
  var plane:=Basis(Vector3.UP,PI*.5 if e.z!=0 else 0.0)*Basis.from_scale(Vector3(1.98,h,1))
  net.append(Transform3D(plane,mid+Vector3.UP*h*.5))
  if doors.has(e):
   for off in [-.52,.52]:
    var loc:Vector3=mid+cross*off
    for s in [-1,1]:bar(steel,loc+along*s*.68+Vector3.UP*1.0,Vector3(.095,2,.095))
    bar(steel,loc+Vector3.UP*1.98,Vector3(.075,.075,.075)+along*1.4)
    for j in range(5):bar(wire,loc+along*(j*.25-.5)+Vector3.UP,Vector3(.025,1.95,.025))
 for c in roofs:
  var h:float=ROOFS[roofs[c]][0];var p:Vector3=park.construction.cell_world(c)+Vector3.UP*h
  for s in [-1,1]:
   bar(steel,p+Vector3.RIGHT*s*.96,Vector3(.07,.08,2))
   bar(steel,p+Vector3.BACK*s*.96,Vector3(2,.08,.07))
  if roofs[c]=="mesh":
   net.append(Transform3D(Basis(Vector3.RIGHT,PI*.5)*Basis.from_scale(Vector3(1.98,1.98,1)),p))
  else:
   # Two pitched transparent panels meet at the ridge above the conservative ceiling.
   for side in [-1,1]:
    var panel:=Basis(Vector3.BACK,-side*atan(.28))*Basis.from_scale(Vector3(1.04,.035,1.98))
    glass.append(Transform3D(panel,p+Vector3(side*.5,.14,0)))
   bar(steel,p+Vector3.UP*.28,Vector3(.05,.05,2))
 for c in props:
  var k:String=props[c];var def:Array=PROPS[k];var pos:Vector3=park.construction.grounded(park.construction.cell_world(c));var h:float=def[2]
  if h>.6:
   for s in [-1,1]:bar(wood,pos+Vector3(s*.52,h*.45,0),Vector3(.12,h*.9,.12))
  var ext:=Vector3(1.6,.24,1.25) if k in ["high_walk","ptero_platform","high_nest","branch_platform"] else Vector3(1.35,.33,.76)
  if k in ["nest_box","parrot_puzzle","ground_nest","bird_bath"]:ext=Vector3(.86,.6,.82)
  if k=="ptero_ledge":ext=Vector3(1.55,2.5,1.5)
  # ParkFormalArt places the bottom of the mesh at its anchor. The flight
  # controller lands on PROPS[k][2], which is the upper surface.
  ext.y=minf(ext.y,h)
  var prop:=ART.add(root,def[3],pos+Vector3.UP*(h-ext.y),ext)
  if prop!=null:prop.set_meta("aviary_cell",c)
  if k=="high_walk":
   for s in [-1,1]:bar(wood,pos+Vector3(s*.8,h+.4,0),Vector3(.065,.12,1.8))
   for d:Vector2i in park.habitats.DIRECTIONS:
    if park.guests.road(c+d) and props.get(c+d)!="high_walk":
     for j in range(6):
      var axis:=Vector3(d.x,0,d.y)
      bar(wood,pos+axis*(1.0+j*.155)+Vector3.UP*(h*(1-float(j+1)/7.0)),Vector3(.95,.11,.95)-axis.abs()*.75)
 batch(wood,Color("#865f3f"));batch(steel,Color("#596e73"));batch(wire,Color(.31,.39,.39,.62));batch(glass,Color(.61,.84,.91,.16));net_batch(net)
func snapshot()->Dictionary:
 return {"walls":walls,"roofs":roofs,"doors":doors,"props":props,"flights":flights,"landings":landings,"meals":meals,"hint":hint_seen}
func restore(data:Variant):
 walls.clear();roofs.clear();doors.clear();props.clear();invalidate()
 if not data is Dictionary:return
 for pair in [["walls",walls,WALLS],["roofs",roofs,ROOFS],["doors",doors,DOORS],["props",props,PROPS]]:
  var saved:Variant=data.get(pair[0],{})
  if not saved is Dictionary:continue
  for c in saved:
   if (c is Vector3i if pair[0] in ["walls","doors"] else c is Vector2i) and pair[2].has(saved[c]) and pair[1].size()<park.construction.object_limit():pair[1][c]=saved[c]
 flights=maxi(0,int(data.get("flights",0)));landings=maxi(0,int(data.get("landings",0)));meals=maxi(0,int(data.get("meals",0)));hint_seen=bool(data.get("hint",false))
