extends SceneTree
## Paid, populated career parks; no free animals, free admissions, altered needs, or income injections.
var p:Node
var pens:Array=[]
var manual_feed:=0
var demand_samples:Array=[]
var stats:Array=[]
func _initialize():call_deferred("run")
func build(plan:Dictionary)->bool:
 if not plan.valid:return false
 var old:int=p.cash
 p.build_plan=plan;p.apply_construction()
 return old-p.cash==plan.price
func facility(c:Vector2i,kind:String)->bool:
 p.habitat_mode=true;p.facility_mode=true;p.habitat_starter=false;p.habitat_target=c
 var old:int=p.cash
 p.place_facility(kind)
 p.habitat_mode=false;p.facility_mode=false
 return old-p.cash==p.facility_cost(kind)
func restock(c:Vector2i,kind:String,limit:int):
 p.habitat_mode=true;p.habitat_starter=false;p.habitat_target=c
 var id:int=p.habitats.region_at(c)
 while p.staff.region_stock(id,kind)<limit and p.cash>=p.feed_cost(kind):
  var old:int=p.cash
  p.feed_habitat(kind)
  if p.cash==old:break
  manual_feed+=old-p.cash
 p.habitat_mode=false
func setup(tier:int)->bool:
 seed(271)
 p=load("res://Park.tscn").instantiate();p.save_path="user://rc2-care-%d.cfg"%tier
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 # Capital is explicitly a fixture input representing a developed career, not income.
 p.cash=[3000,12000,24000][tier]
 for t in range(1,tier+1):
  if not p.expand_park(t):return false
 if tier>0:p.capacity.set_experimental(true)
 p.choose(0);p.build();p.feed();p.feed()
 var d:RefCounted=p.construction
 var count:int=[1,3,6][tier]
 var cols:int=[1,3,3][tier]
 var rows:=ceili(float(count)/cols)
 for row in rows:
  var y:=1+row*10
  if row>0 and not build(d.path_preview(Vector2i(6,y-10),Vector2i(6,y))):return false
  if not build(d.path_preview(Vector2i(6,y),Vector2i(6+cols*8,y))):return false
  for col in cols:
   if pens.size()>=count:break
   var a:=Vector2i(7+col*8,y+1)
   var b:=a+Vector2i(6,6)
   var corners:=[a,Vector2i(b.x,a.y),b,Vector2i(a.x,b.y),a]
   for j in 4:
    if not build(d.fence_preview(corners[j],corners[j+1])):return false
   if not build(d.gate_preview(d.edge_center(Vector3i(a.x,a.y,0)))):return false
   var kind:String=["deer","zebra","capybara"][pens.size()%3]
   if not facility(a+Vector2i(1,0),"large_water") or not facility(a+Vector2i(2,0),"food") or not facility(a+Vector2i(3,0),"rest") or not facility(a+Vector2i(4,1),"water"):return false
   p.habitat_art.place("tree",a+Vector2i(2,2));p.habitat_art.place("shelter",a+Vector2i(4,4));p.habitat_art.place("ball",a+Vector2i(1,3))
   if kind=="capybara":p.habitat_art.place("pond",a+Vector2i(3,3))
   restock(a,"plant",12)
   for n in (2 if tier==0 else 3):
    p.market.species=kind;p.market.sex="M" if n%2==1 else "F";p.market.target=a
    if not p.market.buy():print("MARKET_FAIL ",kind," ",p.market.status);return false
   pens.append(a)
 # Put actual shops along accessible promenade (avoids adjacent enclosure tiles).
 for row in rows:
  for kind in ["restaurant","drink","toilet","pavilion","souvenir","bin","bin"]:
   var built:=false
   var options:Array=p.guests.reachable.keys()
   var hub:=Vector2i(6+cols*4,1+row*10)
   options.sort_custom(func(a,b):return (a-hub).length_squared()<(b-hub).length_squared())
   for c:Vector2i in options:
    if c.y!=1+row*10 or c.x<(-6 if row==0 else 6) or c.x>6+cols*8:continue
    for offset in [Vector2i.UP,Vector2i.DOWN]:
     if p.guests.build(c+offset,kind):built=true;break
    if built:break
   if not built:print("SERVICE_FAIL ",kind);return false
 p.staff.build("prep");p.staff.build("rest");p.staff.build("maintenance");p.staff.build("cleaning");p.crisis.build_clinic()
 var roles:Array=[["keeper","cleaner","vet","mechanic"],["keeper","keeper","keeper","cleaner","cleaner","vet","mechanic"],["keeper","keeper","keeper","keeper","keeper","cleaner","cleaner","cleaner","vet","vet","mechanic"]][tier]
 for role in roles:
  if not p.staff.hire(role):return false
 # Players choose sustainable ticket prices, subject to normal willingness to pay.
 for k in [0,1,2][tier]+2:p.economy.change("ticket",1)
 p.guests.reconcile();p.economy.start()
 p.set_speed(0)
 return true
func run():
 var tier:=int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
 if not setup(tier):print("SETUP_FAIL ",tier," ",p.info);quit(1);return
 var start_cash:int=p.cash
 var start_animals:int=p.animals.size()
 var start_totals:Dictionary=p.economy.total()
 manual_feed=0
 var welfare_min:=100.0;var welfare_sum:=0.0;var samples:=0
 var ill_peak:=0;var closed_ticks:=0;var guest_peak:=0
 var times:Array=[]
 # Same .1 second step as the RC1 seven-day finance run. No time compression of needs or care.
 for step in 8400:
  # Explicit affordable player intervention every 20 seconds if the board cannot keep up.
  if step%200==0:
   if p.stock<3 and p.cash>=12:
    var old:int=p.cash;p.feed();manual_feed+=old-p.cash
   for c in pens:restock(c,"plant",6)
  var t:=Time.get_ticks_usec()
  p.simulate(.1)
  if step%10==0:
   times.append((Time.get_ticks_usec()-t)/1000.)
   var mean:=0.0
   for i in p.animals.size():
    var score:float=p.welfare.overall(p.welfare_scores(i));mean+=score;welfare_min=minf(welfare_min,score)
   welfare_sum+=mean/maxi(1,p.animals.size());samples+=1
   ill_peak=maxi(ill_peak,p.crisis.sick.size());guest_peak=maxi(guest_peak,p.visitors.size())
   if p.crisis.closed():closed_ticks+=1
  if (step+1)%1200==0:
   var report:Dictionary=p.economy.history[0]
   var v:Dictionary={"day":p.economy.day-1,"cash":p.cash,"profit":report.operating_profit,"animals":p.animals.size(),"sick":p.crisis.sick.size(),"rating":p.guests.rating,"departed":p.guests.departed,"guest_count":p.visitors.size()}
   print("CARE_DAY ",tier," ",JSON.stringify(v));stats.append(v);await process_frame
 var totals:Dictionary=p.economy.total()
 var income:=0;var expense:=0
 for k in ["tickets","donations","shops","animal_sales","grants","sponsor","borrowed","refunds"]:income+=int(totals.get(k,0))-int(start_totals.get(k,0))
 for k in ["construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","marketing","principal","interest"]:expense+=int(totals.get(k,0))-int(start_totals.get(k,0))
 var safe:=true
 for i in p.animals.size():
  if p.relocated[i] and not p.crisis.escaped(i):safe=safe and p.habitats.usable(p.habitats.region_at(p.construction.cell(p.animals[i].position)))
 var changes:Dictionary={}
 for k in totals:changes[k]=totals[k]-start_totals.get(k,0)
 times.sort()
 var result:Dictionary={"tier":tier,"days":p.economy.day-1,"start_cash":start_cash,"cash":p.cash,"income":income,"expense":expense,"reconciled":p.cash==start_cash+income-expense,"animals_start":start_animals,"animals_end":p.animals.size(),"deaths":p.population.deaths,"births":p.population.births,"welfare_avg":welfare_sum/maxi(1,samples),"welfare_min":welfare_min,"ill_peak":ill_peak,"ill_end":p.crisis.sick.size(),"closed_sample_seconds":closed_ticks,"escaped_end":p.crisis.closed(),"treatments":p.crisis.treatments,"safe":safe,"staff":p.staff.workers.size(),"workload":p.staff.workload(),"manual_feed_cost":manual_feed,"guest_peak":guest_peak,"departed":p.guests.departed,"satisfied":p.guests.satisfied_departures,"rating":p.guests.rating,"sightings":p.guests.sightings,"totals":changes,"daily":stats,"p50_ms":times[times.size()/2],"p95_ms":times[ceili(times.size()*.95)-1]}
 print("OPERATIONS ",JSON.stringify(result))
 p.persist();p.queue_free();await process_frame
 quit(0 if result.days>=7 and result.reconciled and safe and result.departed>0 and not result.escaped_end else 1)
