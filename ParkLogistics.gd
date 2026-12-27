extends RefCounted
## Paid roadside support facilities. All stock is measured in existing three-serving packs.
const SPEC={"prep":{"label":"飼料倉庫","cost":65,"upkeep":2},"rest":{"label":"休息站","cost":45,"upkeep":2},"cleaning":{"label":"清潔站","cost":55,"upkeep":2},"clinic":{"label":"醫療站","cost":95,"upkeep":3}}
const DIRS=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
var staff:Node
var park:Node
var sites:Dictionary={}
var purchased:=0
var issued:=0
var visits:Dictionary={}
func _init(s:Node):
 staff=s;park=s.park
func access(c:Vector2i)->Array[Vector2i]:
 var out:Array[Vector2i]=[]
 for d in DIRS:
  var n:Vector2i=c+d
  if staff.road(n) and not park.construction.fences.has(park.habitats.edge(c,n)):out.append(n)
 return out
func valid_site(c:Vector2i)->bool:
 return park.construction.within_cell(c) and park.construction.flat_cell(c) and not park.construction.protected_path(c) and not staff.road(c) and not park.construction.reserved(c) and park.habitats.region_at(c)<0 and not park.construction.wet_cells.has(c) and not park.guests.facilities.has(c) and not park.guests.platforms.has(c) and not park.habitat_art.items.has(c) and not park.habitat_art.terrain.has(c) and not park.welfare.facilities.has(c) and not park.aquarium.occupied(c) and not park.wetland.props.has(c) and not park.aviary.props.has(c) and not access(c).is_empty()
func can_rebuild()->bool:
 for c in sites:
  if not valid_site(c):return false
  if staff.route(c,staff.SPAWN).is_empty():return false
 return true
func has_kind(kind:String)->bool:
 return sites.values().any(func(s):return s.kind==kind)
func ok_zone(zone:Variant)->bool:
 return zone==null or zone is Vector2i and park.habitats.usable(park.habitats.region_at(zone)) or zone is Vector3i and zone.z==1 and zone.x>=0 and zone.y>=0 and zone.x<4 and zone.y<4 or zone is String and zone in ["starter","public"]
func zone_center(zone:Variant)->Vector2i:
 if zone is Vector2i:
  var id:int=park.habitats.region_at(zone)
  if park.habitats.usable(id):return park.habitats.regions[id].entries[0]
 if zone is Vector3i:return Vector2i(park.construction.MIN+zone.x*26+13,park.construction.MIN+zone.y*26+13)
 return staff.SPAWN
func find_site(zone:Variant)->Variant:
 var center:=zone_center(zone)
 var best:Variant=null
 var distance:=INF
 for road in park.guests.reachable:
  for d in DIRS:
   var c:Vector2i=road+d
   if sites.has(c) or not valid_site(c):continue
   if zone is Vector3i and not staff.same_zone(c,zone):continue
   var score:=Vector2(c-center).length_squared()
   if score<distance:distance=score;best=c
 return best
func build(kind:String,c:Vector2i,zone:Variant=null)->bool:
 if not SPEC.has(kind) or not ok_zone(zone) or sites.has(c) or sites.size()>=park.capacity.scaled_limit(8) or not valid_site(c) or park.crisis.closed():return false
 var cost:int=SPEC[kind].cost
 if park.cash<cost or not park.economy.allows("build",cost):return false
 # Temporarily add the station to the worker graph and validate reachable service.
 sites[c]={"kind":kind,"zone":zone,"stock":{}}
 staff.route_cache.clear()
 if staff.route(staff.SPAWN,c).is_empty():
  sites.erase(c);staff.route_cache.clear();return false
 park.cash-=cost;park.ledger[2]+=cost
 staff.invalidate_board();staff.draw_buildings();park.persist()
 return true
func assign(c:Vector2i,zone:Variant)->bool:
 if not sites.has(c) or not ok_zone(zone):return false
 sites[c].zone=zone
 staff.invalidate_board()
 return true
func remove(c:Vector2i)->bool:
 if not sites.has(c) or not sites[c].stock.is_empty():return false
 if sites[c].kind=="prep" and sites.values().filter(func(s):return s.kind=="prep").size()==1 and staff.workers.any(func(w):return not w.get("cargo",{}).is_empty()):return false
 for w in staff.workers:
  if park.construction.walk_cell(w.node.position)==c or w.path.has(c) or w.get("service_site")==c:return false
 sites.erase(c)
 staff.route_cache.clear();staff.invalidate_board();staff.draw_buildings();park.persist()
 return true
func eligible(c:Vector2i,kind:String,target:Vector2i)->bool:
 return sites.has(c) and sites[c].kind==kind and staff.same_zone(target,sites[c].zone)
func best(kind:String,from:Vector2i,target:Vector2i,legacy:Variant=null,diet:String="")->Variant:
 var pick:Variant=null
 var score:=INF
 var options:Array=sites.keys()
 if legacy!=null:options.append(legacy)
 for c in options:
  if c!=legacy and not eligible(c,kind,target):continue
  var stocked:=false
  if kind=="prep" and not diet.is_empty():
   var stock:Dictionary={} if c==legacy else sites[c].stock
   stocked=int(stock.get(diet,0))>0
   if not stocked and (park.cash<park.feed_cost(diet) or stock.values().reduce(func(a,b):return a+int(b),0)>=12):continue
  var first:Array=staff.route(from,c)
  var last:Array=staff.route(c,target) if kind!="rest" else [c]
  if first.is_empty() or last.is_empty():continue
  var distance:float=first.size()+last.size()-(4 if stocked else 0)
  if distance<score:score=distance;pick=c
 return pick
func restock(c:Vector2i,diet:String,packs:int)->int:
 if not sites.has(c) or sites[c].kind!="prep" or not park.FOOD_LABELS.has(diet) or packs<=0:return 0
 var spec:Dictionary=sites[c]
 var existing:int=spec.stock.values().reduce(func(a,b):return a+int(b),0)
 var cost:int=park.feed_cost(diet)
 var count:=mini(mini(packs,12-existing),park.cash/cost)
 if count<=0:return 0
 park.cash-=count*cost;park.ledger[3]+=count*cost
 spec.stock[diet]=int(spec.stock.get(diet,0))+count
 purchased+=count
 return count
func collect(c:Vector2i,w:Dictionary,diet:String,wanted:=3)->int:
 if not sites.has(c) or sites[c].kind!="prep" or park.construction.walk_cell(w.node.position)!=c:return 0
 var stock:Dictionary=sites[c].stock
 var cargo:Dictionary=w.get("cargo",{})
 # Swap previously paid packs back into the warehouse (no refund or loss).
 var room:=12-int(stock.values().reduce(func(a,b):return a+int(b),0))
 for key in cargo.keys():
  if key==diet or room<=0:continue
  var back:=mini(room,int(cargo[key]))
  stock[key]=int(stock.get(key,0))+back;cargo[key]-=back;room-=back
  if cargo[key]<=0:cargo.erase(key)
 var slots:=maxi(0,3-int(cargo.values().reduce(func(a,b):return a+int(b),0)))
 # Transfer prior paid inventory first. Automatic purchasing is the same paid
 # feed expense as the player transaction; no grant or free stock.
 var want:=mini(wanted,slots)
 if int(stock.get(diet,0))<want:restock(c,diet,want-int(stock.get(diet,0)))
 var count:=mini(want,int(stock.get(diet,0)))
 if count<=0:return 0
 stock[diet]-=count
 if stock[diet]<=0:stock.erase(diet)
 cargo[diet]=int(cargo.get(diet,0))+count
 w.cargo=cargo;issued+=count
 visits["prep"]=int(visits.get("prep",0))+1
 park.persist()
 return count
func return_site(from:Vector2i)->Variant:
 var pick:Variant=null
 var best:=INF
 for c in sites:
  if sites[c].kind!="prep" or int(sites[c].stock.values().reduce(func(a,b):return a+int(b),0))>=12:continue
  var path:Array=staff.route(from,c)
  if not path.is_empty() and path.size()<best:pick=c;best=path.size()
 return pick
func unload(c:Vector2i,w:Dictionary)->int:
 if not sites.has(c) or sites[c].kind!="prep" or park.construction.walk_cell(w.node.position)!=c:return 0
 var stock:Dictionary=sites[c].stock
 var cargo:Dictionary=w.get("cargo",{})
 var room:=12-int(stock.values().reduce(func(a,b):return a+int(b),0))
 var amount:=0
 for diet in cargo.keys():
  var count:=mini(room,int(cargo[diet]))
  if count<=0:continue
  stock[diet]=int(stock.get(diet,0))+count
  cargo[diet]-=count;room-=count;amount+=count
  if cargo[diet]<=0:cargo.erase(diet)
 if amount>0:park.persist()
 return amount
func upkeep()->int:
 var amount:=0
 for s in sites.values():amount+=int(SPEC[s.kind].upkeep)
 return amount
func draw(root:Node3D):
 var font:Font=park.landscape.sign_font if is_instance_valid(park.landscape) else null
 for c in sites:
  var kind:String=sites[c].kind
  preload("res://ParkArchitecture.gd").draw(park,root,"vet" if kind=="clinic" else kind,staff.cell_world(c),Vector3(1.72,1,1.72),0.0,font)
func snapshot()->Dictionary:return sites.duplicate(true)
func restore(data:Variant):
 sites.clear()
 if not data is Dictionary:return
 for c in data:
  if not c is Vector2i or sites.size()>=park.capacity.scaled_limit(8) or not valid_site(c):continue
  var v:Variant=data[c]
  if not v is Dictionary or not SPEC.has(v.get("kind")):continue
  var zone:Variant=v.get("zone")
  var stock:Dictionary={}
  if v.kind=="prep" and v.get("stock") is Dictionary:
   var remaining:=12
   for diet in v.stock:
    if not park.FOOD_LABELS.has(diet) or not v.stock[diet] is int:continue
    var amount:=clampi(v.stock[diet],0,remaining)
    if amount>0:stock[diet]=amount;remaining-=amount
  sites[c]={"kind":v.kind,"zone":zone if ok_zone(zone) else null,"stock":stock}
 staff.route_cache.clear()
