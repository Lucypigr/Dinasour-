extends Node3D
## Bounded grid-based public transport. Passenger state belongs to the actual guest.
const TYPES={
 "train":{"label":"園區小火車","unit":9,"station":42,"vehicle":68,"speed":4.0,"cap":8,"upkeep":6,"fare":4,"color":"b65c42"},
 "safari":{"label":"野生動物遊獵車","unit":6,"station":32,"vehicle":52,"speed":3.1,"cap":5,"upkeep":5,"fare":3,"color":"b3a05b"},
 "cable":{"label":"空中觀景纜車","unit":15,"station":68,"vehicle":85,"speed":4.4,"cap":4,"upkeep":9,"fare":5,"color":"4a9baf"},
 "boat":{"label":"水上觀光船","unit":5,"station":40,"vehicle":58,"speed":2.8,"cap":6,"upkeep":6,"fare":4,"color":"477b9e"}}
const DIRS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const MAX_ROUTES=8
const MAX_NODES=64
const REPAIR=12
const ART=preload("res://ParkTransportArt.gd")
var park:Node
var routes:Dictionary={}
var next_id:=1
var paid_income:=0
var paid_repairs:=0
var rides:=0
var built:=0
var viewed:=0
var public_water:Dictionary={}
var geometry:=Node3D.new()
var visual:Dictionary={}
var active:=false
var previous_speed:=1
var hidden_controls:Array=[]
var panel:=PanelContainer.new()
var status:=Label.new()
var type_menu:=OptionButton.new()
var route_menu:=OptionButton.new()
var draft:Array=[]
var stops:Array=[]
var ring:=false
var editing:=0
var mode:="node"
var selected:=0
var ghost:=Node3D.new()
var controls:=VBoxContainer.new()
var tick:=0.0
func _init(p:Node):park=p
func _ready():add_child(geometry);add_child(ghost)
func m()->RefCounted:return park.construction
func fence(c:Vector2i)->bool:return park.advanced_build.fenced(c)
func occupied(c:Vector2i)->bool:
 return park.advanced_build.occupied(c) or m().modules.has(c) or park.aviary.roofs.has(c)
func ground(c:Vector2i)->bool:
 return m().within_cell(c) and not m().protected_path(c) and not park.staff.road(c) and not occupied(c) and not fence(c) and park.habitats.region_at(c)<0 and not m().wet_cells.has(c) and not m().decks.has(m().upper_node(c))
func cell_ok(c:Vector2i,kind:String,ignore:int=0)->bool:
 if not m().within_cell(c) or m().protected_path(c) or occupied(c) or park.habitats.region_at(c)>=0 or fence(c):return false
 if m().transport_cells.has(c) and m().transport_cells[c]!=ignore and not (kind in ["boat","cable"] and m().transport_cells[c]==-1):return false
 if kind=="boat":return public_water.has(c) and m().wet_cells.has(c) and park.wetland.depth(c)>=.45 and (not m().decks.has(m().upper_node(c)) or m().decks[m().upper_node(c)][0]>=4.5)
 if kind=="cable":
  return not m().decks.has(m().upper_node(c)) and m().height_at(m().cell_world(c))<=1.0 and not park.staff.road(c)
 return ground(c) and m().flat_cell(c)
func bridge_clear(c:Vector2i,height:float)->bool:
 if not m().transport_cells.has(c):return true
 if height<4.5:return false
 var id:int=m().transport_cells[c]
 return id==-1 or routes.has(id) and routes[id].kind=="boat" and routes[id].nodes.has(c)
func station_access(c:Vector2i,kind:String,ignore:int=0)->Variant:
 for d:Vector2i in DIRS:
  var a:=c+d
  if park.guests.reachable.has(a) and not m().is_upper(a) and not m().fences.has(park.habitats.edge(c,a)):return a
 if kind=="boat":
  for d:Vector2i in DIRS:
   var mid:=c+d
   var a:=c+d*2
   if ground(mid) and (not m().transport_cells.has(mid) or m().transport_cells[mid]==ignore) and park.guests.reachable.has(a) and not m().is_upper(a):return a
 return null
func distance(a:Vector2i,b:Vector2i)->int:return absi(a.x-b.x)+absi(a.y-b.y)
func plan(kind:String,nodes:Array,indices:Array,loop:bool=false,vehicles:int=1,ignore:int=0)->Dictionary:
 var bad={"valid":false,"reason":"路線不合法","price":0}
 if not TYPES.has(kind) or nodes.size()<maxi(3,vehicles*3) or nodes.size()>MAX_NODES or indices.size()<2 or indices.size()>8 or vehicles<1 or vehicles>3 or vehicles>indices.size():return bad
 if not loop and (not indices.has(0) or not indices.has(nodes.size()-1)):bad.reason="往返路線兩端需要車站";return bad
 var seen:Dictionary={}
 for i in nodes.size():
  if not nodes[i] is Vector2i:return bad
  var c:Vector2i=nodes[i]
  if seen.has(c) or not cell_ok(c,kind,ignore) or (i>0 and distance(c,nodes[i-1])!=1):
   bad.reason="地格重疊、障礙、水深、棲地或不連續";return bad
  seen[c]=true
 if loop and distance(nodes[0],nodes[-1])!=1:bad.reason="環線首尾必須相鄰";return bad
 var stations:Dictionary={}
 var anchors:Dictionary={}
 for i in indices:
  if not i is int or i<0 or i>=nodes.size() or stations.has(i):return bad
  var a:Variant=station_access(nodes[i],kind,ignore)
  if a==null or anchors.has(a):bad.reason="車站需連接不同可達步道";return bad
  stations[i]=a;anchors[a]=true
 var t:Dictionary=TYPES[kind]
 return {"valid":true,"reason":"","price":t.unit*nodes.size()+t.station*stations.size()+t.vehicle*vehicles,"kind":kind,"nodes":nodes.duplicate(),"stations":stations,"loop":loop,"count":vehicles}
func make_vehicle(r:Dictionary,slot:int)->Dictionary:
 var ids:Array=r.stations.keys();ids.sort()
 var idx:int=ids[slot%ids.size()]
 return {"pos":float(idx),"dir":1 if r.loop or idx<r.nodes.size()-1 else -1,"dwell":2.0+slot*2,"riders":{},"halt":true}
func construct(kind:String,nodes:Array,indices:Array,loop:=false,count:=1)->int:
 var p:=plan(kind,nodes,indices,loop,count)
 if routes.size()>=MAX_ROUTES or not p.valid or park.crisis.closed() or park.cash<p.price or not park.economy.allows("build",p.price):return 0
 var id:=next_id;next_id+=1
 var r:Dictionary=p.duplicate(true)
 r.erase("valid");r.erase("reason");r.erase("price")
 r.merge({"id":id,"enabled":false,"remove":false,"fare":TYPES[kind].fare,"health":100.0,"income":0,"cost":0.0,"repairs":0,"boarded":0,"delivered":0,"wait_sum":0.0,"load_sum":0.0,"load_time":0.0,"views":0,"vehicles":[],"speed":1.0,"interval":3.0})
 for i in count:r.vehicles.append(make_vehicle(r,i))
 park.cash-=p.price;park.ledger[2]+=p.price
 routes[id]=r;built+=1;reserve();rebuild();park.persist()
 return id
func reserve():
 m().transport_cells.clear()
 for c in public_water:m().transport_cells[c]=-1
 for id in routes:
  var r:Dictionary=routes[id]
  for c in r.nodes:m().transport_cells[c]=id
  for i in r.stations:
   var a:Vector2i=r.stations[i];var c:Vector2i=r.nodes[i]
   if distance(a,c)==2:m().transport_cells[(a+c)/2]=id
func access_ok(c:Vector2i,a:Vector2i,kind:String,id:int)->bool:
 if not park.guests.reachable.has(a) or m().is_upper(a):return false
 if distance(c,a)==1:return not m().fences.has(park.habitats.edge(c,a))
 if kind!="boat" or distance(c,a)!=2 or (c.x!=a.x and c.y!=a.y):return false
 var mid:Vector2i=(c+a)/2
 return ground(mid) and (not m().transport_cells.has(mid) or m().transport_cells[mid]==id)
func valid_route(r:Dictionary)->bool:
 for c in r.nodes:
  if not cell_ok(c,r.kind,r.id):return false
 for i in r.stations:
  if not access_ok(r.nodes[i],r.stations[i],r.kind,r.id):return false
 return true
func can_rebuild()->bool:
 for r in routes.values():
  if not valid_route(r):return false
 return true
func reason(r:Dictionary)->String:
 if r.remove:return "拆除中"
 if not r.enabled:return "停駛"
 if r.health<45:return "故障"
 if park.crisis.closed():return "園區緊急"
 if park.climate.active() and (park.climate.kind=="storm" or (r.kind in ["boat","cable"] and park.climate.kind=="snow")):return "天候"
 if not r.get("topology_ok",true):return "路線失效"
 return ""
func set_enabled(id:int,on:bool)->bool:
 if not routes.has(id):return false
 var r:Dictionary=routes[id]
 if on and (r.remove or not valid_route(r)):return false
 r.enabled=on;r.topology_ok=valid_route(r)
 if not on:cancel_waiters(id)
 park.persist();return true
func change_fare(id:int,delta:int):
 if routes.has(id):routes[id].fare=clampi(routes[id].fare+delta,0,12);park.persist()
func change_fleet(id:int,delta:int)->bool:
 if not routes.has(id):return false
 var r:Dictionary=routes[id]
 if r.enabled or not empty_fleet(r):return false
 var n:=clampi(r.count+delta,1,3)
 if n==r.count or r.nodes.size()<n*3 or n>r.stations.size():return false
 var price:int=TYPES[r.kind].vehicle*maxi(0,n-r.count)
 if park.cash<price or not park.economy.allows("build",price):return false
 park.cash-=price;park.ledger[2]+=price;r.count=n;r.vehicles.clear()
 for i in n:r.vehicles.append(make_vehicle(r,i))
 rebuild();park.persist();return true
func empty_fleet(r:Dictionary)->bool:return r.vehicles.all(func(v):return v.riders.is_empty() and v.halt)
func modify(id:int,nodes:Array,indices:Array,loop:bool)->bool:
 if not routes.has(id):return false
 var r:Dictionary=routes[id]
 if r.enabled or not empty_fleet(r):return false
 var p:=plan(r.kind,nodes,indices,loop,r.count,id)
 if not p.valid:return false
 var added:int=nodes.filter(func(c):return not r.nodes.has(c)).size()
 var count:int=0
 for i in p.stations:
  if not r.stations.values().has(p.stations[i]):count+=1
 var price:int=added*TYPES[r.kind].unit+count*TYPES[r.kind].station
 if park.cash<price or not park.economy.allows("build",price):return false
 park.cash-=price;park.ledger[2]+=price
 r.nodes=p.nodes;r.stations=p.stations;r.loop=loop;r.vehicles.clear()
 for i in r.count:r.vehicles.append(make_vehicle(r,i))
 reserve();rebuild();park.persist();return true
func remove_route(id:int)->bool:
 if not routes.has(id):return false
 routes[id].enabled=false;routes[id].remove=true;cancel_waiters(id)
 if empty_fleet(routes[id]):routes.erase(id);reserve();rebuild()
 park.persist();return true
func cancel_waiters(id:int):
 for g in park.visitors:
  if g.get("transit",{}).get("route",0)==id and g.state!="transport_ride":release_guest(g)
func release_guest(g:Dictionary):
 g.erase("transit");g.state="choose";g.path=[];g.wait=0.0;g.queue_wait=0.0;g["transport_cooldown"]=g.age+12.0
func disembark(g:Dictionary,r:Dictionary,idx:int,complete:bool):
 var a:Vector2i=r.stations[idx]
 if not park.guests.reachable.has(a):a=park.guests.START
 g.node.position=m().walk_world(a)
 park.guests.pose(g,0.,false)
 release_guest(g)
 if complete:r.delivered+=1;rides+=1;g["transport_done"]=true
func guest(id:int)->Dictionary:
 for g in park.visitors:
  if g.id==id:return g
 return {}
func queue_count(id:int,index:int=-1)->int:
 var n:=0
 for g in park.visitors:
  if g.state=="transport_queue" and g.get("transit",{}).get("route",0)==id and (index<0 or g.transit.from==index):n+=1
 return n
func route_time(r:Dictionary,a:int,b:int)->float:
 var count:int=absi(a-b)
 if r.loop:count=posmod(b-a,r.nodes.size())
 return count*2.0/(TYPES[r.kind].speed*r.speed)+r.interval
func expected_wait(r:Dictionary,a:int)->float:
 var best:=120.0
 for v in r.vehicles:
  var cells:float=absf(v.pos-a)
  if r.loop:cells=fposmod(a-v.pos,r.nodes.size())
  elif (a-v.pos)*v.dir<0:cells=absf(v.pos-(r.nodes.size()-1 if v.dir>0 else 0))+absf(a-(r.nodes.size()-1 if v.dir>0 else 0))
  best=minf(best,cells*2.0/(TYPES[r.kind].speed*r.speed)+v.dwell)
 return best+float(queue_count(r.id,a))*r.interval/maxi(1,r.count*TYPES[r.kind].cap)
func choose(g:Dictionary,travel:Dictionary)->bool:
 if routes.is_empty() or g.get("transport_done",false) or g.age<3.0 or g.age<g.get("transport_cooldown",0.0) or g.needs.min()<37 or g.leave:return false
 var profile:Dictionary=park.guests.EXP.profile(g)
 var best:=0.0;var choice:Dictionary={}
 for r in routes.values():
  if not reason(r).is_empty() or g.budget<r.fare or r.fare>4+int(profile.view*2):continue
  for a in r.stations:
   var from:Vector2i=r.stations[a]
   if not travel.has(from):continue
   var wait:float=expected_wait(r,a)
   for b in r.stations:
    if a==b:continue
    var to:Vector2i=r.stations[b]
    var ride:=route_time(r,a,b)
    if ride+wait+float(travel[from])>minf(44.0,profile.stay+10-g.age):continue
    var attraction:=0.0
    for v in park.guests.views:
     if g.observed.has(v.key):continue
     if distance(to,m().physical_cell(v.cell))<=4:attraction=maxf(attraction,8.0*profile.view)
    var saving:float=float(travel.get(to,80.0))-float(travel[from])-wait-ride
    var score:float=4.5*profile.view+attraction+saving*.6-r.fare*.7-float(travel[from])*.25-wait*.35
    if r.kind=="safari" or r.kind=="cable":score+=2.0*profile.view
    if r.kind=="boat":score+=1.5*profile.scenery
    if score>best:best=score;choice={"route":r.id,"from":a,"to":b,"arrived":0.0}
 if choice.is_empty():return false
 if not park.guests.goal(g,routes[choice.route].stations[choice.from],"transport_walk"):return false
 g.transit=choice;return true
func step_guest(g:Dictionary,dt:float)->bool:
 if not g.has("transit"):return false
 var tr:Dictionary=g.transit
 if not routes.has(tr.route):release_guest(g);return false
 var r:Dictionary=routes[tr.route]
 if g.state=="transport_ride":return true
 if not reason(r).is_empty() or g.leave or g.needs.min()<20 or g.budget<r.fare:
  release_guest(g);return false
 if g.state=="transport_walk":
  if not g.path.is_empty():park.guests.walk_route(g,dt);return true
  g.state="transport_queue";tr.arrived=park.elapsed;g.queue_wait=0.0
 if g.state=="transport_queue":
  g.queue_wait+=dt;park.guests.experience(g).wait+=dt
  var a:Vector2i=r.stations[tr.from]
  var crowd:=queue_count(r.id,tr.from)
  var offset:=Vector3(float(g.id%3-1)*.32,0,float(g.id%4)*.25-.4)
  if park.guests.approach_slot(g,m().walk_world(a)+offset,dt):park.guests.pose(g,dt,false)
  if g.queue_wait>maxf(15.0,route_time(r,tr.from,tr.to)+8.0) or crowd>24:
   g.abandons+=1;release_guest(g)
 return true
func board(r:Dictionary,v:Dictionary,index:int):
 var line:Array=park.visitors.filter(func(g):return g.state=="transport_queue" and g.get("transit",{}).get("route",0)==r.id and g.transit.from==index)
 line.sort_custom(func(a,b):return a.transit.arrived<b.transit.arrived)
 for g in line:
  if v.riders.size()>=TYPES[r.kind].cap:break
  if g.budget<r.fare or g.needs.min()<20:release_guest(g);continue
  if not r.loop and signi(g.transit.to-index)!=v.dir:continue
  g.budget-=r.fare;park.cash+=r.fare;park.guests.shop_income+=r.fare;park.economy.extras.transport_sales+=r.fare
  park.guests.experience(g).spend+=r.fare
  r.income+=r.fare;paid_income+=r.fare;r.boarded+=1;r.wait_sum+=g.queue_wait
  v.riders[g.id]=g.transit.to
  g.state="transport_ride";g.path=[];g.queue_wait=0.0
func world(r:Dictionary,pos:float)->Vector3:
 var n:int=r.nodes.size()
 var i:=clampi(floori(pos),0,n-1)
 var j: int=(i+1)%n if r.loop else mini(i+1,n-1)
 var p:Vector3=m().cell_world(r.nodes[i]).lerp(m().cell_world(r.nodes[j]),pos-floorf(pos))
 if r.kind=="cable":p.y=4.0
 elif r.kind=="boat":p.y=park.wetland.SURFACE+.12
 else:p.y=m().height_at(p)+.16
 return p
func direction(r:Dictionary,v:Dictionary)->Vector3:
 var p:Vector3=world(r,v.pos)
 var next:float=v.pos+float(v.dir)*.15
 if r.loop:next=fposmod(next,r.nodes.size())
 else:next=clampf(next,0,r.nodes.size()-1)
 var d:Vector3=world(r,next)-p
 if d.length()<.001:d=p-world(r,clampf(v.pos-float(v.dir)*.15,0,r.nodes.size()-1))
 return d.normalized()
func arrival(r:Dictionary,v:Dictionary,idx:int,closed:bool):
 for uid in v.riders.keys():
  var g:=guest(uid)
  if g.is_empty():v.riders.erase(uid);continue
  if closed or v.riders[uid]==idx or g.needs.min()<10 or g.age>park.guests.EXP.profile(g).stay+30.0:
   disembark(g,r,idx,v.riders[uid]==idx);v.riders.erase(uid)
 if not r.loop:
  if idx==0:v.dir=1
  if idx==r.nodes.size()-1:v.dir=-1
 v.dwell=r.interval;v.halt=closed
 if not closed:board(r,v,idx)
func move_vehicle(r:Dictionary,v:Dictionary,dt:float,closed:bool):
 if v.halt:
  if closed:return
  v.halt=false
  var idx:=roundi(v.pos)
  if r.stations.has(idx):arrival(r,v,idx,false)
 if v.dwell>0:
  v.dwell=maxf(0,v.dwell-dt)
  if closed and r.stations.has(roundi(v.pos)) and is_equal_approx(v.pos,roundf(v.pos)):arrival(r,v,roundi(v.pos),true)
  elif not closed and r.stations.has(roundi(v.pos)) and is_equal_approx(v.pos,roundf(v.pos)):board(r,v,roundi(v.pos))
  return
 var remaining:float=TYPES[r.kind].speed*r.speed*dt/2.0
 while remaining>.00001:
  var next:int=floori(v.pos+0.00001)+1 if v.dir>0 else ceili(v.pos-0.00001)-1
  var dist:float=absf(next-v.pos)
  if remaining+0.00001<dist:v.pos+=remaining*v.dir;break
  remaining-=dist;v.pos=float(next)
  if r.loop:v.pos=fposmod(v.pos,r.nodes.size())
  var idx:=roundi(v.pos)
  if r.stations.has(idx):arrival(r,v,idx,closed);break
  if not r.loop and (idx<=0 or idx>=r.nodes.size()-1):break
func observe(r:Dictionary,v:Dictionary):
 if v.riders.is_empty():return
 var p:=world(r,v.pos)
 var samples:Dictionary={}
 for view in park.guests.views:
  if samples.has(view.key):continue
  if distance(m().cell(p),m().physical_cell(view.cell))>6:continue
  var sample:Dictionary=park.guests.view_sample(view,p,10.0 if r.kind=="cable" else 6.5)
  if sample.quality>=18:samples[view.key]=sample
 for uid in v.riders:
  var g:=guest(uid)
  if g.is_empty():continue
  for key in samples:
   if g.observed.has(key):continue
   var sample:Dictionary=samples[key]
   park.guests.record_sample(g,key,m().cell(p),sample)
   r.views+=1;viewed+=1
   g.satisfaction=clampf(g.satisfaction+(sample.quality-45)*.035,0,100)
func step(dt:float):
 if routes.is_empty():return
 tick+=dt;var sample:=tick>=1.0
 if sample:tick=0.0
 var changed:=false
 for id in routes.keys():
  var r:Dictionary=routes[id]
  if sample or not r.has("topology_ok"):r.topology_ok=valid_route(r)
  var why:String=reason(r)
  r.reason=why
  if not why.is_empty():cancel_waiters(id)
  var rate:float=upkeep_for(r)
  r.cost+=rate*dt/park.economy.DAY_SECONDS
  if why.is_empty():r.health=maxf(0.0,r.health-dt*.075*r.count*(1.4 if park.climate.active() and park.climate.kind=="rain" else 1.0))
  for i in r.vehicles.size():
   var v:Dictionary=r.vehicles[i]
   if why=="路線失效":
    var nearest:int=r.stations.keys()[0]
    for station in r.stations:
     if absf(v.pos-station)<absf(v.pos-nearest):nearest=station
    v.pos=float(nearest);arrival(r,v,nearest,true)
   else:move_vehicle(r,v,dt,not why.is_empty())
   var pos:=world(r,v.pos);var d:=direction(r,v)
   var node:Node3D=visual.get([id,i])
   if is_instance_valid(node):node.position=pos;if_direction(node,d)
   var seat:=0
   for uid in v.riders.keys():
    var g:=guest(uid)
    if g.is_empty():v.riders.erase(uid);continue
    seat_guest(r,v,g,seat)
    seat+=1
   r.load_sum+=v.riders.size()*dt;r.load_time+=TYPES[r.kind].cap*dt
   if sample:observe(r,v)
  if r.remove and empty_fleet(r):routes.erase(id);changed=true
 if changed:reserve();rebuild()
func seat_guest(r:Dictionary,v:Dictionary,g:Dictionary,seat:int):
 var pos:=world(r,v.pos)
 var d:=direction(r,v)
 var mount:=ART.seat(r.kind,seat)
 mount.y-=(.901-.334)*g.node.scale.y
 var yaw:=atan2(d.x,d.z)
 g.node.position=pos+mount.rotated(Vector3.UP,yaw)
 g.node.rotation.y=yaw+PI
 park.guests.pose(g,0.,false,Vector3.ZERO,1.7,0.)
 park.guests.service_pose(g,"bench",true)
func if_direction(node:Node3D,d:Vector3):
 if d.length()>.001:node.rotation.y=atan2(d.x,d.z)
func repair_jobs()->Array[Dictionary]:
 var out:Array[Dictionary]=[]
 for r in routes.values():
  if r.health<70 and not r.remove and park.cash>=REPAIR:
   var a:Vector2i=r.stations.values()[0]
   if park.guests.reachable.has(a):out.append({"kind":"transport_repair","target":a,"uid":r.id,"priority":94})
 return out
func repair_valid(id:int,c:Vector2i)->bool:return routes.has(id) and routes[id].stations.values().has(c) and routes[id].health<70 and not routes[id].remove and park.cash>=REPAIR
func repair(id:int,c:Vector2i)->bool:
 if not repair_valid(id,c):return false
 park.cash-=REPAIR;park.staff.repairs_spent+=REPAIR;routes[id].health=100.0;routes[id].repairs+=REPAIR;paid_repairs+=REPAIR
 return true
func upkeep_for(r:Dictionary)->int:return TYPES[r.kind].upkeep*r.count+ceili(r.nodes.size()/12.0)
func upkeep()->int:
 var sum:=0
 for r in routes.values():sum+=upkeep_for(r)
 return sum
func snapshot()->Dictionary:
 var rows:=routes.duplicate(true)
 for r in rows.values():r.erase("reason");r.erase("topology_ok")
 return {"routes":rows,"next":next_id,"rides":rides,"built":built,"viewed":viewed,"income":paid_income,"repairs":paid_repairs,"water":public_water.duplicate()}
func restore(data:Variant):
 if not data is Dictionary:return
 for c in data.get("water",{}):
  if c is Vector2i and m().within_cell(c) and park.habitats.region_at(c)<0 and park.wetland.basin(c) and public_water.size()<128:public_water[c]=true;m().wet_cells[c]=true
 reserve()
 var saved:Variant=data.get("routes",{})
 if saved is Dictionary:
  for id in saved:
   if not id is int or id<1 or routes.size()>=MAX_ROUTES:continue
   var r:Variant=saved[id]
   if not r is Dictionary or not r.get("nodes") is Array or not r.get("stations") is Dictionary or not r.get("kind") is String or not r.get("count") is int:continue
   var p:=plan(r.kind,r.nodes,r.stations.keys(),r.get("loop",false)==true,r.count)
   if not p.valid:continue
   if not r.stations.keys().all(func(i):return r.stations[i] is Vector2i and access_ok(r.nodes[i],r.stations[i],r.kind,id)):continue
   r=r.duplicate(true);r.id=id;r.health=clampf(float(r.get("health",100)),0,100);r.fare=clampi(int(r.get("fare",0)),0,12);r.speed=clampf(float(r.get("speed",1)),.6,1.25);r.interval=clampf(float(r.get("interval",3)),2,8)
   var saved_vehicles:Variant=r.get("vehicles",[])
   r.vehicles=[]
   for i in r.count:
    var v:=make_vehicle(r,i)
    if saved_vehicles is Array and i<saved_vehicles.size() and saved_vehicles[i] is Dictionary:
     var old:Dictionary=saved_vehicles[i]
     v.pos=clampf(float(old.get("pos",0)),0,r.nodes.size()-0.001 if r.loop else r.nodes.size()-1.0);v.dir=1 if old.get("dir",1)>0 or r.loop else -1;v.dwell=clampf(float(old.get("dwell",0)),0,12);v.halt=old.get("halt",false)==true
     if old.get("riders") is Dictionary:
      for uid in old.riders:
       var g:=guest(uid)
       if not g.is_empty() and g.get("transit",{}).get("route",0)==id and g.state=="transport_ride" and r.stations.has(old.riders[uid]) and v.riders.size()<TYPES[r.kind].cap:v.riders[uid]=old.riders[uid]
    r.vehicles.append(v)
   routes[id]=r;reserve();next_id=maxi(next_id,id+1)
 next_id=maxi(next_id,int(data.get("next",1)));rides=maxi(0,int(data.get("rides",0)));built=maxi(0,int(data.get("built",0)));viewed=maxi(0,int(data.get("viewed",0)));paid_income=maxi(0,int(data.get("income",0)));paid_repairs=maxi(0,int(data.get("repairs",0)))
 for g in park.visitors:
  if not g.has("transit"):continue
  var tr:Dictionary=g.transit
  if not routes.has(tr.route):release_guest(g);continue
  var r:Dictionary=routes[tr.route]
  if g.state=="transport_ride" and r.vehicles.any(func(v):return v.riders.has(g.id)):
   for v in r.vehicles:
    if v.riders.has(g.id):seat_guest(r,v,g,v.riders.keys().find(g.id));break
   continue
  if r.stations.has(tr.from) and r.stations.has(tr.to) and r.enabled and g.state in ["transport_queue","transport_walk"]:
   var anchor:Vector2i=r.stations[tr.from]
   if park.guests.goal(g,anchor,"transport_walk"):continue
  if r.stations.has(tr.from):g.node.position=m().walk_world(r.stations[tr.from])
  release_guest(g)
 park.wetland.rebuild();rebuild()
func dig(nodes:Array)->bool:
 if nodes.is_empty() or nodes.size()>MAX_NODES or public_water.size()+nodes.size()>128:return false
 var changes:Dictionary={};var new_cells:Array=[]
 for c in nodes:
  if public_water.has(c):continue
  if not c is Vector2i or not ground(c) or m().transport_cells.has(c):return false
  new_cells.append(c)
  for off in m().CORNERS:
   var v:Vector2i=c+off
   if m().level(v)<=-1:continue
   if park.terrain_editor.blocked(v):return false
   changes[v]=-1
 var cost:=new_cells.size()*12
 if cost<=0 or park.cash<cost or not park.economy.allows("build",cost) or (not changes.is_empty() and not m().apply_heights(changes)):return false
 for c in new_cells:public_water[c]=true;m().wet_cells[c]=true;park.wetland.quality[c]=100.0
 park.cash-=cost;park.ledger[2]+=cost;reserve();park.wetland.refresh_topology();park.persist();return true
func rebuild():
 for child in geometry.get_children():geometry.remove_child(child);child.queue_free()
 visual.clear()
 for r in routes.values():
  ART.route(geometry,self,r)
  for i in r.vehicles.size():
   var n:=Node3D.new();geometry.add_child(n);ART.vehicle(n,r.kind);n.position=world(r,r.vehicles[i].pos);if_direction(n,direction(r,r.vehicles[i]));visual[[r.id,i]]=n
func ui_button(parent:Control,label:String,action:Callable)->Button:
 var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(45,40);parent.add_child(b);b.pressed.connect(action);return b
func setup():
 park.ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);panel.offset_left=8;panel.offset_right=-8;panel.offset_top=8
 panel.add_child(controls)
 var primary:=HBoxContainer.new();controls.add_child(primary)
 ui_button(primary,"確認",confirm)
 ui_button(primary,"取消",clear_draft)
 ui_button(primary,"返回",close)
 var row:=HBoxContainer.new();park.ux.row_scroll(controls,row)
 for k in TYPES:type_menu.add_icon_item(ART.icon(k),TYPES[k].label)
 row.add_child(type_menu);type_menu.item_selected.connect(func(_i):clear_draft())
 ui_button(row,"新路線",func():clear_draft())
 ui_button(row,"節點",func():mode="node";refresh_ui())
 ui_button(row,"車站",func():mode="station";refresh_ui())
 ui_button(row,"移除末端",func():if not draft.is_empty():draft.pop_back();stops=stops.filter(func(i):return i<draft.size());refresh_ui())
 ui_button(row,"環線／往返",func():ring=not ring;refresh_ui())
 ui_button(row,"挖水域",func():clear_draft();mode="water";refresh_ui())
 var bar:=HBoxContainer.new();park.ux.row_scroll(controls,bar)
 bar.add_child(route_menu);route_menu.item_selected.connect(func(i):selected=route_menu.get_item_id(i);refresh_ui())
 ui_button(bar,"營運／停駛",func():if routes.has(selected):set_enabled(selected,not routes[selected].enabled);refresh_ui())
 ui_button(bar,"票價+",func():change_fare(selected,1);refresh_ui())
 ui_button(bar,"票價−",func():change_fare(selected,-1);refresh_ui())
 ui_button(bar,"車輛+",func():change_fleet(selected,1);refresh_ui())
 ui_button(bar,"車輛−",func():change_fleet(selected,-1);refresh_ui())
 ui_button(bar,"速度",func():if routes.has(selected):routes[selected].speed= .75 if routes[selected].speed>=1.25 else routes[selected].speed+.25;park.persist();refresh_ui())
 ui_button(bar,"班次",func():if routes.has(selected):routes[selected].interval=2.0 if routes[selected].interval>=8 else routes[selected].interval+2;park.persist();refresh_ui())
 ui_button(bar,"編輯",start_edit)
 ui_button(bar,"拆除",func():remove_route(selected);refresh_menu();refresh_ui())
 ui_button(bar,"定位",func():if routes.has(selected):park.camera_control.center=m().cell_world(routes[selected].nodes[0]);park.camera_control.apply_overview())
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;controls.add_child(status);panel.hide()
func refresh_menu():
 route_menu.clear()
 for id in routes:route_menu.add_item(TYPES[routes[id].kind].label+" "+str(id),id)
 if not routes.has(selected):selected=routes.keys()[0] if not routes.is_empty() else 0
 for i in route_menu.item_count:
  if route_menu.get_item_id(i)==selected:route_menu.select(i)
func clear_draft():
 draft.clear();stops.clear();editing=0;mode="node";ring=false;refresh_ui()
func start_edit():
 if not routes.has(selected):return
 var r:Dictionary=routes[selected]
 if r.enabled or not empty_fleet(r):status.text="先停駛並等待乘客下車";return
 editing=selected;type_menu.select(TYPES.keys().find(r.kind));draft=r.nodes.duplicate();stops=r.stations.keys();ring=r.loop;mode="node";refresh_ui()
func open():
 if active or not park.guide.modal.is_empty():return
 park.ux.open_category("build");park.exit_construction();previous_speed=park.clock.speed;park.set_speed(0);park.set_view(false);park.guide.modal="transport"
 hidden_controls.clear()
 for child in park.ui.get_children():
  if child is Control and child!=panel and child.visible:hidden_controls.append(child);child.hide()
 active=true;panel.show();park.construction_view.show_grid(true);refresh_menu();refresh_ui()
func close():
 active=false;panel.hide();clear_draft();park.construction_view.show_grid(false);park.guide.modal=""
 for child in hidden_controls:
  if is_instance_valid(child):child.show()
 hidden_controls.clear();park.set_speed(previous_speed);park.refresh()
func tap(p:Vector3):
 var c:Vector2i=m().cell(p)
 if mode=="station":
  var i:=draft.find(c)
  if i>=0:
   if stops.has(i):stops.erase(i)
   else:stops.append(i)
 elif draft.is_empty():draft.append(c)
 else:
  var line:Array=m().route(draft[-1],c)
  for n in line:
   if n!=draft[-1] and draft.size()<MAX_NODES:draft.append(n)
 refresh_ui()
func draft_stations()->Array:
 var out:=stops.duplicate()
 if not draft.is_empty() and not ring:
  if not out.has(0):out.append(0)
  if not out.has(draft.size()-1):out.append(draft.size()-1)
 return out
func refresh_ui():
 if not is_instance_valid(status):return
 for child in ghost.get_children():ghost.remove_child(child);child.queue_free()
 var kind:String=TYPES.keys()[maxi(0,type_menu.selected)]
 var p:=plan(kind,draft,draft_stations(),ring,routes[editing].count if routes.has(editing) else 1,editing)
 if active:
  for i in draft.size():
   var pos:Vector3=m().grounded(m().cell_world(draft[i]))+Vector3.UP*.13
   ART.box(ghost,pos,Vector3(1.6,.11,1.6),"74cf9a" if cell_ok(draft[i],kind,editing) or mode=="water" else "db665c")
   if draft_stations().has(i):ART.box(ghost,pos+Vector3.UP*.45,Vector3(.5,.8,.5),"f7d486")
 var t:Dictionary=TYPES[kind]
 status.text="%s｜%s｜%d 格／%d站｜容量%d 速度%.1f 維護%d/日｜%s"%[t.label,"挖水域" if mode=="water" else "車站" if mode=="station" else "環線" if ring else "往返",draft.size(),draft_stations().size(),t.cap,t.speed,t.upkeep,"預估 %d 元"%(draft.size()*12) if mode=="water" else ("選擇起點" if draft.is_empty() else "預估 %d 元"%p.price if p.valid else p.reason)]
 if routes.has(selected):
  var r:Dictionary=routes[selected];var why:=reason(r)
  status.text+="\n%s %d｜%s｜乘客%d 排隊%d｜使用率%d%% 等候%.1fs｜收入%d 成本%.1f 淨額%.1f｜健康%d%% 票%d 車%d"%[TYPES[r.kind].label,r.id,"營運" if why.is_empty() else why,r.delivered,queue_count(r.id),roundi(100*r.load_sum/maxf(1,r.load_time)),r.wait_sum/maxi(1,r.boarded),r.income,r.cost+r.repairs,r.income-r.cost-r.repairs,roundi(r.health),r.fare,r.count]
  if rides>0 and built>0 and r.delivered>0:park.guide.learning_event("transport","已實際施工、營運、接載乘客並查看帳目")
func confirm():
 if mode=="water":
  if dig(draft):clear_draft();status.text="真實可航行水域已付費建造"
  else:status.text="水域施工失敗，未扣款"
  return
 var kind:String=TYPES.keys()[maxi(0,type_menu.selected)]
 var ok:=modify(editing,draft,draft_stations(),ring) if editing>0 else construct(kind,draft,draft_stations(),ring)>0
 if ok:
  selected=editing if editing>0 else next_id-1;clear_draft();refresh_menu();refresh_ui()
 else:status.text="施工失敗：位置、車站、停駛或資金限制；未扣款"
