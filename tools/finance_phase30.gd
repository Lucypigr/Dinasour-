extends "res://tools/finance_phase273.gd"
## Reuse the Phase 27.3 paid large park fixture, then install paid climate equipment.
func run():
 var tier:=2
 managed=true;balanced=true;healthy=true;stations=true;staged=true
 if not setup(tier):print("SETUP FAIL");quit(1);return
 var climate_build_before:int=p.economy.extras.climate_build
 for j in 6:
  var c:=Vector2i(7+j%3*9,2 if j<3 else 13)
  for pair in [[Vector2i(2,2),"climate_heater"],[Vector2i(4,2),"climate_cooler"],[Vector2i(5,2),"climate_rest"]]:
   if not p.habitat_art.place(pair[1],c+pair[0]):print("GEAR FAIL ",j,pair);quit(1);return
 if not p.climate.set_enabled(true):quit(1);return
 var start:Dictionary=p.economy.total()
 var cash:int=p.cash
 var rows:Array=[]
 var timings:Array=[]
 var seasons:Dictionary={}
 var weather:Dictionary={}
 for step in 33600:
  var t:=Time.get_ticks_usec()
  p.simulate(.1)
  if step%10==0:timings.append((Time.get_ticks_usec()-t)/1000.0)
  seasons[p.climate.season()]=true;weather[p.climate.kind]=true
  if (step+1)%1200==0:
   var avg:=0.0;var low:=100.0
   for i in p.animals.size():
    var w:float=p.welfare.overall(p.welfare_scores(i));avg+=w;low=minf(low,w)
   var r:Dictionary={"day":p.economy.day-1,"season":p.climate.season(),"weather":p.climate.schedule[0].kind,"cash":p.cash,"profit":p.economy.history[0].operating_profit,"welfare_avg":avg/maxi(1,p.animals.size()),"welfare_min":low,"sick":p.crisis.sick.size(),"deaths":p.population.deaths,"rating":p.guests.rating,"animals":p.animals.size(),"debt":p.economy.upkeep_debt}
   rows.append(r);print("DAY30 ",JSON.stringify(r));await process_frame
 var totals:Dictionary={}
 for k in p.economy.total():totals[k]=int(p.economy.total()[k])-int(start.get(k,0))
 var income:=0;var cost:=0
 for k in ["tickets","donations","shops","animal_sales","grants","sponsor","borrowed","refunds"]:income+=totals[k]
 for k in ["construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","marketing","principal","interest"]:cost+=totals[k]
 timings.sort()
 var result:Dictionary={"days":p.economy.day-1,"seasons":seasons.keys(),"weather":weather.keys(),"cash_start":cash,"cash":p.cash,"net":income-cost,"reconciled":p.cash==cash+income-cost,"gear_build":p.economy.extras.climate_build-climate_build_before,"totals":totals,"deaths":p.population.deaths,"rescues":p.crisis.rescues,"sick":p.crisis.sick.size(),"closed":p.crisis.closed(),"departed":p.guests.departed,"satisfied":p.guests.satisfied_departures,"p50_ms":timings[timings.size()/2],"p95_ms":timings[ceili(timings.size()*.95)-1],"daily":rows}
 print("FIN30 ",JSON.stringify(result))
 var last:Dictionary=rows.back()
 # Long accelerated parks have natural lifespan deaths; they are not an
 # environmental failure. Require each recorded death to match its lifespan.
 var natural:=0
 for r:Dictionary in p.population.history.values():
  if r.get("status","")=="死亡" and r.age>=p.population.profile(r).lifespan*lerpf(.9,1.1,r.genes.vitality):natural+=1
 print("NATURAL30 count=",natural," total=",result.deaths)
 var minimum_day:float=rows.map(func(r):return float(r.welfare_avg)).min()
 var pass_ok:bool=result.days==28 and seasons.size()==4 and result.reconciled and result.net>0 and last.welfare_avg>=70 and minimum_day>=70 and last.debt==0 and result.deaths==natural and not result.closed
 p.persist()
 p.queue_free();await process_frame
 quit(0 if pass_ok else 1)
