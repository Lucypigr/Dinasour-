extends Node3D
## Raised water volumes share construction cells but not ground navigation.
const S=preload("res://ParkSpecies.gd")
const ART=preload("res://ParkFormalArt.gd")
const DIR=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
const LIMIT=384
const THEMES={"reef":["珊瑚礁館",3,26,35],"shark":["鯊魚館",6,25,35],"mammal":["海洋哺乳類館",5,22,35],"polar":["極地海豹館",3,4,35],"jelly":["水母館",3,18,35],"prehistoric":["史前海洋館",8,23,35],"fresh":["淡水展示槽",3,22,0]}
const PROPS={"filter":["海水過濾設備",65],"oxygen":["增氧設備",45],"temperature":["溫控機組",65],"circulation":["水質循環設備",55],"feeder":["海洋餵食站",35],"medical":["水族館隔離醫療槽",95],"coral":["珊瑚礁造景",24],"seagrass":["海草區",16],"cave":["海底洞穴",32],"rock":["岩石海床",18],"sand":["沙質海床",10],"enrich":["水下豐容設備",24],"shore":["休息岸／產卵岸",32],"surface_view":["水面觀景平台",32],"keeper":["飼養員維護入口",25],"glass":["玻璃觀景牆",20],"reinforced":["強化水槽牆",30]}
var park:Node
var tanks:Dictionary={}
var props:Dictionary={}
var tunnels:Dictionary={}
var states:Dictionary={}
var cache:Dictionary={}
var root:=Node3D.new()
var timer:=0.0
var meals:=0
var breaths:=0
var crossings:=0
var visiting:Variant=null
var old_projection:int
var old_fov:float
var prior_environment:Environment
var old_camera:Transform3D
var posts:MultiMeshInstance3D
var sightline:ShaderMaterial

func clear_sightline(animal:Node3D=null):
 if not is_instance_valid(posts):return
 if animal==null or not animal.has_meta("swimmer_span") or visiting!=null:
  if posts.material_override!=null:posts.material_override=null
  return
 if sightline==null:
  sightline=ShaderMaterial.new()
  sightline.shader=preload("res://art/gallery_post.gdshader")
 if posts.material_override!=sightline:posts.material_override=sightline
 var view:Vector3=park.camera.to_local(animal.global_position)
 sightline.set_shader_parameter("subject_depth",-view.z)

func _init(p:Node):park=p
func _ready():add_child(root)
func region(c:Vector2i)->int:return park.habitats.region_at(c)
func water(c:Vector2i)->bool:return tanks.has(c)
func occupied(c:Variant)->bool:return c is Vector2i and (tanks.has(c) or props.has(c) or tunnels.has(c))
func tank_cells(id:int)->Array:
 return tanks.keys().filter(func(c):return region(c)==id)
func fail(msg:String)->bool:return park.habitat_art.fail(msg)
func commit(msg:String,cost:int)->bool:
 park.staff.route_cache.clear()
 park.cash-=cost;park.ledger[2]+=cost
 cache.clear();draw();park.ecology.invalidate();park.guests.refresh_views()
 return park.habitat_art.finish(msg)
func available(c:Vector2i)->bool:
 return park.habitats.usable(region(c)) and (park.rainforest==null or not park.rainforest.occupied(c)) and park.construction.flat_cell(c) and not park.construction.wet_cells.has(c) and not park.habitat_art.items.has(c) and not park.wetland.props.has(c) and not park.aviary.props.has(c) and not park.welfare.facilities.has(c) and not park.habitats.regions[region(c)].entries.has(c)
func configure(c:Vector2i,depth:float,temp:float,salt:float):
 tanks[c]={"depth":depth,"temp":temp,"setpoint":temp,"salt":salt,"oxygen":100.0,"quality":100.0}
func members(id:int)->Array:
 if park.population==null:return []
 var result=[]
 for i in park.animals.size():
  if park.relocated[i] and region(park.construction.cell(park.animals[i].position))==id:result.append(i)
 return result
func has_marine(id:int)->bool:return members(id).any(func(i):return S.MARINE.has(park.population.records[i].species))
func pending(id:int)->bool:
 return park.population.eggs.any(func(e):return e.relocated and region(park.construction.cell(e.position))==id and S.MARINE.has(e.child.species))
func valid_tank(c:Vector2i)->bool:return available(c) and not tunnels.has(c)
func preset(c:Variant,theme:String)->bool:
 if not c is Vector2i or not THEMES.has(theme):return fail("請選擇封閉棲地")
 var id:int=region(c)
 if not park.habitats.usable(id):return fail("水族館需要封閉棲地與員工入口")
 if has_marine(id) or pending(id) or not tank_cells(id).is_empty() or not members(id).is_empty():return fail("請先把動物移至合格水槽；預設適用空棲地")
 var row:Array=THEMES[theme]
 var entry:Vector2i=park.habitats.regions[id].entries[0]
 var cells:Array=park.habitats.regions[id].cells.filter(func(k):return valid_tank(k))
 # Keep a dry perimeter service strip on the side of the employee gate.
 var region_cells:Array=park.habitats.regions[id].cells
 var min_x:int=entry.x;var max_x:int=entry.x;var min_z:int=entry.y;var max_z:int=entry.y
 for n:Vector2i in region_cells:min_x=mini(min_x,n.x);max_x=maxi(max_x,n.x);min_z=mini(min_z,n.y);max_z=maxi(max_z,n.y)
 if entry.y==min_z or entry.y==max_z:cells=cells.filter(func(n):return n.y!=entry.y or n.x==max_x)
 else:cells=cells.filter(func(n):return n.x!=entry.x or n.y==max_z)
 if cells.size()<4 or tanks.size()+cells.size()>park.capacity.scaled_limit(LIMIT) or park.cash<cells.size()*14:return fail("水槽面積、建造上限或資金不足")
 for cell:Vector2i in cells:configure(cell,row[1],row[2],row[3])
 if tank_cells(id).size()>0:
  props[entry]="feeder"
 return commit(row[0]+"已建立，可逐格編輯",cells.size()*14)
func edit(c:Variant,kind:String)->bool:
 if not c is Vector2i or not park.habitats.usable(region(c)):return fail("請選擇水族館棲地")
 var id:int=region(c)
 if (has_marine(id) or pending(id) or park.visitors.any(func(g):return g.has("aquarium_tour"))) and (kind!="deepen" or tanks.has(c)):return fail("水槽有動物或繁殖中，請先轉移至合格海水槽")
 if members(id).any(func(i):return not S.MARINE.has(park.population.records[i].species)):return fail("不可將陸地動物棲地改成海水槽")
 if kind in ["cold","tropical","fresh","salt"]:
  if not tanks.has(c):return fail("沒有水槽")
  for n:Vector2i in tank_cells(id):
   if kind in ["cold","tropical"]:tanks[n].temp=4.0 if kind=="cold" else 26.0;tanks[n].setpoint=tanks[n].temp
   else:tanks[n].salt=0.0 if kind=="fresh" else 35.0
  return commit("已調整水域環境",0)
 if kind=="remove":
  if not tanks.has(c) or props.has(c) or tunnels.has(c):return fail("先拆除該格設施")
  tanks.erase(c)
  return commit("已拆除空水槽格",0)
 if props.has(c) or park.staff.workers.any(func(w):return park.construction.cell(w.node.position)==c) or not valid_tank(c) or (not tanks.has(c) and tanks.size()>=park.capacity.scaled_limit(LIMIT)):return fail("此處無法建造水槽")
 if park.cash<14:return fail("資金不足")
 if not tanks.has(c):
  var neighbor:Variant=null
  for n in DIR:
   if tanks.has(c+n) and region(c+n)==id:neighbor=c+n;break
  if neighbor!=null:tanks[c]=tanks[neighbor].duplicate()
  else:configure(c,3,26,35)
 else:
  tanks[c].depth=clampf(float(tanks[c].depth)+(1 if kind=="deepen" else -1),2,9)
 return commit("水槽深度 %.1f m"%tanks[c].depth,14)
func place(c:Variant,k:String)->bool:
 if not c is Vector2i or not PROPS.has(k) or not park.habitats.usable(region(c)):return fail("請選擇水族館地格")
 if tank_cells(region(c)).is_empty() or props.has(c) or tunnels.has(c):return fail("水槽未建或設施重疊")
 if k in ["coral","cave","rock","sand","seagrass","enrich"] and not tanks.has(c):return fail("請放在水槽內")
 if k in ["filter","temperature","oxygen","circulation","feeder","medical","keeper"] and tanks.has(c):return fail("維護設備須位於乾燥員工區")
 if k in ["shore","coral","cave","rock","enrich"] and has_marine(region(c)):return fail("先轉移動物，避免阻擋現有游泳空間")
 var price:int=PROPS[k][1]
 if park.cash<price:return fail("資金不足")
 props[c]=k
 return commit(PROPS[k][0]+"已施工",price)
func remove_prop(c:Variant)->bool:
 if not props.has(c):return fail("沒有設施")
 if has_marine(region(c)) and props[c] in ["shore","medical"]:return fail("請先安全轉移動物")
 props.erase(c);return commit("已拆除設施",0)
func depth(c:Vector2i)->float:return float(tanks.get(c,{}).get("depth",0))
func ceiling(c:Vector2i)->float:return depth(c)+.1
func bottom(c:Vector2i)->float:
 if tunnels.has(c):return 1.9
 return .8 if props.get(c) in ["rock","cave","coral"] else .15
func clear_point(c:Vector2i,key:String)->bool:
 if not tanks.has(c) or not S.MARINE.has(key) or props.get(c)=="shore":return false
 var p:Dictionary=S.MARINE[key]
 if depth(c)<p.depth or absf(tanks[c].salt-p.salinity)>4 or ceiling(c)-bottom(c)<maxf(.7,S.DATA[key].length*.48):return false
 var radius:float=p.radius
 var reach:int=ceili(radius/2.0)
 for dx in range(-reach,reach+1):
  for dz in range(-reach,reach+1):
   if Vector2(maxf(0,absf(dx)*2-1),maxf(0,absf(dz)*2-1)).length()>=radius:continue
   var n:=c+Vector2i(dx,dz)
   if not tanks.has(n) or region(n)!=region(c) or depth(n)<p.depth or absf(depth(n)-depth(c))>.01:return false
   if props.get(n) in ["cave","rock","coral"] and n!=c:return false
 return true
func space(id:int,key:String)->Dictionary:
 var token:=str(id)+":"+key
 if cache.has(token):return cache[token]
 var all:Array=tank_cells(id)
 var cells:Dictionary={}
 var volume:=0.0
 var p:Dictionary=S.MARINE[key]
 for c:Vector2i in all:
  if clear_point(c,key):cells[c]=true;volume+=4.0*maxf(0.0,depth(c)-bottom(c))
 # Count only the largest connected swimmable component.
 var best:Dictionary={}
 var visited:Dictionary={}
 for start:Vector2i in cells:
  if visited.has(start):continue
  var queue:Array=[start];var group:Dictionary={start:true};visited[start]=true;var head:=0
  while head<queue.size():
   var c:Vector2i=queue[head];head+=1
   for d:Vector2i in DIR:
    var n:=c+d
    if cells.has(n) and not visited.has(n) and absf(depth(n)-depth(c))<.01:visited[n]=true;group[n]=true;queue.append(n)
  if group.size()>best.size():best=group
 volume=0.0
 for c:Vector2i in best:volume+=4.0*(depth(c)-bottom(c))
 var shore:Variant=null
 for c:Vector2i in props:
  if props[c]=="shore" and region(c)==id:
   for d:Vector2i in DIR:
    if best.has(c+d):shore=c
 var result:Dictionary={"cells":best,"volume":volume,"shore":shore}
 cache[token]=result;return result
func isolation(id:int)->bool:
 for c:Vector2i in props:
  if region(c)==id and props[c]=="medical":return true
 return false
func rejection(key:String,id:int,exclude:=-1)->String:
 if not S.MARINE.has(key):
  return "水族館不接受陸棲動物" if not tank_cells(id).is_empty() else ""
 if id<0 or not park.habitats.usable(id):return "海洋動物需要完整水族館"
 if isolation(id) and members(id).any(func(i):return i!=exclude):return "隔離醫療槽限單一個體"
 var sp:=space(id,key)
 if sp.cells.is_empty():return "水深、鹽度、轉彎空間或連通性不足"
 if S.MARINE[key].shore and sp.shore==null:return "需要連通的休息／產卵岸"
 var need:float=S.MARINE[key].volume
 for i in members(id):
  if i==exclude:continue
  var r:Dictionary=park.population.records[i]
  if S.MARINE.has(r.species):need+=float(S.MARINE[r.species].volume)*(2 if not r.pregnancy.is_empty() else 1)
 for e in park.population.eggs:
  if e.relocated and region(park.construction.cell(e.position))==id and S.MARINE.has(e.child.species):need+=S.MARINE[e.child.species].volume
 if sp.volume<need:return "有效連通游泳體積不足：%d / %d m³"%[sp.volume,need]
 return ""
func safe_position(key:String,id:int)->Vector3:
 var sp:=space(id,key)
 if sp.cells.is_empty():return Vector3.INF
 var c:Vector2i=sp.cells.keys()[0]
 var pos:Vector3=park.construction.cell_world(c)
 pos.y=lerpf(bottom(c),ceiling(c),.55)
 return pos
func place_animal(i:int,id:int)->bool:
 var key:String=park.population.records[i].species
 if not S.MARINE.has(key):return true
 var pos:=safe_position(key,id)
 if not pos.is_finite():return false
 park.animals[i].position=pos;park.relocated[i]=true
 states.erase(park.population.records[i].id)
 return true
func release(uid:int):states.erase(uid)
func reconcile():
 if visiting!=null and not tunnels.has(visiting):observe(visiting)
 cache.clear()
 for i in park.animals.size():
  if S.MARINE.has(park.population.records[i].species) and park.relocated[i]:
   var id:int=region(park.construction.cell(park.animals[i].position))
   if not tank_cells(id).is_empty() and (not space(id,park.population.records[i].species).cells.has(park.construction.cell(park.animals[i].position)) or park.animals[i].position.y<=0.15):place_animal(i,id)
 draw()
func feeder(id:int)->Variant:
 for c:Vector2i in props:
  if props[c]=="feeder" and region(c)==id:return c
 return null
func quality(id:int)->float:
 var cells:=tank_cells(id)
 if cells.is_empty():return 0
 var total:=0.0
 for c:Vector2i in cells:total+=minf(tanks[c].quality,tanks[c].oxygen)
 return total/cells.size()
func capacity_score(i:int)->float:
 var id:int=region(park.construction.cell(park.animals[i].position))
 var k:String=park.population.records[i].species
 var volume:float=space(id,k).volume
 var need:=0.0
 if park.tick_grouping and id>=0 and park.tick_all_safe:return clampf(volume/maxf(1.0,float(park.tick_groups.get(Vector2i(1,id),{}).get("marine",0.0)))*100,0,100)
 for j in members(id):
  var key:String=park.population.records[j].species
  if S.MARINE.has(key):need+=float(S.MARINE[key].volume)
 return clampf(volume/maxf(1.0,need)*100,0,100)
func habitat_score(i:int)->float:
 var key:String=park.population.records[i].species
 var id:int=region(park.construction.cell(park.animals[i].position))
 var sp:=space(id,key);var p:Dictionary=S.MARINE[key]
 if sp.cells.is_empty():return 0
 var temperature:=0.0
 for c:Vector2i in sp.cells:temperature+=maxf(0,100-absf(tanks[c].temp-p.temperature)*12)
 temperature/=sp.cells.size()
 var need:float=0.0
 for j in members(id):
  var k:String=park.population.records[j].species
  if S.MARINE.has(k):need+=S.MARINE[k].volume
 return minf(100,sp.volume/maxf(1,need)*100)*.4+quality(id)*.38+temperature*.22
func service_target(c:Vector2i)->bool:
 if not park.staff.serviceable(c):return false
 var cells:=tank_cells(region(c))
 match props.get(c,""):
  "temperature":return cells.any(func(n):return absf(tanks[n].temp-tanks[n].setpoint)>2)
  "filter":return cells.any(func(n):return tanks[n].quality<85)
  "oxygen":return cells.any(func(n):return tanks[n].oxygen<85)
  "circulation":return cells.any(func(n):return minf(tanks[n].quality,tanks[n].oxygen)<85)
 return false
func maintain(c:Vector2i):
 for cell:Vector2i in tank_cells(region(c)):
  if props.get(c) in ["filter","circulation"]:tanks[cell].quality=minf(100,tanks[cell].quality+48)
  if props.get(c) in ["oxygen","circulation"]:tanks[cell].oxygen=minf(100,tanks[cell].oxygen+48)
  if props.get(c)=="temperature":tanks[cell].temp=tanks[cell].setpoint
func step(dt:float):
 if tanks.is_empty():return
 timer+=dt
 if timer<1:return
 var t:=timer;timer=0
 var ids:Dictionary={}
 for c:Vector2i in tanks:
  var id:=region(c)
  if not ids.has(id):ids[id]=members(id).size()
  var count:int=ids[id]
  var row:Dictionary=tanks[c]
  row.quality=maxf(0,row.quality-t*.055*count)
  row.oxygen=maxf(0,row.oxygen-t*.04*count)
  var outside:float=lerpf(20.0,park.climate.temp,.33) if park.climate!=null and park.climate.active() else 20.0
  row.temp=move_toward(row.temp,outside,t*.009)
func route(cells:Dictionary,from:Vector2i,to:Vector2i)->Array:
 if not cells.has(from) or not cells.has(to):return []
 var queue:Array=[from];var prev:Dictionary={from:from};var head:=0
 while head<queue.size():
  var c:Vector2i=queue[head];head+=1
  if c==to:
   var result:Array=[c]
   while result[0]!=from:result.push_front(prev[result[0]])
   return result
  for d:Vector2i in DIR:
   var n:=c+d
   if cells.has(n) and not prev.has(n):prev[n]=c;queue.append(n)
 return []
func deck_height(c:Vector2i)->float:
 var h:=depth(c)
 if h<1:
  for d:Vector2i in DIR:h=maxf(h,depth(c+d))
 return h+.18

func species_speed_for(key:String)->float:return minf(1.0,S.DATA[key].speed)
func school_partner(i:int,id:int)->int:
 var r:Dictionary=park.population.records[i]
 var mate:=int(r.get("mate",-1))
 if mate>=0:
  var partner:int=park.population.index_of(mate)
  if partner>=0:return partner
 if not park.ecology.profile(i).group:return -1
 # Keep population order and live positions. Only query regions for eligible peers.
 for j in park.animals.size():
  var peer:Dictionary=park.population.records[j]
  if j==i or peer.species!=r.species or peer.id>=r.id or not park.relocated[j]:continue
  if region(park.construction.cell(park.animals[j].position))==id:return j
 return -1

func step_animal(i:int,dt:float)->Variant:
 var r:Dictionary=park.population.records[i];var key:String=r.species
 if not S.MARINE.has(key):return null
 var a:Node3D=park.animals[i];var id:int=region(park.construction.cell(a.position))
 var sp:=space(id,key);var profile:Dictionary=S.MARINE[key]
 if sp.cells.is_empty():
  park.actions[i]="海洋安置區失效";park.animate(i,"swim");return "water"
 var c:Vector2i=park.construction.cell(a.position)
 var previous:Dictionary=states.get(r.id,{})
 if previous.get("onshore",false) or previous.get("going_shore",false):
  if sp.shore==null or not previous.has("landing"):
   states.erase(r.id);place_animal(i,id);return "water"
  var landing:Vector2i=previous.landing
  var shore_pos:Vector3=park.construction.cell_world(sp.shore);shore_pos.y=ceiling(landing)-.12
  var water_pos:Vector3=park.construction.cell_world(landing);water_pos.y=shore_pos.y
  if previous.get("going_shore",false) or previous.get("returning",false):
   var aim:Vector3=(shore_pos if previous.get("going_shore",false) else water_pos)-a.position
   if Vector2(aim.x,aim.z).length()>.03:
    a.rotation.y=rotate_toward(a.rotation.y,atan2(aim.x,aim.z),dt*6.0)
  if previous.get("going_shore",false):
   a.position=a.position.move_toward(shore_pos,dt*species_speed_for(key))
   park.animate(i,"walk")
   if a.position.distance_to(shore_pos)<.08:previous.going_shore=false;previous.onshore=true;previous.shore_time=0.0
  elif previous.get("returning",false):
   a.position=a.position.move_toward(water_pos,dt*species_speed_for(key))
   park.animate(i,"walk")
   if a.position.distance_to(water_pos)<.08:
    previous.onshore=false;previous.returning=false;previous.rest=0.0;previous.erase("landing");previous.route=[]
  else:
   previous.shore_time+=dt;park.animate(i,"bask")
   if previous.shore_time>=4.0 or park.hunger[i]<50:previous.returning=true
  # Only raise the skinned visual. Keep the simulation path and save coordinates.
  var distance:=Vector2(a.position.x-shore_pos.x,a.position.z-shore_pos.z).length()
  var rise:=smoothstep(.10,.97,2.0-distance)
  a.set_meta("deck_offset",rise*(deck_height(sp.shore)-a.position.y)/maxf(.01,a.scale.y))
  park.actions[i]="休息岸活動"
  return "rest"
 if not sp.cells.has(c):place_animal(i,id);c=park.construction.cell(a.position)
 var max_y:float=ceiling(c)-maxf(.18,minf(1.4,S.DATA[key].length*.20))
 var min_y:float=bottom(c)+.1
 a.position.y=clampf(a.position.y,min_y,max_y)
 var st:Dictionary=states.get(r.id,{"route":[],"time":0.0,"air":0.0,"mode":"swim","rest":0.0})
 states[r.id]=st;st.time+=dt;st.air+=dt;st.rest+=dt
 var species_speed:float=S.DATA[key].speed
 var clip:="swim";var state:="water"
 var goal:Vector3=a.position
 var hungry:bool=park.hunger[i]<75
 var cruising_rest:bool=not profile.shore and not hungry and st.rest>=16.0 and park.welfare.individuals[i].energy<90.0
 if profile.air and st.air>9.0:
  clip="surface";goal.y=max_y
  if absf(a.position.y-goal.y)<.06:st.air=0.0;breaths+=1
 elif profile.shore and profile.style in ["seal","otter","turtle"] and st.rest>14 and sp.shore!=null:
  # A platform rises to the waterline, accessible across an adjacent wet cell.
  var shore:Vector2i=sp.shore
  if not st.has("landing"):
   var valid:Array=sp.cells.keys().filter(func(n):return Vector2(n-shore).length()==1)
   if not valid.is_empty():st.landing=valid[0];st.route=route(sp.cells,c,st.landing)
  if st.has("landing") and c==st.landing:
   goal=park.construction.cell_world(c);goal.y=max_y;clip="bask";state="rest"
   if a.position.distance_to(goal)<.12:st.going_shore=true
 elif profile.style=="octopus" and st.time>7 and st.time<10:
  clip="bottom_walk";goal.y=min_y;state="rest"
 elif profile.style=="jelly":
  clip="drift";goal.y=lerpf(min_y,max_y,.55+.20*sin(st.time*.55))
 if hungry and clip not in ["surface","bask"] and not st.has("landing"):
  var supply:Dictionary=park.food_supply(S.DATA[key].diet)
  for f:Vector2i in supply:
   if region(f)==id and supply[f]>0:
    var nearest:Vector2i=c
    for n:Vector2i in sp.cells:
     if Vector2(n-f).length_squared()<Vector2(nearest-f).length_squared():nearest=n
    if c!=nearest:
     if st.get("feed_destination")!=nearest or st.route.is_empty():st.route=route(sp.cells,c,nearest);st.feed_destination=nearest
     break
    clip="water_forage";park.eating[i]+=dt
    if park.eating[i]>=1.0:
     supply[f]-=1;park.eating[i]=0.0;park.hunger[i]=minf(100,park.hunger[i]+35);meals+=1;st.erase("feed_destination")
    break
 if clip not in ["surface","bask","water_forage"] and not hungry and not cruising_rest and not st.has("landing") and profile.style not in ["jelly","octopus"]:
  # Bounded schooling and courtship: follow a real same-species individual, not decorative fish.
  var partner:=school_partner(i,id)
  if partner>=0 and partner!=i and park.same_habitat(i,partner):
   var peer:Vector3=park.animals[partner].position
   var peer_cell:Vector2i=park.construction.cell(peer)
   if sp.cells.has(peer_cell) and (r.mate>=0 or a.position.distance_to(peer)>2.4):
    if peer_cell==c:
     var offset:Vector3=(a.position-peer).normalized()*.55
     goal=peer+offset;goal.y=clampf(goal.y,min_y,max_y)
     a.position=a.position.move_toward(goal,dt*species_speed)
     park.animate(i,"swim");park.actions[i]="群體巡遊";return "water"
    if st.get("social_cell")!=peer_cell or st.route.is_empty():
     st.social_cell=peer_cell;st.route=route(sp.cells,c,peer_cell)
     if not st.route.is_empty():st.route.pop_front()
 if clip not in ["surface","bask","water_forage"]:
  if st.route.is_empty():
   var choices:Array=sp.cells.keys()
   if choices.size()>1:
    var to:Vector2i=choices[(r.id+int(st.time*3))%choices.size()]
    st.route=route(sp.cells,c,to)
    if not st.route.is_empty():st.route.pop_front()
  if not st.route.is_empty():
   var next:Vector2i=st.route[0]
   goal=park.construction.cell_world(next)
   var safe_low:float=maxf(min_y,bottom(next)+.15)
   goal.y=clampf(lerpf(safe_low,max_y,.45+.24*sin(float(next.x+next.y+r.id))),safe_low,max_y)
   if clip=="bottom_walk":goal.y=safe_low
   if a.position.y<safe_low-.04:goal.x=a.position.x;goal.z=a.position.z
   elif a.position.distance_to(goal)<.16:st.route.pop_front()
  if profile.style=="jelly":clip="drift"
  elif profile.style=="octopus":clip="bottom_walk"
  elif st.time>4 and fmod(st.time,9)<2:clip="swim_fast"
 if clip=="water_forage":goal=a.position;state="eat"
 if cruising_rest and clip not in ["surface","water_forage"]:
  state="rest";clip="drift" if profile.style=="jelly" else "bottom_walk" if profile.style=="octopus" else "swim"
  if st.rest>=20.0:st.rest=0.0
 var direction:Vector3=goal-a.position
 if Vector2(direction.x,direction.z).length()>.03:a.rotation.y=lerp_angle(a.rotation.y,atan2(direction.x,direction.z),minf(1,dt*4))
 a.position=a.position.move_toward(goal,dt*species_speed*(.45 if state=="rest" and cruising_rest else 1.4 if clip=="swim_fast" else 1.0))
 park.actions[i]="低速巡游休息" if cruising_rest and state=="rest" else {"surface":"水面換氣","water_forage":"水中覓食","bask":"休息岸邊","bottom_walk":"海底活動","drift":"浮游","swim_fast":"加速巡遊"}.get(clip,"水下巡遊")
 park.animate(i,"swim" if clip=="bask" and st.has("landing") else clip)
 # Marine hydration is homeostatic, not terrestrial drinking.
 park.welfare.individuals[i].water=100.0
 return state
func tunnel_node(c:Vector2i)->Vector3i:return Vector3i(c.x,-1,c.y)
func surface_node(c:Vector2i)->Vector3i:return Vector3i(c.x,0,c.y)
func tunnel_path(id:int)->Array:
 var cells:Dictionary={}
 for c:Vector2i in tunnels:
  if region(c)==id and tanks.has(c):cells[c]=true
 var ends:Array=[]
 for c:Vector2i in cells:
  if tunnels[c]!="entrance":continue
  for d:Vector2i in DIR:
   var n:=c+d
   if park.guests.reachable.has(n):ends.append([c,n])
 for a in ends:
  for b in ends:
   if a[0]==b[0] or a[1]==b[1]:continue
   var r:=route(cells,a[0],b[0])
   if r.size()>=2:
    var path:Array=[a[1]];path.append_array(r);path.append(b[1])
    return path
 return []
func tunnel_edit(c:Variant,k:String)->bool:
 if not c is Vector2i or not tanks.has(c) or depth(c)<3 or props.has(c):return fail("隧道需要三公尺以上水槽及空地")
 if has_marine(region(c)) or pending(region(c)) or park.visitors.any(func(g):return g.has("aquarium_tour")):return fail("請先清空動物及遊客，避免結構改變")
 if k=="remove":tunnels.erase(c);return commit("已拆除隧道格",0)
 if park.cash<35:return fail("資金不足")
 tunnels[c]=k
 return commit("已施工；須接通兩個公共道路出入口",35)
func choose_guest(g:Dictionary)->bool:
 if g.get("aquarium_done",false) or g.leave:return false
 var active_count:=0
 for v in park.visitors:
  if v.has("aquarium_tour"):active_count+=1
 if active_count>=4:return false
 var ids:Dictionary={}
 for c:Vector2i in tunnels:ids[region(c)]=true
 for id:int in ids:
  var path:=tunnel_path(id)
  if path.is_empty() or not has_marine(id):continue
  if park.guests.goal(g,path[0],"aquarium_entry"):
   g.aquarium_tour={"path":path,"layers":path.map(func(c):return tunnel_node(c) if tunnels.has(c) else surface_node(c)),"index":1,"seen":0.0}
   return true
 return false
func step_guest(g:Dictionary,dt:float)->bool:
 if not g.has("aquarium_tour") or not g.path.is_empty():return false
 var tour:Dictionary=g.aquarium_tour
 var path:Array=tour.path
 var index:int=tour.index
 if index>=path.size():
  g.erase("aquarium_tour");g.aquarium_done=true;g.state="choose";crossings+=1
  g.satisfaction=minf(100,g.satisfaction+minf(12,tour.seen*.8))
  if tour.seen>1.0:
   if park.challenge.is_story():park.challenge.career.underwater_views+=1
   park.guests.sightings+=1
   if not g.paid:
    var donation:int=mini(g.budget,9);g.paid=true;g.budget-=donation;park.cash+=donation;park.ledger[1]+=donation
   for cell:Vector2i in path:
    if tunnels.has(cell):
     for i in members(region(cell)):
      var k:String=park.population.records[i].species
      if not g.observed.has(k):g.observed.append(k);park.guests.species_visits[k]=park.guests.species_visits.get(k,0)+1
     break
  return true
 var c:Vector2i=path[index];var target:Vector3=park.construction.cell_world(c)
 target.y=.22 if index<path.size()-1 else 0.0
 var crowd:=0
 for other in park.visitors:
  if other.has("aquarium_tour") and other.node.position.distance_to(g.node.position)<1.5:crowd+=1
 var velocity:=1.15/maxf(1,crowd*.55)
 var delta:Vector3=target-g.node.position
 g.node.position=g.node.position.move_toward(target,velocity*dt)
 # Render on the deck while preserving the separate navigation layer at .22 m.
 var contact:=lerpf(.0825,.0565,clampf(g.node.position.y/.22,0.,1.))
 park.guests.pose(g,dt,true,delta,velocity,contact-g.node.position.y)
 for n in 4:g.needs[n]=maxf(0,g.needs[n]-.15*dt)
 g.experience.time+=dt
 if g.node.position.distance_to(target)<.05:tour.index+=1
 if tunnels.has(c):
  var visible:=0
  for i in members(region(c)):
   if park.animals[i].position.distance_to(g.node.position+Vector3.UP*1.0)<8:visible+=1
  if visible>0:tour.seen+=dt;g.seen+=dt;g.experience.quality+=65.0*dt
  g.age+=dt
 return true
func observe(c:Variant)->bool:
 if visiting!=null:
  park.camera.environment=prior_environment
  prior_environment=null
  park.camera.global_transform=old_camera;park.camera.projection=old_projection;park.camera.fov=old_fov;visiting=null;return true
 if not c is Vector2i or not tunnels.has(c):return false
 old_camera=park.camera.global_transform;old_projection=park.camera.projection;old_fov=park.camera.fov;visiting=c
 clear_sightline()
 prior_environment=park.camera.environment
 var water_env:Environment=prior_environment if prior_environment!=null else park.get_world_3d().environment
 var underwater:Environment=water_env.duplicate() if water_env!=null else Environment.new()
 underwater.fog_enabled=true
 underwater.fog_density=.114
 underwater.fog_light_color=Color("166878")
 underwater.fog_light_energy=.93
 underwater.background_mode=Environment.BG_COLOR
 underwater.background_color=Color("186678")
 underwater.ambient_light_color=Color("a5d8db")
 park.camera.environment=underwater
 park.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;park.camera.fov=72
 var pos:Vector3=park.construction.cell_world(c)+Vector3.UP*1.1
 park.camera.position=pos;park.camera.look_at(pos+Vector3(.5,.45,1))
 return true
func details(c:Variant)->String:
 if not c is Vector2i:return "水族館｜請選擇封閉棲地"
 var id:int=region(c);var cells:=tank_cells(id)
 var volume:=0.0
 for cell:Vector2i in cells:volume+=4*depth(cell)
 return "水族館｜%d 格｜%.0f m³｜深 %.1f m｜水質/溶氧 %.0f%%｜隧道通過 %d"%[cells.size(),volume,depth(c),quality(id),crossings]
func batch(items:Array,color:Color,glass:=false,wave:=false,bed:=false):
 if items.is_empty():return
 var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
 # Transparent boundaries use one two-sided face. Adjacent cells then
 # share a seamless edge without shading paired box faces and inner seams.
 var mesh:PrimitiveMesh=QuadMesh.new() if glass or wave else BoxMesh.new()
 var material:=StandardMaterial3D.new()
 material.albedo_color=color;material.roughness=.75
 if glass:material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;material.cull_mode=BaseMaterial3D.CULL_DISABLED
 if wave:
  mesh.material=preload("res://ParkShore.gd").water("marine")
 elif bed:
  var sand:=ShaderMaterial.new()
  sand.shader=preload("res://art/seabed.gdshader")
  sand.set_shader_parameter("sand",preload("res://art/formal/terrain/desert.jpg"))
  mesh.material=sand
 elif glass:
  var panel:=ShaderMaterial.new()
  panel.shader=preload("res://art/gallery.gdshader")
  panel.set_shader_parameter("laminated",true)
  mesh.material=panel
 else:mesh.material=material
 mm.mesh=mesh;mm.instance_count=items.size()
 for i in items.size():
  var tr:Transform3D=items[i]
  if wave or (glass and tr.basis.y.y<minf(tr.basis.x.x,tr.basis.z.z)):tr.basis=tr.basis*Basis(Vector3.RIGHT,-PI*.5)
  elif glass and tr.basis.x.x<tr.basis.z.z:tr.basis=tr.basis*Basis(Vector3.UP,PI*.5)
  mm.set_instance_transform(i,tr)
 var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;root.add_child(n)
func bar(a:Array,p:Vector3,size:Vector3):a.append(Transform3D(Basis.from_scale(size),p))
func draw():
 for n in root.get_children():root.remove_child(n);n.queue_free()
 var floors:Array=[];var walls:Array=[];var surface:Array=[];var frames:Array=[];var tunnel_glass:Array=[];var beds:Array=[]
 var kit:=preload("res://ParkGallery.gd").new()
 var columns:Dictionary={}
 for c:Vector2i in tanks:
  var p:Vector3=park.construction.cell_world(c);var h:float=depth(c)
  if not tunnels.has(c):bar(beds,p+Vector3.UP*.055,Vector3(2,.11,2))
  bar(surface,p+Vector3.UP*(h+.1),Vector3(2,.025,2))
  for d:Vector2i in DIR:
   var adjacent:=depth(c+d)
   if adjacent>=h-.01:continue
   var q:=p+Vector3(d.x,0,d.y)
   var door:bool=tunnels.get(c)=="entrance" and park.guests.road(c+d)
   var low:=2.14 if door else adjacent+.1
   var height:=h+.1-low
   var size:=Vector3(.04,height,2) if d.x!=0 else Vector3(2,height,.04)
   bar(walls,q+Vector3.UP*(low+height*.5),size)
   bar(frames,q+Vector3.UP*(h+.1),Vector3(size.x+.10,.12,size.z+.10))
   var yaw:=atan2(float(d.x),float(d.y))
   if door:kit.put("portal",q,yaw)
   elif adjacent==0.:kit.put("rim",q,yaw)
   for side in [-1,1]:
    var post:=q+Vector3(-d.y*side,0,d.x*side)
    columns[post]=maxf(h+.095,columns.get(post,0.))
  if tunnels.has(c):
   var directions:Array=DIR.filter(func(d):return tunnels.has(c+d) or (tunnels[c]=="entrance" and park.guests.road(c+d)))
   var straight:bool=directions.size()==2 and directions[0]==-directions[1]
   var angle:=0. if straight and directions[0].x==0 else PI/2
   kit.put("walkway",p,angle)
   if straight:
    kit.put("vault",p,angle)
    kit.put("rib",p+Vector3(directions[0].x,0,directions[0].y),angle)
   else:
    bar(tunnel_glass,p+Vector3.UP*1.88,Vector3(2,.028,2))
   for d:Vector2i in DIR:
    if directions.has(d):continue
    var q:=p+Vector3(d.x,0,d.y)
    kit.put("runner",p+Vector3(d.x,0,d.y)*.916,atan2(float(d.x),float(d.y)))
    if not straight:
     bar(tunnel_glass,q+Vector3.UP*.96,Vector3(.04,1.84,2) if d.x!=0 else Vector3(2,1.84,.04))
 for pos:Vector3 in columns:kit.put("mullion",pos,0.,Vector3(1,columns[pos],1))
 for c:Vector2i in props:
  var p:Vector3=park.construction.cell_world(c)
  match props[c]:
   "coral":
    kit.put("coral",p,float((c.x*3+c.y)%7))
    ART.add(root,"world/rock_largeA",p+Vector3.UP*.10,Vector3(.89,.31,.84))
   "seagrass":ART.add(root,"world/grass_leafs",p+Vector3.UP*.12,Vector3(1.25,.65,1.25))
   "cave","rock":ART.add(root,"world/rock_largeA",p+Vector3.UP*.1,Vector3(1.65,.85,1.65))
   "shore":kit.put("landing",p+Vector3.UP*deck_height(c))
   "surface_view":
    var h:=depth(c)
    if h<1:
     for d:Vector2i in DIR:h=maxf(h,depth(c+d))
    bar(floors,p+Vector3.UP*(h-.08),Vector3(1.85,.22,1.85))
   "sand":bar(floors,p+Vector3.UP*.15,Vector3(1.9,.12,1.9))
   "glass","reinforced":bar(frames,p+Vector3.UP*.55,Vector3(1.8,1.1,.08))
   _:kit.put(props[c],p)
 kit.mount_all(root)
 posts=root.get_node_or_null("Gallery_mullion")
 batch(beds,Color.WHITE,false,false,true)
 batch(floors,Color("b4c2ac"));batch(frames,Color("235262"));batch(walls,Color(.17,.65,.78,.18),true);batch(surface,Color(.14,.65,.78,.24),true,true);batch(tunnel_glass,Color(.7,.93,.96,.18),true)
func snapshot()->Dictionary:return {"tanks":tanks.duplicate(true),"props":props.duplicate(),"tunnels":tunnels.duplicate(),"crossings":crossings,"meals":meals,"breaths":breaths}
func restore(data:Variant):
 tanks.clear();props.clear();tunnels.clear();states.clear();cache.clear()
 if not data is Dictionary:return
 for c in data.get("tanks",{}):
  var row:Variant=data.tanks[c]
  if c is Vector2i and available(c) and row is Dictionary and row.has_all(["depth","temp","setpoint","salt","oxygen","quality"]) and float(row.depth)>=2 and float(row.depth)<=9:tanks[c]=row.duplicate()
 for c in data.get("props",{}):
  if c is Vector2i and park.habitats.usable(region(c)) and PROPS.has(data.props[c]):props[c]=data.props[c]
 for c in data.get("tunnels",{}):
  if c is Vector2i and tanks.has(c) and depth(c)>=3:tunnels[c]=data.tunnels[c]
 crossings=int(data.get("crossings",0));meals=int(data.get("meals",0));breaths=int(data.get("breaths",0))
 reconcile()
