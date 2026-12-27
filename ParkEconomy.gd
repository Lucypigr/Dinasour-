extends RefCounted
## Cash-basis daily accounting over existing cumulative counters.
const DAY_SECONDS := 120.0
const HISTORY_LIMIT := 7
const DEFAULTS := {"ticket":4,"food":6,"drink":4,"souvenir":8}
const MAX_PRICE := {"ticket":24,"food":18,"drink":14,"souvenir":20}
const LABEL := {"ticket":"門票","food":"餐飲","drink":"飲料","souvenir":"紀念品"}
const GOODS := {"food":2,"drink":1,"souvenir":3}
const UPKEEP := {"food":4,"drink":3,"toilet":2,"bench":1,"bin":1,"restaurant":8,"souvenir":4,"pavilion":2,"education":3}
const CATEGORIES := ["tickets","donations","shops","construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","animal_sales","grants","attempts","refused","food_sales","drink_sales","souvenir_sales","sponsor","marketing","borrowed","principal","interest","refunds","treatment","clinic_build","climate_build","climate_upkeep","climate_repairs","transport_sales"]
# All amounts are fictional game currency, not real lending terms.
const LOANS=[{"name":"小型營運貸款","amount":150,"fee":12,"days":3,"income":0},
	{"name":"中型擴建貸款","amount":350,"fee":35,"days":5,"income":60},
	{"name":"大型園區發展貸款","amount":700,"fee":91,"days":7,"income":120}]
const DEPARTMENTS={"care":"動物照護","staff":"員工","maintenance":"設施維護","research":"研究","marketing":"行銷","build":"園區建設"}
const CAMPAIGNS=[{"name":"地方宣傳","cost":24,"duration":120.0,"cooldown":120.0,"type":2},
	{"name":"家庭友善活動","cost":32,"duration":150.0,"cooldown":120.0,"type":3},
	{"name":"動物保育活動","cost":36,"duration":150.0,"cooldown":180.0,"type":1},
	{"name":"史前動物展覽宣傳","cost":42,"duration":180.0,"cooldown":180.0,"type":0}]
const CONTRACTS=[{"name":"高動物福利園區","reward":90,"days":3},
	{"name":"家庭友善園區","reward":75,"days":3},{"name":"瀕危動物保育","reward":120,"days":5},
	{"name":"多樣化物種園區","reward":110,"days":5},{"name":"史前動物教育","reward":100,"days":4},
	{"name":"優質遊客服務","reward":85,"days":4}]
var extras:Dictionary={"food_sales":0,"drink_sales":0,"souvenir_sales":0,"sponsor":0,"marketing":0,"borrowed":0,"principal":0,"interest":0,"refunds":0,"treatment":0,"clinic_build":0,"climate_build":0,"climate_upkeep":0,"climate_repairs":0,"transport_sales":0}
var facility_stats:Dictionary={}
var budgets:Dictionary={}
var limits:Dictionary={}
var loan:Dictionary={}
var next_loan_day:=1
var campaign:Dictionary={}
var cooldowns:Dictionary={}
var contracts:Dictionary={}
var education_visits:=0
var park: Node
var prices := DEFAULTS.duplicate()
var goods_cost := 0
var acquisitions := 0
var research_spent := 0
var crisis_spent := 0
var animal_sales := 0
var grants := 0
var upkeep_paid := 0
var upkeep_debt := 0
var accrued := 0.0
var climate_accrued:=0.0
var climate_debt:=0
var attempts := 0
var refused := 0
var day := 1
var day_time := 0.0
var baseline := {}
var history: Array = []

func _init(p: Node):
	park=p

func total() -> Dictionary:
	var values:Dictionary={"tickets":park.ledger[0],"donations":park.ledger[1],"shops":park.guests.shop_income,
		"construction":park.ledger[2],"feed":park.ledger[3],"wages":park.staff.wage_spent,"repairs":park.staff.repairs_spent,
		"goods":goods_cost,"upkeep":upkeep_paid,"acquisitions":acquisitions,"research":research_spent,"crisis":crisis_spent,"animal_sales":animal_sales,"grants":grants,"attempts":attempts,"refused":refused}
	values.merge(extras,true)
	# Legacy construction counter is net of refunds. Gross outlay is reconstructed only from new recorded refunds.
	values.construction+=extras.refunds
	return values

func start():
	baseline=total()

func price(kind: String) -> int:
	return prices.get(kind,8 if kind=="souvenir" else 0)

func change(kind: String,delta: int) -> bool:
	if not prices.has(kind):
		return false
	var previous: int=prices[kind]
	prices[kind]=clampi(previous+delta,0,MAX_PRICE[kind])
	return prices[kind]!=previous

func ticket_limit(sequence: int, attraction: float) -> int:
	# Different visitor willingness to pay; high appeal supports a higher price.
	return mini(23,4+int(clampf(attraction,0,100)/10.0)+posmod(sequence*7,9)+int(park.guests.stars()>=4.0))

func admit(visitor_type:int=-1) -> bool:
	attempts+=1
	var limit:=ticket_limit(attempts,park.guests.attraction)
	if visitor_type>=0:
		limit+=int(park.guests.EXP.PROFILES[visitor_type].budget/7.0)
		if not campaign.is_empty() and visitor_type==CAMPAIGNS[campaign.id].type:limit+=int(round(campaign_strength()*2))
	if price("ticket")>mini(23,limit):
		refused+=1
		return false
	return true

func shop_limit(kind: String,id: int,need: float) -> int:
	return DEFAULTS.get(kind,8 if kind=="souvenir" else 0)+posmod(id*3,5)+int(maxf(0.0,60.0-need)/12.0)

func affordable(kind:String,g:Dictionary,need:float)->bool:
	if not GOODS.has(kind):return true
	var quality_bonus:=int(park.guests.scores[3]>=85 and park.guests.scores[4]>=75)
	return g.budget>=price(kind) and price(kind)<=shop_limit(kind,g.id,need)+int(park.guests.stars()>=4.0)+quality_bonus+int(park.guests.EXP.profile(g).souvenir>=1.5 if kind=="souvenir" else park.guests.EXP.profile(g).service>=1.4)-int(float(g.get("queue_wait",0))/7.0)

func can_buy(kind: String,g: Dictionary,need: float) -> bool:
	return not GOODS.has(kind) or (affordable(kind,g,need) and park.cash+price(kind)>=GOODS[kind])

func sale(kind: String,g: Dictionary,need: float) -> bool:
	if not can_buy(kind,g,need):
		return false
	# A sale is atomic: visitor pays retail, park pays the stock cost.
	var amount:=price(kind)
	var cost: int=GOODS.get(kind,0)
	g.budget-=amount
	park.cash+=amount-cost
	park.guests.shop_income+=amount
	goods_cost+=cost
	g["last_purchase"]=amount
	if extras.has(kind+"_sales"):extras[kind+"_sales"]+=amount
	if GOODS.has(kind) and park.guests.facilities.has(g.get("target")):
		var row:=facility_row(g.target)
		row.revenue+=amount
		row.goods+=cost
	return true

func daily() -> Dictionary:
	var now:=total()
	var result: Dictionary={}
	for k in CATEGORIES:
		result[k]=maxi(0,now[k]-baseline.get(k,now[k]))
	result["income"]=result.tickets+result.donations+result.shops+result.animal_sales+result.grants+result.sponsor+result.refunds+result.borrowed
	result["expense"]=result.construction+result.feed+result.wages+result.repairs+result.goods+result.upkeep+result.acquisitions+result.research+result.crisis+result.marketing+result.principal+result.interest
	result["net"]=result.income-result.expense
	result["day"]=day
	classify(result)
	return result

func upkeep_rate() -> int:
	var amount:=0
	for kind in park.guests.facilities.values():
		amount+=UPKEEP.get(kind,0)
	amount+=park.guests.platforms.size()
	# Staff facilities and animal welfare amenities also incur operating costs.
	amount+=2*int(park.staff.prep_built)+2*int(park.staff.rest_built)+park.staff.logistics.upkeep()
	amount+=park.welfare.facilities.size()
	amount+=2*int(park.staff.maintenance_built)+2*int(park.staff.cleaning_built)
	var units:=0
	for e in park.construction.fences:
		units+=int(park.BUILD_CATALOG.FENCES[park.construction.fence_styles.get(e,"legacy")][5])
	for c in park.construction.paths:
		units+=int(park.BUILD_CATALOG.ROADS[park.construction.path_styles.get(c,"legacy")][3])
	amount+=ceili(units/10.0)
	for prop in park.habitat_art.items.values():
		if prop in ["cool_zone","warm_zone"]:amount+=2
	if park.wetland!=null:
		for kind in park.wetland.props.values():
			if kind in ["filter","glass_view"]:amount+=2
	if park.aviary!=null:
		amount+=ceili(park.aviary.walls.size()/16.0)+ceili(park.aviary.roofs.size()/24.0)+ceili(park.aviary.props.size()/4.0)
	if park.aquarium!=null:amount+=ceili(park.aquarium.tanks.size()/16.0)+ceili(park.aquarium.props.size()/2.0)+ceili(park.aquarium.tunnels.size()/6.0)
	if park.rainforest!=null:amount+=park.rainforest.upkeep()
	if park.climate!=null:amount+=park.climate.cost_rate()
	if is_instance_valid(park.transport):amount+=park.transport.upkeep()
	for r in park.population.records: amount+=int(park.population.profile(r).get("upkeep",0))
	return amount

func settle_debt():
	var payment:=mini(maxi(0,park.cash),upkeep_debt)
	upkeep_debt-=payment
	park.cash-=payment
	upkeep_paid+=payment
	var share:=mini(climate_debt,payment)
	climate_debt-=share
	extras.climate_upkeep+=share

func step(dt: float):
	# No charges accrue while paused or outside simulation.
	var remaining:=maxf(0.0,dt)
	while remaining>0.000001:
		var chunk:=minf(remaining,DAY_SECONDS-day_time)
		day_time+=chunk
		accrued+=upkeep_rate()*chunk/DAY_SECONDS
		if park.climate!=null:climate_accrued+=park.climate.cost_rate()*chunk/DAY_SECONDS
		advance_finance(chunk)
		remaining-=chunk
		settle_debt()
		if day_time>=DAY_SECONDS-0.000001:
			var bill:=floori(accrued+0.000001)
			accrued=maxf(0.0,accrued-bill)
			upkeep_debt+=bill
			var climate_bill:=mini(bill,floori(climate_accrued+.000001))
			climate_accrued=maxf(0,climate_accrued-climate_bill)
			climate_debt+=climate_bill
			settle_debt()
			settle_loan_day()
			settle_contracts()
			var report:=daily()
			report["debt"]=upkeep_debt
			history.push_front(report)
			if history.size()>HISTORY_LIMIT:
				history.pop_back()
			day+=1
			day_time=0.0
			baseline=total()

func snapshot() -> Dictionary:
	return {"finance":{"extras":extras.duplicate(),"facility":facility_stats.duplicate(true),"budgets":budgets.duplicate(),"limits":limits.duplicate(),"loan":loan.duplicate(),"next_loan_day":next_loan_day,"campaign":campaign.duplicate(),"cooldowns":cooldowns.duplicate(),"contracts":contracts.duplicate(true),"education":education_visits},"prices":prices.duplicate(),"goods":goods_cost,"upkeep":upkeep_paid,"debt":upkeep_debt,
		"accrued":accrued,"climate_accrued":climate_accrued,"climate_debt":climate_debt,"acquisitions":acquisitions,"research":research_spent,"crisis":crisis_spent,"animal_sales":animal_sales,"grants":grants,"attempts":attempts,"refused":refused,"day":day,"time":day_time,
		"baseline":baseline.duplicate(),"history":history.duplicate(true)}

func integer(data: Dictionary,key: String,fallback: int=0) -> int:
	var v: Variant=data.get(key,fallback)
	return maxi(0,int(v)) if v is int or v is float else fallback

func restore(data: Variant):
	history.clear()
	# Old saves retain real historical totals; the first reporting day begins at migration.
	start()
	if not data is Dictionary or data.is_empty():
		return
	var saved_prices: Variant=data.get("prices",{})
	if saved_prices is Dictionary:
		for k in prices:
			prices[k]=clampi(integer(saved_prices,k,DEFAULTS[k]),0,MAX_PRICE[k])
	goods_cost=integer(data,"goods")
	acquisitions=integer(data,"acquisitions")
	research_spent=integer(data,"research")
	crisis_spent=integer(data,"crisis")
	animal_sales=integer(data,"animal_sales")
	grants=integer(data,"grants")
	upkeep_paid=integer(data,"upkeep")
	upkeep_debt=integer(data,"debt")
	climate_debt=mini(upkeep_debt,integer(data,"climate_debt"))
	climate_accrued=clampf(float(data.get("climate_accrued",0.0)),0.0,10000.0)
	attempts=integer(data,"attempts")
	refused=mini(attempts,integer(data,"refused"))
	day=maxi(1,integer(data,"day",1))
	var t: Variant=data.get("time",0.0)
	day_time=clampf(float(t),0,DAY_SECONDS-0.00001) if t is int or t is float else 0.0
	var a: Variant=data.get("accrued",0.0)
	accrued=maxf(0.0,float(a)) if a is int or a is float else 0.0
	restore_finance(data.get("finance",{}))
	start()
	var saved: Variant=data.get("baseline",{})
	if saved is Dictionary:
		for k in CATEGORIES:
			baseline[k]=mini(baseline[k],integer(saved,k,baseline[k]))
	var rows: Variant=data.get("history",[])
	if rows is Array:
		for row in rows:
			if history.size()>=HISTORY_LIMIT:
				break
			if row is Dictionary and ["day","income","expense","net"].all(func(k): return row.has(k) and row[k] is int):
				var report:Dictionary=row.duplicate()
				classify(report)
				history.append(report)

func leading_cost(report:Dictionary)->String:
	var label:="暫無營業支出"
	var peak:=0
	var names:={"wages":"人事","feed":"飼料","repairs":"維修","goods":"進貨","upkeep":"維護","crisis":"危機","marketing":"行銷"}
	for key in names:
		var amount:=int(report.get(key,0))-(int(report.get("clinic_build",0)) if key=="crisis" else 0)
		if amount>peak:
			peak=amount
			label="%s %d"%[names[key],peak]
	return label

func classify(r:Dictionary):
	r["operating_income"]=int(r.get("tickets",0))+int(r.get("donations",0))+int(r.get("shops",0))
	r["operating_expense"]=int(r.get("feed",0))+int(r.get("wages",0))+int(r.get("repairs",0))+int(r.get("goods",0))+int(r.get("upkeep",0))+int(r.get("crisis",0))-int(r.get("clinic_build",0))+int(r.get("marketing",0))
	r["operating_profit"]=r.operating_income-r.operating_expense
	r["one_time"]=int(r.get("grants",0))+int(r.get("animal_sales",0))+int(r.get("sponsor",0))+int(r.get("refunds",0))
	r["financing"]=int(r.get("borrowed",0))-int(r.get("principal",0))-int(r.get("interest",0))
	r["investment"]=int(r.get("construction",0))+int(r.get("acquisitions",0))+int(r.get("research",0))+int(r.get("clinic_build",0))
	r["crisis_other"]=maxi(0,int(r.get("crisis",0))-int(r.get("treatment",0))-int(r.get("clinic_build",0)))
	r["shop_unclassified"]=maxi(0,int(r.get("shops",0))-int(r.get("food_sales",0))-int(r.get("drink_sales",0))-int(r.get("souvenir_sales",0))-int(r.get("transport_sales",0)))

func facility_row(c:Vector2i)->Dictionary:
	if not facility_stats.has(c):facility_stats[c]={"revenue":0,"goods":0,"upkeep":0.0,"satisfaction":0.0,"served":0,"occupied":0.0,"capacity":0.0}
	return facility_stats[c]

func service_completed(c:Vector2i,satisfaction:float,kind:String):
	if not park.guests.facilities.has(c):return
	var row:=facility_row(c)
	row.served+=1
	row.satisfaction+=clampf(satisfaction,0,100)
	if kind=="education":education_visits+=1

func facility_report(c:Vector2i)->Dictionary:
	var r:Dictionary=facility_stats.get(c,{"revenue":0,"goods":0,"upkeep":0.0,"satisfaction":0.0,"served":0,"occupied":0.0,"capacity":0.0}).duplicate()
	var service:Dictionary=park.guests.service_stats.get(c,{})
	r["net"]=r.revenue-r.goods-r.upkeep
	r["utilization"]=minf(100.0,r.occupied/maxf(0.001,r.capacity)*100)
	r["average_wait"]=float(service.get("wait",0))/maxi(1,service.get("attempts",0))
	r["average_satisfaction"]=r.satisfaction/maxi(1,r.served)
	return r

func budget_used(key:String)->int:
	var d:=daily()
	match key:
		"care":return d.feed+d.crisis-d.clinic_build
		"staff":return d.wages
		"maintenance":return d.upkeep+d.repairs
		"research":return d.research
		"marketing":return d.marketing
		"build":return d.construction+d.clinic_build
	return 0

func budget_forecast(key:String)->int:
	var field:Dictionary={"care":["feed","crisis"],"staff":["wages"],"maintenance":["upkeep","repairs"],"research":["research"],"marketing":["marketing"],"build":["construction"]}
	var sum:=0
	for row in history.slice(0,3):
		for k in field.get(key,[]):sum+=int(row.get(k,0))
		if key=="care":sum-=int(row.get("clinic_build",0))
		if key=="build":sum+=int(row.get("clinic_build",0))
	var estimate:=roundi(float(sum)/maxi(1,mini(3,history.size())))
	if key=="maintenance":estimate=maxi(estimate,upkeep_rate()+upkeep_debt)
	if key=="staff":
		var wages:=0
		for w in park.staff.workers:wages+=int(park.staff.ROLES[w.role].wage)*2+int(w.debt)
		estimate=maxi(estimate,wages)
	return maxi(budget_used(key),estimate)

func configure_budget(key:String,amount:int,limited:bool)->bool:
	if not DEPARTMENTS.has(key):return false
	budgets[key]=clampi(amount,0,100000)
	limits[key]=limited and key in ["research","marketing","build"]
	return true

func allows(key:String,amount:int)->bool:
	return park.sandbox or not limits.get(key,false) or not budgets.has(key) or budget_used(key)+maxi(0,amount)<=budgets[key]

func outstanding()->int:
	return int(loan.get("principal",0))+int(loan.get("interest",0))

func arrears()->int:
	return int(loan.get("due_p",0))+int(loan.get("due_i",0))

func recent_income()->int:
	var best:=int(daily().operating_income)
	for r in history.slice(0,3):best=maxi(best,int(r.get("operating_income",0)))
	return best

func eligible(id:int)->bool:
	return id>=0 and id<LOANS.size() and not park.sandbox and loan.is_empty() and day>=next_loan_day and upkeep_debt==0 and wage_debt()==0 and recent_income()>=LOANS[id].income

func borrow(id:int)->bool:
	if not eligible(id):return false
	var plan:Dictionary=LOANS[id]
	loan={"id":id,"principal":plan.amount,"interest":plan.fee,"due_p":0,"due_i":0,"issued":day,"elapsed":0}
	park.cash+=plan.amount
	extras.borrowed+=plan.amount
	return true

func settle_loan_day():
	if loan.is_empty():return
	var plan:Dictionary=LOANS[loan.id]
	loan.elapsed+=1
	var due_days:=mini(int(loan.elapsed),int(plan.days))
	# Cumulative scheduled principal and interest minus already paid, so defaults never duplicate a bill.
	loan.due_p=clampi(ceili(float(plan.amount)*due_days/plan.days)-(plan.amount-loan.principal),0,loan.principal)
	loan.due_i=clampi(ceili(float(plan.fee)*due_days/plan.days)-(plan.fee-loan.interest),0,loan.interest)
	var pay:=mini(maxi(0,park.cash),arrears())
	apply_payment(pay,false)

func apply_payment(amount:int,early:bool):
	if loan.is_empty():return
	var interest:=mini(amount,int(loan.interest if early else loan.due_i))
	var principal:=mini(amount-interest,int(loan.principal if early else loan.due_p))
	park.cash-=interest+principal
	loan.interest-=interest
	loan.principal-=principal
	loan.due_i=maxi(0,loan.due_i-interest)
	loan.due_p=maxi(0,loan.due_p-principal)
	extras.interest+=interest
	extras.principal+=principal
	if outstanding()==0:
		loan.clear()
		next_loan_day=day+2

func repay_early()->bool:
	if loan.is_empty() or park.cash<outstanding():return false
	apply_payment(outstanding(),true)
	return true

func wage_debt()->int:
	var sum:=0
	for w in park.staff.workers:sum+=int(w.get("debt",0))
	return sum

func next_expense()->int:
	var loan_due:=0
	if not loan.is_empty():
		var p:Dictionary=LOANS[loan.id]
		loan_due=mini(outstanding(),arrears()+ceili(float(p.amount+p.fee)/p.days))
	return budget_forecast("maintenance")+budget_forecast("staff")+budget_forecast("care")+loan_due

func health()->int:
	if park.sandbox:return 0
	var cash:int=park.cash
	var prediction:=next_expense()
	if cash<=0:return 3
	if arrears()+wage_debt()+upkeep_debt>0 or cash<prediction/2.0:return 2
	var profit:=int(daily().operating_profit)
	for r in history.slice(0,2):profit+=int(r.get("operating_profit",0))
	if cash<prediction or (history.size()>0 and profit<0):return 1
	return 0

func campaign_strength()->float:
	if campaign.is_empty():return 0.0
	var i:int=campaign.id
	var factor:=0.0
	match i:
		0:factor=park.guests.attraction/100.0
		1:factor=park.guests.scores[3]/100.0
		2:factor=park.guests.scores[1]/100.0
		3:factor=1.0 if park.population.records.any(func(r):return r.species in park.research.DINOS) else 0.0
	return clampf(factor*(.75+park.guests.stars()/5.0*.25),0.0,1.0)

func start_campaign(id:int)->bool:
	if id<0 or id>=CAMPAIGNS.size() or park.sandbox or not campaign.is_empty() or cooldowns.get(id,0.0)>0:return false
	var p:Dictionary=CAMPAIGNS[id]
	if park.cash<p.cost or not allows("marketing",p.cost):return false
	park.cash-=p.cost
	extras.marketing+=p.cost
	campaign={"id":id,"left":p.duration}
	return true

func arrival_factor()->float:
	return 1.0-.25*campaign_strength()

func visitor_type(id:int)->int:
	if not campaign.is_empty() and posmod(attempts,4)==0 and campaign_strength()>=.25:return CAMPAIGNS[campaign.id].type
	return posmod(id,6)

func contract_condition(id:int)->bool:
	var scores:Array=park.guests.scores
	var kinds:Array=park.population.records.map(func(r):return r.species)
	var distinct:Dictionary={}
	for k in kinds:distinct[k]=true
	match id:
		0:return park.animals.size()>=2 and scores[1]>=75 and range(park.animals.size()).all(func(i):return park.welfare.overall(park.welfare_scores(i))>=75 and not park.crisis.ill(i))
		1:return scores[3]>=65 and park.guests.facilities.values().has("toilet") and park.guests.facilities.values().any(func(k):return k in ["bench","pavilion"])
		2:return park.research.conservation>=6 and park.population.claimed.keys().any(func(k):return str(k).get_slice(":",0) in ["tiger","elephant","giraffe","lion"])
		3:return distinct.size()>=4 and scores[1]>=65
		4:return kinds.any(func(k):return k in park.research.DINOS) and education_visits>=3 and park.guests.facilities.values().has("education")
		5:return scores[3]>=75 and scores[4]>=70 and park.guests.departed>=5
	return false

func accept_contract(id:int)->bool:
	if id<0 or id>=CONTRACTS.size() or contracts.has(id) or park.sandbox:return false
	if contracts.values().filter(func(c):return c.state=="active").size()>=2:return false
	contracts[id]={"state":"active","deadline":day+CONTRACTS[id].days-1}
	return true

func settle_contracts():
	for id in contracts:
		var c:Dictionary=contracts[id]
		if c.state!="active":continue
		if day>c.deadline:c.state="expired"
		elif contract_condition(id):
			c.state="paid"
			park.cash+=CONTRACTS[id].reward
			extras.sponsor+=CONTRACTS[id].reward
		elif day>=c.deadline:c.state="expired"

func advance_finance(dt:float):
	# Allocate the SAME upkeep tariff to each building as an incurred cost, never debit twice.
	for c in park.guests.facilities:
		var kind:String=park.guests.facilities[c]
		var row:=facility_row(c)
		row.upkeep+=UPKEEP.get(kind,0)*dt/DAY_SECONDS
		var cap:int=park.guests.SERVICE_CAPACITY.get(kind,0)
		row.capacity+=cap*dt
		row.occupied+=mini(cap,park.guests.service_queues.get(c,[]).size())*dt
	for id in cooldowns.keys():
		cooldowns[id]=maxf(0.0,cooldowns[id]-dt)
	if not campaign.is_empty():
		campaign.left-=dt
		if campaign.left<=0:
			cooldowns[campaign.id]=CAMPAIGNS[campaign.id].cooldown
			campaign.clear()

func restore_finance(data:Variant):
	facility_stats.clear();budgets.clear();limits.clear();loan.clear();campaign.clear();cooldowns.clear();contracts.clear()
	next_loan_day=1;education_visits=0
	for k in extras:extras[k]=0
	if not data is Dictionary:return
	var e:Variant=data.get("extras",{})
	if e is Dictionary:
		for k in extras:extras[k]=integer(e,k)
	var f:Variant=data.get("facility",{})
	if f is Dictionary:
		for c in f:
			if not c is Vector2i or not park.guests.facilities.has(c) or not f[c] is Dictionary:continue
			var row:=facility_row(c)
			for k in row:
				var v:Variant=f[c].get(k,0)
				if v is int or v is float:
					if is_finite(float(v)):row[k]=maxf(0,float(v)) if row[k] is float else maxi(0,int(v))
	var b:Variant=data.get("budgets",{})
	var l:Variant=data.get("limits",{})
	if b is Dictionary:
		for k in b:
			if DEPARTMENTS.has(k):configure_budget(k,integer(b,k),l is Dictionary and l.get(k,false)==true)
	var debt:Variant=data.get("loan",{})
	if debt is Dictionary and not debt.is_empty():
		var id:=integer(debt,"id",99)
		if id<LOANS.size():
			var p:Dictionary=LOANS[id]
			loan={"id":id,"principal":mini(p.amount,integer(debt,"principal")),"interest":mini(p.fee,integer(debt,"interest")),"issued":integer(debt,"issued",day),"elapsed":mini(1000000,integer(debt,"elapsed"))}
			loan.due_p=mini(loan.principal,integer(debt,"due_p"))
			loan.due_i=mini(loan.interest,integer(debt,"due_i"))
			if outstanding()==0:loan.clear()
	next_loan_day=integer(data,"next_loan_day",1)
	var camp:Variant=data.get("campaign",{})
	if camp is Dictionary and not camp.is_empty():
		var id:=integer(camp,"id",99)
		var left:Variant=camp.get("left",0)
		if id<CAMPAIGNS.size() and (left is int or left is float) and is_finite(float(left)) and left>0:campaign={"id":id,"left":minf(left,CAMPAIGNS[id].duration)}
	var cool:Variant=data.get("cooldowns",{})
	if cool is Dictionary:
		for id in CAMPAIGNS.size():
			var v:Variant=cool.get(id,0)
			if (v is int or v is float) and is_finite(float(v)):cooldowns[id]=clampf(v,0,CAMPAIGNS[id].cooldown)
	var saved:Variant=data.get("contracts",{})
	if saved is Dictionary:
		for id in CONTRACTS.size():
			if saved.get(id) is Dictionary and saved[id].get("state") in ["active","paid","expired"]:contracts[id]={"state":saved[id].state,"deadline":integer(saved[id],"deadline",day)}
	education_visits=integer(data,"education")

func price_bonus(kind:String)->float:
	return clampf(float(DEFAULTS.get(kind,0)-price(kind))*.25,-2,2)

func pay_overdue()->bool:
	var payment:=mini(arrears(),maxi(0,park.cash))
	if payment<=0:return false
	apply_payment(payment,false)
	return true

func clear_budget(key:String)->bool:
	limits.erase(key)
	return budgets.erase(key)
