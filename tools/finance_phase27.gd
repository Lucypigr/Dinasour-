extends SceneTree
## Reproducible operating cases; all transactions and time use game APIs.
var p:Node
func _initialize():call_deferred("run")
func setup(tier:int)->bool:
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase27-finance-%d.cfg"%tier
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false);p.guide.dismiss();p.set_speed(0)
 # An explicit seeded expansion capital is a test input, not a reward or live-game balance change.
 p.cash=[160,1800,5000][tier]
 if tier>0:
  for t in range(1,tier+1):
   if not p.expand_park(t):return false
  p.capacity.set_experimental(true)
 p.choose(0);p.build();p.feed()
 if tier==0:
  for id in ["feeder","feed"]:p.progress.claim(id)
 else:
  var wanted:Array=["fox","deer"] if tier==1 else ["fox","deer","boar","goat"]
  for species in wanted:
   if not preload("res://ParkSpecies.gd").DATA.has(species):continue
   p.market.open();p.market.select_species(species)
   if p.market.quick_build() and p.market.buy():pass
   p.market.close()
  for kind in ["food","drink","toilet","bench","souvenir"]:
   var built:=false
   for c in p.guests.reachable:
    for offset in p.guests.DIRS:
     if p.guests.build(c+offset,kind):built=true;break
    if built:break
  p.staff.build("prep");p.staff.build("rest")
  for i in tier+1:p.staff.hire("keeper" if i==0 else "cleaner" if i==1 else "vet")
  p.crisis.build_clinic()
  p.economy.start_campaign(0)
 if tier==0:
  p.economy.borrow(0)
  p.staff.hire()
 return p.site>=0

func replenish():
 if p.stock<3 and p.cash>=12:p.feed()
 var regions:Dictionary={}
 for i in p.animals.size():
  if not p.relocated[i]:continue
  var c:Vector2i=p.construction.cell(p.animals[i].position)
  var id:int=p.habitats.region_at(c)
  if not p.habitats.usable(id):continue
  var kind:String=p.population.profile(p.population.records[i]).diet
  var key:=str(id)+":"+kind
  if regions.has(key):continue
  regions[key]=true
  var food:Dictionary=p.food_supply(kind)
  var total:=0
  for f in food:
   if p.habitats.region_at(f)==id:total+=int(food[f])
  if total<3 and p.cash>=p.feed_cost(kind):
   # Choose an unoccupied reachable enclosure tile and execute the original purchase action.
   for tile in p.habitats.regions[id].cells:
    if p.welfare.facilities.has(tile) or p.habitat_art.items.has(tile) or p.habitats.regions[id].entries.has(tile):continue
    p.habitat_mode=true;p.habitat_starter=false;p.habitat_target=tile;p.habitat_animal=i
    p.feed_habitat(kind)
    p.habitat_mode=false
    break

func run():
 var tier:=int(OS.get_cmdline_user_args()[0]) if not OS.get_cmdline_user_args().is_empty() else 0
 if not setup(tier):print("FIN_SETUP_FAIL");quit(1);return
 var before:int=p.cash
 var initial_animals:int=p.animals.size()
 var start_totals:Dictionary=p.economy.total()
 var samples:Array=[]
 for step in 8400:
  if step%100==0:replenish()
  var started:=Time.get_ticks_usec()
  p.simulate(.1)
  if step%10==0:samples.append((Time.get_ticks_usec()-started)/1000.0)
  if (step+1)%1200==0:
   print("DAY ",tier," ",(step+1)/1200," ",JSON.stringify({"cash":p.cash,"day":p.economy.day,"net":p.economy.history[0].net if not p.economy.history.is_empty() else 0,"animals":p.animals.size(),"welfare":p.welfare.overall(p.welfare_scores(0)) if p.animals.size()>0 else 0,"guests":p.guests.departed,"loan":p.economy.outstanding()}))
   await process_frame
 var rows:Array=p.economy.history
 var totals:Dictionary=p.economy.total()
 var last_cash:int=before
 for row in rows:last_cash+=int(row.net)
 # Accounting includes setup in first report, so reconcile total game cash delta using cumulative transaction counters.
 var income:=0;var expense:=0
 for k in ["tickets","donations","shops","animal_sales","grants","sponsor","borrowed","refunds"]:income+=int(totals.get(k,0))-int(start_totals.get(k,0))
 for k in ["construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","marketing","principal","interest"]:expense+=int(totals.get(k,0))-int(start_totals.get(k,0))
 var safe:=true
 for i in p.animals.size():
  if p.relocated[i] and not p.crisis.escaped(i):safe=safe and p.habitats.usable(p.habitats.region_at(p.construction.cell(p.animals[i].position)))
 samples.sort()
 var result:Dictionary={"tier":tier,"days":p.economy.day-1,"day_time":p.economy.day_time,"seconds":p.elapsed,"initial_cash":before,"cash":p.cash,"income":income,"expenses":expense,"cash_reconciled":p.cash==before+income-expense,"loan_remaining":p.economy.outstanding(),"days_positive":rows.filter(func(r):return r.operating_profit>0).size(),"animals_start":initial_animals,"animals_end":p.animals.size(),"staff":p.staff.workers.size(),"departed":p.guests.departed,"sightings":p.guests.sightings,"satisfied":p.guests.satisfied_departures,"safe":safe,"wages":p.staff.wage_spent,"debt":p.economy.upkeep_debt,"sim_p50_ms":samples[samples.size()/2],"sim_p95_ms":samples[ceili(samples.size()*.95)-1],"totals":totals,"history":rows}
 print("FINANCE ",JSON.stringify(result))
 p.persist();p.queue_free();await process_frame
 quit(0 if result.days>=7 and result.cash_reconciled and safe and result.departed>0 else 1)
