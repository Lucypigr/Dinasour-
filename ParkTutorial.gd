extends RefCounted
## Evidence-only onboarding. No simulation state is fabricated, and replay never grants cash.
const SPECIES="fox"
const SUBSIDY=600
const SIDE=3
const TITLES=["操作鏡頭","建造水豚食槽","補料與進食","查看動物福利","認識赤狐","連接公共步道","建造封閉圍欄","設置大門","生活設施","準備肉類與水","棲地造景","引進赤狐","聘僱與派工","實際動物照護","接待遊客","穩定福利","確認經營成果"]
const CHAPTERS=["認識園區","規劃新棲地","準備生活環境","引進新動物"]
const LESSONS=["拖曳、雙指縮放、旋轉、全園，四種操作都試一次。","選近側食槽並確認，花費 60。","補料 12 元，等水豚真正吃掉飼料。","點選水豚，查看七項福利數值。","百科選赤狐：獨居肉食，至少 20 平方公尺；推薦 36。","自由建造 → 步道，依亮點選起點與終點。","圍欄 → 原圍欄，沿亮點建造四邊。","大門 → 點亮起的圍欄，確認；必須連通公共道路。","棲地 → 設施，建大食槽、水槽、休息區各一。","補肉；水槽建成即滿，可補水。裝飾水景不能飲用。","造景：樹木、遮蔭棚、氣味木各一。","市場選赤狐，查看性別與遺傳，選新棲地並購買。","員工：聘僱飼養員、備料室與休息室，點新棲地派工。","保持供應，等赤狐實際進食、飲水、休息和員工完工。","至少一位遊客實際看見赤狐；保持步道及視線暢通。","福利至少 70%，無危急需求、疾病、逃脫，持續 30 秒。","查看帳本報表，管理中心選棲地或遊客，確認經營成果。"]
var park: Node
var status:="not_started"
var step:=-1
var origin:=Vector2i(6,2)
var planned:=false
var baseline:=0
var subsidy:=false
var camera_bits:=0
var starter_ate:=false
var inspected:=false
var encyclopedia:=false
var target_uid:=-1
var evidence:Dictionary={}
var care:=false
var care_kind:=""
var seen:=false
var stable:=0.0
var ledger_viewed:=false
var management_viewed:=false
var contexts:Dictionary={}
var contextual_enabled:=true
var context_message:=""
var context_until:=0.0
var initial_budget:=0

func _init(p:Node):
	park=p

func start(fresh:=false):
	if status=="completed": return
	if status=="not_started":
		baseline=park.population.next_id
		choose_plot()
		step=0
		if fresh and not park.sandbox and not subsidy:
			# Standard build 60+12+12+72+8+40+24+20+18+14+28+22+50+30+45+30 = 485.
			# Remaining 275 of 760 starting cash covers repeat supplies and operating costs.
			park.cash+=SUBSIDY
			park.economy.grants+=SUBSIDY
			subsidy=true
			initial_budget=park.cash
	if step<0: step=0
	status="active"

func restart():
	# Only tutorial evidence resets; the actual park and one-time subsidy stay intact.
	status="not_started"
	step=-1
	camera_bits=0
	starter_ate=false
	inspected=false
	encyclopedia=false
	target_uid=-1
	evidence.clear()
	care=false
	care_kind=""
	seen=false
	stable=0.0
	ledger_viewed=false
	management_viewed=false
	start(false)

func chapter(index:int)->String:
	return CHAPTERS[0 if index<4 else 1 if index<8 else 2 if index<11 else 3]

func choose_plot()->bool:
	# Search empty rectangular plots beside the existing starter public road extension.
	for x in range(6,23):
		var a:=Vector2i(x,2)
		var clear:=true
		for dx in SIDE:
			for dz in SIDE:
				var c:=a+Vector2i(dx,dz)
				if not park.construction.flat_cell(c) or park.construction.protected_path(c) or park.construction.paths.has(c) or park.habitats.region_at(c)>=0 or park.habitat_art.items.has(c) or park.welfare.facilities.has(c) or park.guests.facilities.has(c):
					clear=false
				for e in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
					if park.construction.fences.has(e): clear=false
		var copy:RefCounted=preload("res://ParkConstruction.gd").new()
		copy.restore(park.construction.snapshot())
		var road:Dictionary=copy.path_preview(Vector2i(6,1),Vector2i(x+2,1))
		if not road.valid and not road.items.is_empty(): clear=false
		for rx in range(6,x+3):
			if copy.paths.has(Vector2i(rx,1)) and not copy.public_path(Vector2i(rx,1)):clear=false
			if rx>=6 and copy.fences.has(Vector3i(rx,1,1)):clear=false
		for c in road.items:
			if park.habitat_art.items.has(c) or park.guests.facilities.has(c) or park.welfare.facilities.has(c) or park.habitats.region_at(c)>=0: clear=false
		if clear and not road.items.is_empty() and not copy.commit(road,999999): clear=false
		var corners:Array=corners_at(a)
		for i in 4:
			var fence:Dictionary=copy.fence_preview(corners[i],corners[i+1])
			if not fence.valid or not copy.commit(fence,999999): clear=false; break
		var gate:Dictionary=copy.gate_preview(copy.edge_center(Vector3i(x,2,0)))
		if clear and copy.commit(gate,999999):
			var map:RefCounted=preload("res://ParkHabitatMap.gd").new(copy)
			map.rebuild()
			if not map.usable(map.region_at(a)):continue
			origin=a
			planned=true
			return true
	planned=false
	return false

func corners_at(a:Vector2i)->Array:
	return [a,a+Vector2i(SIDE,0),a+Vector2i(SIDE,SIDE),a+Vector2i(0,SIDE),a]

func home()->int:
	return park.habitats.region_at(origin) if planned else -1

func in_home(c:Variant)->bool:
	return c is Vector2i and home()>=0 and park.habitats.region_at(c)==home()

func road_ok()->bool:
	if not planned:return false
	for x in range(origin.x,origin.x+SIDE):
		if not park.guests.reachable.has(Vector2i(x,origin.y-1)):return false
	return true

func fence_ok()->bool:
	var id:=home()
	if id<0 or park.habitats.regions[id].conflict or park.habitats.regions[id].area<36:return false
	for c:Vector2i in park.habitats.regions[id].cells:
		for d:Vector2i in park.habitats.DIRECTIONS:
			if park.habitats.region_at(c+d)==id:continue
			var e:Vector3i=park.habitats.edge(c,c+d)
			if not park.construction.fences.has(e) or park.construction.security(e)<61:return false
	return true

func gate_ok()->bool:
	return road_ok() and fence_ok() and park.habitats.usable(home()) and not park.staff.route(park.staff.SPAWN,origin).is_empty()

func facility(kind:String)->Variant:
	for c in park.welfare.facilities:
		if in_home(c) and park.welfare.facilities[c]==kind and park.staff.serviceable(c):return c
	return null

func stocked()->bool:
	var water:Variant=facility("water")
	var food:Variant=facility("food")
	return food!=null and water!=null and park.staff.water_available(water) and park.habitat_meat.get(food,0)>0

func deco(group:String)->bool:
	for c in park.habitat_art.items:
		if in_home(c) and preload("res://ParkBuildCatalog.gd").group(park.habitat_art.items[c])==group:return true
	return false

func uid_index()->int:
	return park.population.index_of(target_uid)

func target_valid()->bool:
	var i:=uid_index()
	return i>=0 and park.population.records[i].species==SPECIES and park.relocated[i] and park.crisis.home_id(i)==home() and not park.crisis.escaped(i)

func keeper_ready()->bool:
	if not park.staff.prep_built or not park.staff.rest_built:return false
	for w in park.staff.workers:
		if w.role=="keeper" and in_home(w.zone) and w.debt==0:return true
	return false

func healthy()->bool:
	if not target_valid() or not gate_ok():return false
	var i:=uid_index()
	var scores:Array=park.welfare_scores(i)
	return park.welfare.overall(scores)>=70 and scores.min()>=30 and scores[5]>=100 and scores[6]>=80 and not park.crisis.ill(i) and park.crisis.enclosure_safety(i)>=100 and not park.crisis.closed()

func camera_action(kind:String):
	if status!="active":return
	var bit:int={"pan":1,"zoom":2,"rotate":4,"overview":8}.get(kind,0)
	camera_bits|=bit

func animal_event(i:int,kind:String):
	if status not in ["active","paused","skipped"]:return
	if kind=="food" and park.population.records[i].species=="capybara" and not park.relocated[i]:starter_ate=true
	if park.population.records[i].id==target_uid and target_valid():evidence[kind]=true

func purchase(uid:int):
	if status not in ["active","paused","skipped"] or uid<baseline:return
	var i:int=park.population.index_of(uid)
	if i>=0 and park.population.records[i].species==SPECIES and park.relocated[i] and park.crisis.home_id(i)==home() and not target_valid():
		target_uid=uid
		evidence.clear()
		care=false
		care_kind=""
		seen=false
		stable=0.0

func staff_event(w:Dictionary,c:Vector2i,kind:String):
	if status not in ["active","paused","skipped"] or not target_valid():return
	if w.role=="keeper" and in_home(c) and kind in ["feed","water","clean","repair"]:
		care=true
		care_kind=kind

func guest_event(i:int,quality:float):
	if status in ["active","paused","skipped"] and i>=0 and quality>=30 and target_valid() and i==uid_index():seen=true

func tick(dt:float):
	if status not in ["active","paused","skipped"]:return
	if target_uid>=0 and uid_index()<0:
		target_uid=-1
		evidence.clear()
		care=false
		care_kind=""
		seen=false
		stable=0.0
	if status=="active" and target_valid() and evidence.has("food") and evidence.has("water") and evidence.has("rest") and care and seen and keeper_ready() and healthy() and facility("food")!=null and facility("rest")!=null and facility("water")!=null and ready(10):
		stable=minf(30,stable+dt)
	else:stable=0.0

func ready(index:int)->bool:
	match index:
		0:return camera_bits==15
		1:return park.site>=0
		2:return starter_ate
		3:return inspected
		4:return encyclopedia and planned
		5:return road_ok()
		6:return fence_ok()
		7:return gate_ok()
		8:return facility("food")!=null and facility("water")!=null and facility("rest")!=null
		9:return stocked()
		10:return deco("tree") and deco("shelter") and deco("log")
		11:return target_valid()
		12:return keeper_ready()
		13:return target_valid() and evidence.has("food") and evidence.has("water") and evidence.has("rest") and care
		14:return seen and target_valid()
		15:return stable>=30
		16:return ledger_viewed and management_viewed and stable>=30 and healthy() and keeper_ready() and target_valid() and ready(8) and ready(10) and ready(13) and seen
	return false

func evaluate()->bool:
	if status!="active":return false
	# Missing critical prerequisites cause a repair step, not permanent false success.
	var before:=step
	if step>5:
		for i in [5,6,7,8,10,11,12]:
			if i>=step:break
			if not ready(i):
				step=i
				break
	while step<TITLES.size() and ready(step):
		step+=1
	if step>=TITLES.size():
		step=-1
		status="completed"
	return step!=before

func snapshot()->Dictionary:
	return {"version":2,"status":status,"step":step,"origin":origin,"planned":planned,"baseline":baseline,"subsidy":subsidy,"initial_budget":initial_budget,"camera":camera_bits,"starter_ate":starter_ate,"inspected":inspected,"encyclopedia":encyclopedia,"uid":target_uid,"evidence":evidence.duplicate(),"care":care,"care_kind":care_kind,"seen":seen,"stable":stable,"ledger":ledger_viewed,"management":management_viewed,"contexts":contexts.duplicate(),"contextual":contextual_enabled}

func restore(d:Variant):
	if not d is Dictionary or d.get("version")!=2:return
	status=d.get("status","not_started") if d.get("status") in ["not_started","active","paused","skipped","completed"] else "not_started"
	step=clampi(int(d.get("step",0)),0,TITLES.size()-1) if status in ["active","paused","skipped"] else -1
	origin=d.get("origin",Vector2i(6,2)) if d.get("origin") is Vector2i else Vector2i(6,2)
	planned=d.get("planned",false)==true
	baseline=maxi(0,int(d.get("baseline",0)))
	subsidy=d.get("subsidy",false)==true
	initial_budget=int(d.get("initial_budget",0))
	camera_bits=int(d.get("camera",0))&15
	starter_ate=d.get("starter_ate",false)==true
	inspected=d.get("inspected",false)==true
	encyclopedia=d.get("encyclopedia",false)==true
	target_uid=int(d.get("uid",-1))
	evidence=d.get("evidence",{}).duplicate() if d.get("evidence") is Dictionary else {}
	care=d.get("care",false)==true
	care_kind=str(d.get("care_kind",""))
	seen=d.get("seen",false)==true
	# Require a fresh continuous interval after reload; historical actions remain.
	stable=0.0
	ledger_viewed=d.get("ledger",false)==true
	management_viewed=d.get("management",false)==true
	contexts=d.get("contexts",{}).duplicate() if d.get("contexts") is Dictionary else {}
	contextual_enabled=d.get("contextual",true)==true
