extends Node
## One-time park development objectives. No artificial research locks or recurring bonuses.
const STAGES=["起步","擴建","成長","保育"]
const GOALS=[
	[["feeder","第一座食槽","建好原棲地食槽",1,35],["feed","準備飼料","累計補料支出",12,20],["sight","動物初見","成功觀賞次數",3,45],["depart","歡送遊客","完成遊覽離園人次",5,45]],
	[["habitat","擴展園區","連通的封閉新棲地",1,100],["species2","多樣園區","可供觀賞物種",2,80],["service","完善服務","不同遊客服務種類",2,55],["staff","照護團隊","在職飼養員",1,30]],
	[["dino","史前居民","棲地中可觀賞恐龍物種",1,100],["welfare","健康環境","全體福利達 70 持續秒數",20,80],["happy","賓至如歸","滿意度達 75 的離園人次",10,100],["dna","研究突破","完整 DNA 的恐龍物種",1,100]],
	[["species4","生物多樣性","可供觀賞物種",4,120],["birth","新生命","累計園內出生動物",3,110],["release","保育成果","成功保育野放動物",1,150],["profit","健康營運","單日不含補助的正淨利",1,90]]
]
var park: Node
var completed: Dictionary={}
var claimed: Dictionary={}
var sample_time:=0.0
var welfare_time:=0.0
var timer:=0.0
var panel:=PanelContainer.new()
var open_button: Button
var header:=Label.new()
var tabs: Array[Button]=[]
var rows:=VBoxContainer.new()
var feedback_box:=VBoxContainer.new()
var row_labels: Array[Label]=[]
var bars: Array[ProgressBar]=[]
var claim_buttons: Array[Button]=[]
var feedback_label:=Label.new()
var footer:=Label.new()
var page:=0
var status:=""
# No additional cash prizes: the original sixteen subsidy claims stay unchanged.
const JOURNEY=[
	["healthy_species","新居民","健康飼養不同物種",3],
	["wetland","濕地生態","連通棲地內有可使用水域",1],
	["aviary","展翅園區","實際有圍欄、屋頂和出入口的鳥園",1],
	["marine","海洋生態","實際可飼養的水族館水槽",1],
	["birth","生命延續","動物出生",3],
	["release","守護自然","保育野放",1],
	["dna","史前足跡","完整 DNA 研究",3],
	["profit_days","穩健經營","最近七日營業淨利為正",7],
	["welfare_streak","照護典範","全體福利達標持續秒數",120],
	["happy","賓至如歸","滿意離園人次",30],
	["expansion","園區擴張","實際購地等級",2],
	["habitat","多樣棲地","入口連通的封閉棲地",4]
]
var achievements:Dictionary={}
var healthy_species:Dictionary={}
var welfare_streak:=0.0
var event_text:=""
var event_until:=0.0
var last_births:=0
var last_dna:=0
var journey_box:=VBoxContainer.new()
var journey_scroll:=ScrollContainer.new()

func journey_values(values:Dictionary)->Dictionary:
	var result:=values.duplicate()
	result.healthy_species=healthy_species.size()
	result.wetland=0
	for c in park.construction.wet_cells:
		if park.habitats.usable(park.habitats.region_at(c)):
			result.wetland=1;break
	result.aviary=0
	for c in park.aviary.roofs:
		var id:int=park.habitats.region_at(c)
		if park.aviary.sealed(id).closed:
			result.aviary=1;break
	result.marine=0
	for c in park.aquarium.tanks:
		var id:int=park.habitats.region_at(c)
		if park.habitats.usable(id) and park.aquarium.space(id,"ocellaris_clownfish").volume>=10.0:
			result.marine=1;break
	result.profit_days=park.economy.history.filter(func(r):return int(r.get("operating_profit",0))>0).size()
	result.welfare_streak=floori(welfare_streak)
	result.expansion=park.construction.size_index
	return result

func observe_journey(seconds:float,base:Dictionary={}):
	for i in park.animals.size():
		if park.crisis.ill(i) or park.crisis.escaped(i):continue
		var a:Dictionary=park.welfare.individuals[i]
		if minf(a.health,minf(a.water,park.hunger[i]))>=65.0:
			healthy_species[park.population.records[i].species]=true
	welfare_streak=minf(120.0,welfare_streak+seconds) if good_welfare() else 0.0
	var values:=journey_values(base if not base.is_empty() else metrics())
	for item in JOURNEY:
		if values.get(item[0],0)>=item[3] and not achievements.has(item[0]):
			achievements[item[0]]=true
			event_text="達成成就："+item[1]
			event_until=park.elapsed+5.0
			park.audio_park.notify_event()
	if park.population.births>last_births:
		event_text="園區迎來新生命！";event_until=park.elapsed+5.0;park.audio_park.notify_event()
	if values.dna>last_dna:
		event_text="研究完成！";event_until=park.elapsed+5.0;park.audio_park.notify_event()
	last_births=park.population.births
	last_dna=values.dna

func refresh_journey():
	for child in journey_box.get_children():journey_box.remove_child(child);child.queue_free()
	var values:=journey_values(metrics())
	var head:=Label.new();head.text="成就 %d／%d｜不重複發放補助"%[achievements.size(),JOURNEY.size()];journey_box.add_child(head)
	for item in JOURNEY:
		var label:=Label.new()
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		label.text=("%s  %s｜%d／%d\n%s"%["✓" if achievements.has(item[0]) else "○",item[1],item[3] if achievements.has(item[0]) else mini(item[3],int(values.get(item[0],0))),item[3],item[2]])
		label.add_theme_color_override("font_color",Color("b7dca8") if achievements.has(item[0]) else Color("e9f2e8"))
		journey_box.add_child(label)

func _init(p: Node):
	park=p

func goals() -> Array:
	var result: Array=[]
	for group in GOALS: result.append_array(group)
	return result

func goal(id: String) -> Array:
	for item in goals():
		if item[0]==id: return item
	return []

func metrics() -> Dictionary:
	var viewable: Dictionary={}
	var dinosaur: Dictionary={}
	for view in park.guests.views:
		if view.get("opaque",false): continue
		for i in view.animals:
			if i<0 or i>=park.population.records.size() or park.crisis.escaped(i): continue
			var species: String=park.population.records[i].species
			viewable[species]=true
			if species in park.research.DINOS: dinosaur[species]=true
	var count:=0
	for i in park.habitats.regions.size():
		if park.habitats.usable(i):
			# Usable habitat requires a gate beside a road; additionally require road entry connection.
			for e: Vector3i in park.construction.gates:
				var pair: Array=park.construction.adjacent_cells(e)
				if (park.habitats.region_at(pair[0])==i and park.guests.reachable.has(pair[1])) or (park.habitats.region_at(pair[1])==i and park.guests.reachable.has(pair[0])):
					count+=1
					break
	var services: Dictionary={}
	for k in park.guests.facilities.values():
		if park.guests.NEEDS.has(park.guests.service_kind(k)): services[park.guests.service_kind(k)]=true
	var dna:=0
	for k in park.research.dna:
		if park.research.dna[k]>=100: dna+=1
	var profit:=0
	for report in park.economy.history:
		if report.net-int(report.get("grants",0))>0: profit=1
	return {"feeder":int(park.site>=0),"feed":park.ledger[3],"sight":park.guests.sightings,"depart":park.guests.departed,
		"habitat":count,"species2":viewable.size(),"service":services.size(),"staff":park.staff.workers.size(),
		"dino":dinosaur.size(),"welfare":floori(welfare_time),"happy":park.guests.satisfied_departures,"dna":dna,
		"species4":viewable.size(),"birth":park.population.births,"release":park.research.released,"profit":profit}

func evaluate() -> Dictionary:
	var values:=metrics()
	for item in goals():
		if values.get(item[0],0)>=item[3]: completed[item[0]]=true
	if is_instance_valid(open_button):
		var ready:=completed.size()-claimed.size()
		open_button.text="目標 %d"%ready if ready>0 else "目標"
	return values

func good_welfare() -> bool:
	if park.animals.size()<2: return false
	for i in park.animals.size():
		if park.crisis.ill(i) or park.crisis.escaped(i) or park.welfare.overall(park.welfare_scores(i))<70: return false
	return true

func step(dt: float):
	# Slow sampling avoids rebuilding metrics on every 30Hz simulation tick.
	sample_time+=dt
	if sample_time>=1.0:
		var seconds:=sample_time
		sample_time=0.0
		if not completed.has("welfare"):
			welfare_time=minf(20.0,welfare_time+seconds) if good_welfare() else 0.0
		var values:=evaluate()
		observe_journey(seconds,values)

func claim(id: String) -> bool:
	evaluate()
	var item:=goal(id)
	if item.is_empty() or not completed.has(id) or claimed.has(id): return false
	claimed[id]=true
	var reward: int=0 if park.sandbox else item[4]
	park.cash+=reward
	park.economy.grants+=reward
	status="已達成 "+item[1]+("｜沙盒無補助" if park.sandbox else "｜補助 +%d"%reward)
	park.persist()
	refresh_panel()
	park.refresh()
	return true

func snapshot() -> Dictionary:
	return {"completed":completed.keys(),"claimed":claimed.keys(),"welfare_time":welfare_time,"sample":sample_time,"achievements":achievements.keys(),"healthy_species":healthy_species.keys(),"welfare_streak":welfare_streak}

func restore(data: Variant):
	if not data is Dictionary: return
	for key in ["completed","claimed"]:
		var values: Variant=data.get(key,[])
		if not values is Array: continue
		for id in values:
			if id is String and not goal(id).is_empty():
				completed[id]=true
				if key=="claimed": claimed[id]=true
	var saved: Variant=data.get("welfare_time",0.0)
	welfare_time=clampf(float(saved),0,20) if (saved is float or saved is int) and is_finite(float(saved)) else 0.0
	var sample: Variant=data.get("sample",0.0)
	sample_time=clampf(float(sample),0,.999) if (sample is float or sample is int) and is_finite(float(sample)) else 0.0
	var earned:Variant=data.get("achievements",[])
	if earned is Array:
		for achievement in JOURNEY:
			if earned.has(achievement[0]):achievements[achievement[0]]=true
	var species:Variant=data.get("healthy_species",[])
	if species is Array:
		for key in species:
			if key is String and preload("res://ParkSpecies.gd").DATA.has(key):healthy_species[key]=true
	var streak:Variant=data.get("welfare_streak",0.0)
	welfare_streak=clampf(float(streak),0,120) if (streak is int or streak is float) and is_finite(float(streak)) else 0.0
	last_births=park.population.births
	for key in park.research.dna:
		if park.research.dna[key]>=100:last_dna+=1


func button(parent: Control,title: String,callback: Callable,width:=76) -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size=Vector2(width,44)
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func build_ui(top: Control):
	open_button=button(top,"目標",open,68)
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left=8
	panel.offset_right=-8
	panel.offset_top=8
	panel.offset_bottom=-8
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var head:=HBoxContainer.new()
	col.add_child(head)
	header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_font_size_override("font_size",18)
	head.add_child(header)
	button(head,"返回園區",close,96)
	var tabrow:=HBoxContainer.new()
	park.ux.row_scroll(col,tabrow)
	for i in 6:
		var b:=button(tabrow,STAGES[i] if i<4 else ("遊客報告" if i==4 else "成就"),select_page.bind(i),100)
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		tabs.append(b)
	col.add_child(rows)
	rows.size_flags_vertical=Control.SIZE_EXPAND_FILL
	for i in 4:
		var row:=HBoxContainer.new()
		row.size_flags_vertical=Control.SIZE_EXPAND_FILL
		rows.add_child(row)
		var left:=VBoxContainer.new()
		left.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		row.add_child(left)
		var label:=Label.new()
		label.add_theme_font_size_override("font_size",15)
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		left.add_child(label)
		row_labels.append(label)
		var bar:=ProgressBar.new()
		bar.custom_minimum_size.y=10
		bar.show_percentage=false
		var fill:=StyleBoxFlat.new()
		fill.bg_color=Color("93bd89")
		fill.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("fill",fill)
		left.add_child(bar)
		bars.append(bar)
		claim_buttons.append(button(row,"領取",claim_row.bind(i),110))
	var feedback_scroll:=ScrollContainer.new()
	feedback_scroll.name="FeedbackScroll"
	feedback_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	feedback_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(feedback_scroll)
	feedback_scroll.add_child(feedback_box)
	feedback_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	journey_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	journey_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	journey_scroll.scroll_deadzone=12
	col.add_child(journey_scroll);journey_scroll.add_child(journey_box);journey_box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	feedback_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	feedback_label.add_theme_font_size_override("font_size",18)
	feedback_box.add_child(feedback_label)
	footer.add_theme_font_size_override("font_size",14)
	footer.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	col.add_child(footer)
	panel.hide()
	evaluate()

func open():
	if not park.guide.modal.is_empty(): return
	park.guide.pause_for_modal()
	park.guide.modal="progress"
	park.set_speed(0)
	status=""
	evaluate()
	page=0
	for group in range(GOALS.size()):
		if GOALS[group].any(func(item):return not claimed.has(item[0])):
			page=group
			break
	panel.show()
	refresh_panel()

func close():
	if park.guide.modal!="progress": return
	panel.hide()
	park.guide.modal=""
	park.guide.resume_from_modal()
	park.refresh()

func select_page(value: int):
	page=clampi(value,0,5)
	status=""
	refresh_panel()

func claim_row(index: int):
	if page<4: claim(GOALS[page][index][0])

func feedback_text() -> String:
	var report: Dictionary=park.guests.feedback()
	var today: Dictionary=park.economy.daily()
	var text: String="累計觀賞 %d 次｜完成服務 %d 次｜離園 %d 人\n本日拒絕入園 %d／%d 人｜目前排隊 %d 人\n"%[park.guests.sightings,park.guests.service_visits,park.guests.departed,today.refused,today.attempts,park.guests.queue_total()]
	if report.sample==0: return text+"尚無完整離園回饋。讓遊客完成行程後即可查看報告。"
	text+="最近 %d 位離園｜平均滿意度 %d%%｜滿意 %d 人\n成功觀賞 %d 人｜未成功觀賞 %d 人｜曾放棄排隊 %d 人\n"%[report.sample,report.average,report.happy,report.seen,report.sample-report.seen,report.wait]
	text+="離園時需求不足：餐飲 %d｜飲料 %d｜廁所 %d｜座椅 %d 人\n"%[report.low.food,report.low.drink,report.low.toilet,report.low.bench]
	var worst: String="food"
	for key in report.low:
		if report.low[key]>report.low[worst]: worst=key
	var advice: String="目前回饋穩定，可嘗試增加物種與觀景區。"
	if today.attempts>=3 and today.refused*3>=today.attempts: advice="票價可能過高，檢查門票及園區吸引力。"
	elif report.wait>=2: advice="改善排隊：增加熱門服務設施或分散人流。"
	elif report.seen*2<report.sample: advice="改善觀賞：檢查步道、觀景台及動物位置。"
	elif report.low[worst]>0: advice="改善需求：增加%s或調整定價。"%park.guests.LABEL[worst]
	return text+"建議："+advice

func mentor_goal()->String:
	if not park.crisis.sick.is_empty():return "林伯：有人病了，咱們先到動物那頁找獸醫。"
	if park.site<0:return "林伯：給水豚挑一頭放食槽，放好了記得補草。"
	if park.stock==0 and park.relocated.has(false):return "林伯：原區的草見底了，回園按補料吧。"
	if not park.staff.workers.any(func(w):return w.role=="keeper"):return "林伯：想空出手來逛逛？去員工那兒請個飼養員吧。"
	if not park.staff.prep_built and not park.staff.logistics.has_kind("prep"):return "林伯：師傅有了，還得在員工那頁建間備料室。"
	if not good_welfare():return "林伯：先到管理中心看看警告，照料好這幾隻再添新夥伴。"
	if park.economy.wage_debt()>0 or park.cash<100:return "林伯：手頭有點緊，先翻翻財務管理，看看哪筆花得最多。"
	if not park.relocated.has(true):return "林伯：從建造鋪條路、圍個新家，再去動物市場走走。"
	if not park.research.lab_built:return "林伯：園裡安頓好了，去經營那頁看看研究室吧。"
	if last_births==0:return "林伯：到動物那頁看繁殖，替牠們挑對象前，先查查血統。"
	return "林伯：小傢伙長大了，去管理中心看看保育的進度吧。"

func refresh_panel():
	if not is_instance_valid(open_button) or not panel.visible: return
	var values:=evaluate()
	header.text="園區里程碑 %d／%d｜聲望 %d｜現金 %d"%[claimed.size(),goals().size(),roundi(park.research.reputation),park.cash]
	for i in tabs.size(): tabs[i].disabled=i==page
	rows.visible=page<4
	feedback_box.visible=page==4
	feedback_box.get_parent().visible=page==4
	journey_scroll.visible=page==5
	if page==5:
		refresh_journey()
	elif page==4:
		feedback_label.text=feedback_text()
	else:
		for i in 4:
			var item: Array=GOALS[page][i]
			var id: String=item[0]
			var current: int=item[3] if completed.has(id) else mini(item[3],values.get(id,0))
			row_labels[i].text="%s｜%s  %d／%d"%[item[1],item[2],current,item[3]]
			bars[i].max_value=item[3]
			bars[i].value=current
			claim_buttons[i].disabled=claimed.has(id) or not completed.has(id)
			claim_buttons[i].text="已領取" if claimed.has(id) else ("領取 +%d"%item[4] if not park.sandbox else "達成")
	footer.text=status if not status.is_empty() else ("沙盒目標供測試，無補助。" if park.sandbox else mentor_goal())
