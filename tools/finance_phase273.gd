extends SceneTree
## Fourteen complete financial days. Explicit test investment, paid construction,
## real acquisitions, actual attendance and autonomous paid staff operation.
var p:Node
var staged:=false
var healthy:=false
var stations:=false
var balanced:=false
var managed:=false
var managed_plus:=false
func _initialize():call_deferred("run")
func construct(plan:Dictionary,kind:String)->bool:
 if not plan.get("valid",false):return false
 var before:int=p.cash
 p.build_plan=plan;p.build_mode=kind
 p.apply_construction()
 return p.cash==before-int(plan.price)
func facility(cell:Vector2i,kind:String)->bool:
 var before:int=p.cash
 p.habitat_mode=true;p.habitat_starter=false;p.facility_mode=true;p.habitat_target=cell
 p.place_facility(kind)
 p.habitat_mode=false;p.facility_mode=false
 return p.cash==before-p.facility_cost(kind)
func supply(cell:Vector2i,kind:String)->bool:
 var before:int=p.cash
 p.habitat_mode=true;p.habitat_starter=false;p.habitat_target=cell
 p.feed_habitat(kind);p.habitat_mode=false
 return p.cash==before-p.feed_cost(kind)
func setup(tier:int)->bool:
 seed(2710+tier)
 p=load("res://Park.tscn").instantiate();p.save_path="user://phase273-normal-%d.cfg"%tier
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 p.cash=[4500,8500,16000][tier];p.economy.start()
 for t in range(1,tier+1):
  if not p.expand_park(t):return false
 if tier>0 and not p.capacity.set_experimental(true):return false
 p.choose(0);p.build()
 for i in 3:p.feed()
 var d:RefCounted=p.construction
 var plots:int=[2,4,6][tier]
 var cells:Array[Vector2i]=[]
 # Compact blocks on both sides of the first public road; avoid the protected
 # western buildings and leave service frontage unoccupied.
 var cols:int=[2,2,3][tier]
 var last_x:=7+(cols-1)*9+7
 if not construct(d.path_preview(Vector2i(6,1),Vector2i(last_x,1)),"path"):return false
 if plots>cols:
  if not construct(d.path_preview(Vector2i(6,1),Vector2i(6,12)),"path"):return false
  if not construct(d.path_preview(Vector2i(6,12),Vector2i(last_x,12)),"path"):return false
 for j in plots:
  var c:=Vector2i(7+j%cols*9,2 if j<cols else 13)
  var corners:=[c,c+Vector2i(7,0),c+Vector2i(7,7),c+Vector2i(0,7)]
  for k in 4:
   if not construct(d.fence_preview(corners[k],corners[(k+1)%4]),"fence"):return false
  if not construct(d.gate_preview(d.edge_center(Vector3i(c.x,c.y,0))),"gate"):return false
  cells.append(c)
  for pair in [[Vector2i(1,1),"large_water"],[Vector2i(2,1),"rest"],[Vector2i(3,1),"food"],[Vector2i(5,1),"rest"]]:
   if not facility(c+pair[0],pair[1]):return false
  for pair in [[Vector2i(2,3),"tree"],[Vector2i(4,3),"tree"],[Vector2i(5,4),"shelter"],[Vector2i(3,5),"ball"]]:
   if not p.habitat_art.place(pair[1],c+pair[0]):return false
  var species:String=["deer","zebra","deer","zebra","deer","zebra"][j]
  p.market.open();p.market.select_species(species)
  for n in (3 if tier<2 or staged else 4):
   p.market.target=c;p.market.sex="F" if n%2==0 else "M"
   if not p.market.buy():print("BUY FAIL ",p.market.status);return false
  p.market.close()
  for n in 3:
   if not supply(c,"plant"):return false
 # Install actual facilities on public road. Spread them from entrance to outer
 # viewing blocks; queue/consumption and all prices remain the regular rules.
 for kind in ["restaurant","drink","toilet","bench","bin","souvenir","pavilion"]+([] if tier==0 else ["restaurant","drink","toilet","bin","souvenir"])+([] if tier<2 else ["restaurant","drink","toilet","bin"]):
  var built:=false
  var candidates:Array=p.guests.reachable.keys()
  candidates=candidates.filter(func(road):return road.x>=-5 and not p.construction.entrance_cells.has(road))
  var count:int=p.guests.facilities.values().count(kind)
  var target:=Vector2i(-2 if count==0 else last_x/2 if count==1 else last_x-3,1)
  candidates.sort_custom(func(a,b):return Vector2(a-target).length_squared()<Vector2(b-target).length_squared())
  for road in candidates:
   for off in p.guests.DIRS:
    if p.guests.build(road+off,kind):built=true;break
   if built:break
  if not built:print("SERVICE FAIL ",kind);return false
 for kind in ["prep","rest","cleaning","maintenance"]:
  if not p.staff.build(kind):return false
 if not p.crisis.build_clinic():return false
 var roles:Array=[["keeper","keeper","cleaner","cleaner","vet","mechanic"],["keeper","keeper","keeper","keeper","cleaner","cleaner","cleaner","cleaner","vet","mechanic"],["keeper","keeper","keeper","keeper","keeper","keeper","cleaner","cleaner","cleaner","cleaner","cleaner","cleaner","vet","vet","mechanic","mechanic"]][tier]
 if staged:
  # Same land, six real enclosures, gradual occupancy with 20 animals and
  # lower fixed keeper payroll. Initial purchase and facilities still paid.
  roles=["keeper","keeper","keeper","keeper","cleaner","cleaner","cleaner","cleaner","cleaner","vet","vet","mechanic"]
  # Sanitation on the long access boulevard: actual paid bins, reachable
  # facilities only. Costs and bin-emptying labor stay in the simulation.
  for road in p.guests.reachable:
   if road.x>=-6 or posmod(road.x,5)!=0:continue
   for offset in [Vector2i.UP,Vector2i.DOWN]:
    if p.guests.build(road+offset,"bin"):break
 if stations or healthy:
  # Actual public frontage near two rows. Shared access permits nearest route.
  for idx in [1,4]:
   for kind in ["prep","rest","cleaning","clinic"]:
    var site:Variant=p.staff.logistics.find_site(cells[idx])
    if site==null or not p.staff.logistics.build(kind,site):print("STATION FAIL ",kind," ",idx);return false
 if healthy:
  # Add paid service capacity adjacent to the second row and real viewing
  # platforms at each habitat. No changes to initial seed, needs or prices.
  roles=["keeper","keeper","keeper","keeper","cleaner","cleaner","cleaner","cleaner","cleaner","cleaner","vet","vet","mechanic"]
  for j in plots:
   var point:Vector2i=cells[j]+Vector2i(3,-1)
   if not p.guests.build(point,"platform"):print("PLATFORM FAIL ",point);return false
  for pair in [["restaurant",Vector2i(10,12)],["drink",Vector2i(19,12)],["toilet",Vector2i(26,12)],["bench",Vector2i(13,12)],["pavilion",Vector2i(23,12)],["souvenir",Vector2i(31,12)],["bin",Vector2i(10,12)],["bin",Vector2i(18,12)],["bin",Vector2i(28,12)]]:
   var pool:Array=p.guests.reachable.keys()
   pool=pool.filter(func(c):return c.x>=6)
   pool.sort_custom(func(a,b):return Vector2(a-pair[1]).length_squared()<Vector2(b-pair[1]).length_squared())
   var built:=false
   for road in pool:
    for off in p.guests.DIRS:
     if p.guests.build(road+off,pair[0]):built=true;break
    if built:break
   if not built:print("EXTRA SERVICE FAIL ",pair[0]);return false
 if balanced:
  # Three additional paid cleaners: all six habitats have assigned coverage,
  # with one public specialist and two roaming workers (starter/peaks).
  roles.append_array(["cleaner","cleaner","cleaner"])
  if managed:
   roles.erase("vet")
   if not managed_plus:roles.erase("cleaner")
  for pair in [["drink",Vector2i(5,1)],["drink",Vector2i(7,12)],["bench",Vector2i(6,1)],["bin",Vector2i(6,8)]]:
   var pool:Array=p.guests.reachable.keys()
   pool=pool.filter(func(c):return c.x>=-5)
   pool.sort_custom(func(a,b):return Vector2(a-pair[1]).length_squared()<Vector2(b-pair[1]).length_squared())
   var built:=false
   for road in pool:
    for off in p.guests.DIRS:
     if p.guests.build(road+off,pair[0]):built=true;break
    if built:break
   if not built:print("BALANCED SERVICE FAIL ",pair[0]);return false
 for role in roles:
  if not p.staff.hire(role):return false
 # Assign one cleaner per developed habitat when staffing permits. Remaining
 # cleaners cover public roads; the starter and emergency specialists stay open.
 if tier>0:
  var cleaners:Array=p.staff.workers.filter(func(w):return w.role=="cleaner")
  for n in mini(cleaners.size()-1,cells.size()):
   cleaners[n].zone=cells[n]
   if healthy:cleaners[n].assist=true
  if balanced:cleaners[6].zone="public"
  # Keep at least one roaming cleaner for the starter and public space.

 if managed:
  # Use the existing breeding-management player action while developing the
  # park, rather than letting all six herds expand simultaneously. The starter
  # and first two plots retain breeding; no animals or pregnancy are removed.
  for i in p.animals.size():
   if p.relocated[i] and p.habitats.region_at(p.staff.animal_cell(i))>=2:
    p.management.toggle_breeding(p.population.records[i].id)
 # Player-set ticket price, paid directly by admitted visitors. No grants, loans,
 # emergency income, hand replenishment or forced spawns during operation.
 for i in tier+3-(1 if staged else 0):p.economy.change("ticket",1)
 p.economy.start()
 return p.animals.size()==2+plots*(3 if tier<2 or staged else 4)
func run():
 var tier:=int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
 managed_plus=OS.get_cmdline_user_args().has("managed_plus") and tier==2
 managed=(OS.get_cmdline_user_args().has("managed") or managed_plus) and tier==2
 balanced=(OS.get_cmdline_user_args().has("balanced") or managed) and tier==2
 healthy=(OS.get_cmdline_user_args().has("healthy") or balanced) and tier==2
 stations=OS.get_cmdline_user_args().has("stations") and tier==2
 staged=(OS.get_cmdline_user_args().has("staged") or healthy) and tier==2
 if not setup(tier):print("SETUP FAIL ",tier," ",p.info);quit(1);return
 var before:int=p.cash;var start:Dictionary=p.economy.total();var initial:int=p.animals.size()
 var samples:Array=[];var rows:Array=[];var max_guests:=0;var min_welfare:=100.0
 var workload_peak:=0
 var previous_cases:Dictionary={}
 var cases:=0
 var repeat_cases:=0
 var case_count:Dictionary={}
 var last_departed:=0
 var last_low:Dictionary={}
 var stuck_samples:=0
 var resource_samples:=0
 var low_food_samples:=0
 var low_food_with_supply:=0
 for step in 16800:
  var t:=Time.get_ticks_usec()
  p.simulate(.1)
  if step%10==0:samples.append((Time.get_ticks_usec()-t)/1000.0)
  max_guests=maxi(max_guests,p.visitors.size())
  if step%10==0:
   for uid in p.crisis.sick:
    if not previous_cases.has(uid):
     cases+=1
     if case_count.has(uid):repeat_cases+=1
     case_count[uid]=int(case_count.get(uid,0))+1
   previous_cases=p.crisis.sick.duplicate()
   for i in p.animals.size():
    if p.hunger[i]<25:
     low_food_samples+=1
     if p.food_source(i)!=null:low_food_with_supply+=1
    var b=p.brains[i]
    if b.intent in ["food","water","rest"] and not b.waypoints.is_empty():
     resource_samples+=1
     if p.animals[i].position.distance_to(b.waypoints[0])<1.0:stuck_samples+=1
  if (step+1)%1200==0:
   var welfare:=0.0;var low:=100.0
   var columns:Array=[0.0,0.0,0.0,0.0,0.0,0.0,0.0]
   var below:Array=[0,0,0,0,0,0,0]
   var worst:Array=[]
   var regions:Dictionary={}
   for i in p.animals.size():
    var values:Array=p.welfare_scores(i)
    var score:float=p.welfare.overall(values);welfare+=score;low=minf(low,score)
    for k in values.size():
     columns[k]+=values[k]
     if values[k]<40:below[k]+=1
    if score<60:
     worst.append({"id":p.population.records[i].id,"species":p.population.records[i].species,"score":score,"needs":values,"clean":p.staff.cleanliness(i),"intent":p.brains[i].intent,"supply":p.food_source(i)!=null,"position":str(p.staff.animal_cell(i))})
    var id:String=str(p.habitats.region_at(p.staff.animal_cell(i))) if p.relocated[i] else "starter"
    var r:Dictionary=regions.get(id,{"animals":0,"clean":p.staff.cleanliness(i),"sick":0})
    r.animals+=1;r.sick+=int(p.crisis.ill(i));regions[id]=r
   min_welfare=minf(min_welfare,low)
   var load:Dictionary=p.staff.workload()
   var pending:int=0
   for role in load.roles:pending+=int(load.roles[role].pending)
   workload_peak=maxi(workload_peak,pending)
   var row:Dictionary={"day":p.economy.day-1,"cash":p.cash,"profit":p.economy.history[0].operating_profit,"welfare_avg":welfare/maxi(1,p.animals.size()),"welfare_min":low,"sick":p.crisis.sick.size(),"closed":p.crisis.closed(),"deaths":p.population.deaths,"animals":p.animals.size(),"departed":p.guests.departed,"satisfied":p.guests.satisfied_departures,"rating":p.guests.rating,"pending":pending,"shortages":load.shortages}
   row["component_avg"]=columns.map(func(v):return v/maxi(1,p.animals.size()))
   row["below40"]=below
   row["worst"]=worst
   row["regions"]=regions
   row["waste_units"]=p.staff.waste.values().reduce(func(a,b):return a+int(b),0)
   row["litter_units"]=p.staff.litter.values().reduce(func(a,b):return a+int(b),0)
   row["clean_pending"]=load.roles.cleaner.pending
   row["clean_overdue"]=load.roles.cleaner.overdue
   row["disease_cases"]=cases
   row["repeat_cases"]=repeat_cases
   row["low_food_samples"]=low_food_samples
   row["low_food_with_supply"]=low_food_with_supply
   row["resource_travel_samples"]=resource_samples
   row["near_waypoint_samples"]=stuck_samples
   row["departures_day"]=p.guests.departed-last_departed
   row["low_needs_day"]={}
   for k in p.guests.NEEDS:row.low_needs_day[k]=int(p.guests.departure_low_needs.get(k,0))-int(last_low.get(k,0))
   last_departed=p.guests.departed
   last_low=p.guests.departure_low_needs.duplicate()
   rows.append(row);var compact:Dictionary=row.duplicate(true);compact.erase("worst");compact.erase("regions");print("DIAG273 ",JSON.stringify(compact));print("DAY273 ",tier," ",JSON.stringify(row));await process_frame
 var finish:Dictionary=p.economy.total()
 var totals:Dictionary={}
 for k in finish:totals[k]=int(finish[k])-int(start.get(k,0))
 var income:=0;var expense:=0
 for k in ["tickets","donations","shops","animal_sales","grants","sponsor","borrowed","refunds"]:income+=totals[k]
 for k in ["construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","marketing","principal","interest"]:expense+=totals[k]
 var safe:=true
 for i in p.animals.size():
  if p.relocated[i] and not p.crisis.escaped(i):safe=safe and p.habitats.usable(p.habitats.region_at(p.construction.cell(p.animals[i].position)))
 samples.sort()
 var result:Dictionary={"tier":tier,"staged":staged,"healthy":healthy,"balanced":balanced,"managed":managed,"managed_plus":managed_plus,"stations":stations or healthy,"days":p.economy.day-1,"cash_start":before,"cash":p.cash,"net":income-expense,"income":income,"expense":expense,"cash_reconciled":p.cash==before+income-expense,"animals_start":initial,"animals":p.animals.size(),"staff":p.staff.workers.size(),"max_guests":max_guests,"departed":p.guests.departed,"satisfied":p.guests.satisfied_departures,"deaths":p.population.deaths,"births":p.population.births,"sick":p.crisis.sick.size(),"rescues":p.crisis.rescues,"closed":p.crisis.closed(),"welfare_min_sampled":min_welfare,"safe":safe,"debt":p.economy.upkeep_debt,"wage_debt":p.staff.workers.reduce(func(a,w):return a+w.debt,0),"totals":totals,"workload":p.staff.workload(),"guest_detail":{"attempted_views":p.guests.view_attempts,"failed_views":p.guests.view_failures,"departed_with_view":p.guests.completed_departures_with_view,"departed_low_needs":p.guests.departure_low_needs,"queue_abandons":p.guests.departure_abandons,"service_visits":p.guests.service_visits},"station_detail":p.staff.logistics.snapshot().values(),"pending_day_peak":workload_peak,"p50_ms":samples[samples.size()/2],"p95_ms":samples[ceili(samples.size()*.95)-1],"daily":rows}
 print("FIN273 ",JSON.stringify(result))
 p.queue_free();await process_frame
 quit(0 if result.days==14 and result.cash_reconciled and result.safe and result.departed>0 else 1)
