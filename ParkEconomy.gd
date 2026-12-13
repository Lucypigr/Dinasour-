extends RefCounted
## Cash-basis daily accounting over existing cumulative counters.
const DAY_SECONDS := 120.0
const HISTORY_LIMIT := 7
const DEFAULTS := {"ticket":4,"food":6,"drink":4}
const MAX_PRICE := {"ticket":24,"food":18,"drink":14}
const LABEL := {"ticket":"門票","food":"餐飲","drink":"飲料"}
const GOODS := {"food":2,"drink":1,"souvenir":3}
const UPKEEP := {"food":4,"drink":3,"toilet":2,"bench":1,"bin":1,"restaurant":8,"souvenir":4,"pavilion":2,"education":3}
const CATEGORIES := ["tickets","donations","shops","construction","feed","wages","repairs","goods","upkeep","acquisitions","research","crisis","animal_sales","grants","attempts","refused"]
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
var attempts := 0
var refused := 0
var day := 1
var day_time := 0.0
var baseline := {}
var history: Array = []

func _init(p: Node):
	park=p

func total() -> Dictionary:
	return {"tickets":park.ledger[0],"donations":park.ledger[1],"shops":park.guests.shop_income,
		"construction":park.ledger[2],"feed":park.ledger[3],"wages":park.staff.wage_spent,"repairs":park.staff.repairs_spent,
		"goods":goods_cost,"upkeep":upkeep_paid,"acquisitions":acquisitions,"research":research_spent,"crisis":crisis_spent,"animal_sales":animal_sales,"grants":grants,"attempts":attempts,"refused":refused}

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

func admit() -> bool:
	attempts+=1
	if price("ticket")>ticket_limit(attempts,park.guests.attraction):
		refused+=1
		return false
	return true

func shop_limit(kind: String,id: int,need: float) -> int:
	return DEFAULTS.get(kind,8 if kind=="souvenir" else 0)+posmod(id*3,5)+int(maxf(0.0,60.0-need)/12.0)

func can_buy(kind: String,g: Dictionary,need: float) -> bool:
	if not GOODS.has(kind):
		return true
	return g.budget>=price(kind) and price(kind)<=shop_limit(kind,g.id,need)+int(park.guests.stars()>=4.0)+int(park.guests.EXP.profile(g).souvenir>=1.5 if kind=="souvenir" else park.guests.EXP.profile(g).service>=1.4) and park.cash+price(kind)>=GOODS[kind]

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
	return true

func daily() -> Dictionary:
	var now:=total()
	var result: Dictionary={}
	for k in CATEGORIES:
		result[k]=maxi(0,now[k]-baseline.get(k,now[k]))
	result["income"]=result.tickets+result.donations+result.shops+result.animal_sales+result.grants
	result["expense"]=result.construction+result.feed+result.wages+result.repairs+result.goods+result.upkeep+result.acquisitions+result.research+result.crisis
	result["net"]=result.income-result.expense
	result["day"]=day
	return result

func upkeep_rate() -> int:
	var amount:=0
	for kind in park.guests.facilities.values():
		amount+=UPKEEP.get(kind,0)
	amount+=park.guests.platforms.size()
	# Staff facilities and animal welfare amenities also incur operating costs.
	amount+=2*int(park.staff.prep_built)+2*int(park.staff.rest_built)
	amount+=park.welfare.facilities.size()
	amount+=2*int(park.staff.maintenance_built)+2*int(park.staff.cleaning_built)
	var units:=0
	for e in park.construction.fences:
		units+=int(park.BUILD_CATALOG.FENCES[park.construction.fence_styles.get(e,"legacy")][5])
	for c in park.construction.paths:
		units+=int(park.BUILD_CATALOG.ROADS[park.construction.path_styles.get(c,"legacy")][3])
	amount+=ceili(units/10.0)
	return amount

func settle_debt():
	var payment:=mini(maxi(0,park.cash),upkeep_debt)
	upkeep_debt-=payment
	park.cash-=payment
	upkeep_paid+=payment

func step(dt: float):
	# No charges accrue while paused or outside simulation.
	var remaining:=maxf(0.0,dt)
	while remaining>0.000001:
		var chunk:=minf(remaining,DAY_SECONDS-day_time)
		day_time+=chunk
		accrued+=upkeep_rate()*chunk/DAY_SECONDS
		remaining-=chunk
		settle_debt()
		if day_time>=DAY_SECONDS-0.000001:
			var bill:=floori(accrued+0.000001)
			accrued=maxf(0.0,accrued-bill)
			upkeep_debt+=bill
			settle_debt()
			var report:=daily()
			report["debt"]=upkeep_debt
			history.push_front(report)
			if history.size()>HISTORY_LIMIT:
				history.pop_back()
			day+=1
			day_time=0.0
			baseline=total()

func snapshot() -> Dictionary:
	return {"prices":prices.duplicate(),"goods":goods_cost,"upkeep":upkeep_paid,"debt":upkeep_debt,
		"accrued":accrued,"acquisitions":acquisitions,"research":research_spent,"crisis":crisis_spent,"animal_sales":animal_sales,"grants":grants,"attempts":attempts,"refused":refused,"day":day,"time":day_time,
		"baseline":baseline.duplicate(),"history":history.duplicate(true)}

func integer(data: Dictionary,key: String,fallback: int=0) -> int:
	var v: Variant=data.get(key,fallback)
	return maxi(0,int(v)) if v is int or v is float else fallback

func restore(data: Variant):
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
	attempts=integer(data,"attempts")
	refused=mini(attempts,integer(data,"refused"))
	day=maxi(1,integer(data,"day",1))
	var t: Variant=data.get("time",0.0)
	day_time=clampf(float(t),0,DAY_SECONDS-0.00001) if t is int or t is float else 0.0
	var a: Variant=data.get("accrued",0.0)
	accrued=maxf(0.0,float(a)) if a is int or a is float else 0.0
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
				history.append(row)
