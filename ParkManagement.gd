extends Node
var park: Node
var panel := PanelContainer.new()
var listing := VBoxContainer.new()
var filter := 0
var tab := 0
var filters := ["全部","恐龍","動物","低福利","患病","幼年"]
var filter_button: Button
var heat := Node3D.new()
var heat_on := false
var heat_snapshot: Dictionary = {}

func _init(p: Node):
	park=p

func button(parent: Control, title: String, action: Callable) -> Button:
	var b:=Button.new()
	b.text=title
	b.custom_minimum_size.y=34
	parent.add_child(b)
	b.pressed.connect(action)
	return b

func build_ui(parent: Control):
	button(parent,"管理",open)
	park.add_child(heat)
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left=8
	panel.offset_right=-8
	panel.offset_top=8
	panel.offset_bottom=-8
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var bar:=HBoxContainer.new()
	col.add_child(bar)
	for i in 5:
		button(bar,["動物","棲地","遊客","警告","員工"][i],choose_tab.bind(i))
	filter_button=button(bar,"全部",cycle_filter)
	button(bar,"熱區",toggle_heat)
	button(bar,"百科",open_catalog)
	button(bar,"返回",close)
	var scroll:=ScrollContainer.new()
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	scroll.add_child(listing)
	listing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.hide()

func open():
	if not park.guide.modal.is_empty(): return
	park.guide.pause_for_modal()
	park.guide.modal="management"
	park.set_speed(0)
	panel.show()
	rebuild()

func close():
	if park.guide.modal!="management": return
	panel.hide()
	park.guide.modal=""
	park.guide.resume_from_modal()

func open_catalog():
	close()
	park.guide.open_encyclopedia()

func choose_tab(i: int):
	tab=i
	rebuild()

func cycle_filter():
	filter=(filter+1)%filters.size()
	rebuild()

func animal_matches(i: int) -> bool:
	var r: Dictionary=park.population.records[i]
	var dino: bool=r.species in park.research.DINOS
	match filter:
		1: return dino
		2: return not dino
		3: return park.welfare_scores(i).min()<40
		4: return park.crisis.ill(i)
		5: return float(r.get("age",0))<float(park.population.profile(r).get("adult",1))
	return true

func locate(i: int):
	if i<0 or i>=park.animals.size(): return
	close()
	park.select_animal(i)
	park.set_view(true)
	park.draw_buttons()
	park.refresh()

func row(value: String):
	var label:=Label.new()
	label.text=value
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	listing.add_child(label)

func rebuild():
	for n in listing.get_children():
		listing.remove_child(n)
		n.queue_free()
	filter_button.visible=tab==0
	filter_button.text=filters[filter]
	match tab:
		0:
			for i in park.animals.size():
				if not animal_matches(i): continue
				var r: Dictionary=park.population.records[i]
				var score: int=roundi(park.welfare.overall(park.welfare_scores(i)))
				var state: String="逃脫" if park.crisis.escaped(i) else "患病" if park.crisis.ill(i) else park.actions[i]
				button(listing,"%s｜%s｜福利 %d%%｜%s"%[park.animal_name(i),park.population.description(i),score,state],locate.bind(i))
				row(park.ecology.advice(i))
		1:
			row("原棲地｜清潔 %d｜飼料 %d"%[roundi(park.staff.cleanliness_zone("starter")),park.stock])
			for i in park.animals.size():
				if not park.relocated[i]: row(park.animal_name(i)+"｜"+park.ecology.advice(i))
			for id in park.habitats.regions.size():
				if not park.habitats.usable(id): continue
				var r: Dictionary=park.habitats.regions[id]
				var count:=0
				var food:=0
				for i in park.animals.size():
					if park.relocated[i] and park.habitats.region_at(park.construction.cell(park.animals[i].position))==id: count+=1
				for c in r.cells:
					food+=int(park.habitat_food.get(c,0))+int(park.habitat_meat.get(c,0))
				var need:=0.0
				for i in park.animals.size():
					if park.relocated[i] and park.habitats.region_at(park.construction.cell(park.animals[i].position))==id:
						need+=float(park.population.profile(park.population.records[i]).space)
				var broken:=0
				for c in r.cells:
					if park.welfare.facilities.has(c) and not park.staff.serviceable(c): broken+=1
				row("空間使用 %d%%｜故障設備 %d"%[roundi(100.0*need/maxf(1.0,float(r.area))),broken])
				row("棲地 %d｜面積 %d｜動物 %d｜飼料 %d｜清潔 %d"%[id+1,int(r.area),count,food,roundi(park.staff.cleanliness_zone(r.cells[0]))])
				for i in park.animals.size():
					if park.ecology.home(i)==id and not park.crisis.escaped(i): row(park.animal_name(i)+"｜"+park.ecology.advice(i))
		2:
			row("遊客 %d｜排隊 %d｜滿意 %d%%｜垃圾 %d 處"%[park.visitors.size(),park.guests.queue_total(),roundi(park.guests.rating),park.staff.litter.size()])
			for c in park.guests.facilities:
				var kind: String=park.guests.facilities[c]
				if kind=="bin": row("垃圾桶 %s｜%d/6"%[str(c),park.staff.bin_load.get(c,0)])
				else: row("%s %s｜現場 %d／容量 %d"%[park.guests.LABEL[kind],str(c),park.guests.queue_count(c),park.guests.SERVICE_CAPACITY[kind]])
		3:
			for message in alerts(): row(message)
		4: staff_page()
	if listing.get_child_count()==0: row("無資料")

func staff_action(action: String,index: int,arg: Variant=null):
	var staff: Node=park.staff
	match action:
		"hire": staff.hire(arg)
		"room": staff.build(arg)
		"clinic": park.crisis.build_clinic()
		"fire": staff.dismiss(index)
		"zone":
			staff.workers[index].zone=arg
			staff.release(staff.workers[index])
		"priority":
			var w: Dictionary=staff.workers[index]
			w.priority="near" if w.priority=="urgent" else "urgent"
			staff.release(w)
		"locate":
			var pos: Vector3=staff.workers[index].node.position
			close()
			park.set_view(false)
			park.camera_control.center=pos
			park.camera_control.overview_size=8.0
			park.camera_control.apply_overview()
			return
	park.persist()
	rebuild()

func staff_page():
	var staff: Node=park.staff
	row("員工 %d/%d｜薪資每 60 秒｜點選工作區域與優先順序"%[staff.workers.size(),staff.MAX_WORKERS])
	var rooms:=HBoxContainer.new()
	listing.add_child(rooms)
	button(rooms,"備料室 −45",staff_action.bind("room",-1,"prep")).disabled=staff.prep_built or park.cash<staff.PREP_COST
	button(rooms,"休息室 −30",staff_action.bind("room",-1,"rest")).disabled=staff.rest_built or park.cash<staff.REST_COST
	button(rooms,"獸醫中心 −80",staff_action.bind("clinic",-1)).disabled=park.crisis.clinic or park.cash<park.crisis.CLINIC_COST
	var hires:=HBoxContainer.new()
	listing.add_child(hires)
	for role in staff.ROLES:
		var spec: Dictionary=staff.ROLES[role]
		button(hires,"%s −%d"%[spec.label,spec.hire],staff_action.bind("hire",-1,role)).disabled=staff.workers.size()>=staff.MAX_WORKERS or park.cash<spec.hire
	for role in staff.ROLES:
		var count:=0
		var jobs: Dictionary={}
		for j in staff.job_candidates({"role":role,"zone":null}):
			if not staff.task_reserved(j,-1): jobs[staff.job_key(j)]=true
		for w in staff.workers:
			if w.role==role:
				count+=1
				for j in staff.job_candidates(w):
					if not staff.task_reserved(j,-1): jobs[staff.job_key(j)]=true
		row("%s｜人數 %d｜待處理 %d"%[staff.ROLES[role].label,count,jobs.size()])
	for i in staff.workers.size():
		var w: Dictionary=staff.workers[i]
		var spec: Dictionary=staff.ROLES[w.role]
		row("#%d %s｜薪資 %d｜體力 %d｜%s %s｜欠薪 %d"%[w.id,spec.label,spec.wage,roundi(w.energy),park.STAFF_STATES.get(w.state,"待命"),staff.JOB_LABEL.get(w.job.get("kind"),""),w.debt])
		var bar:=HBoxContainer.new()
		listing.add_child(bar)
		button(bar,"定位",staff_action.bind("locate",i))
		button(bar,"解僱",staff_action.bind("fire",i)).disabled=park.cash<w.debt
		button(bar,"急迫優先" if w.priority=="urgent" else "鄰近優先",staff_action.bind("priority",i))
		var choice:=OptionButton.new()
		choice.custom_minimum_size.y=34
		bar.add_child(choice)
		var zones: Array=[null,"starter","public"]
		choice.add_item("全園")
		choice.add_item("原棲地")
		choice.add_item("公共步道")
		for id in park.habitats.regions.size():
			if park.habitats.usable(id):
				zones.append(park.habitats.regions[id].cells[0])
				choice.add_item("棲地 %d"%(id+1))
		var selected_zone:=zones.find(w.zone)
		if selected_zone<0 and w.zone is Vector2i:
			for z in range(3,zones.size()):
				if staff.same_zone(zones[z],w.zone): selected_zone=z; break
		choice.select(selected_zone)
		choice.item_selected.connect(select_staff_zone.bind(i,zones))

func select_staff_zone(n: int,i: int,zones: Array):
	staff_action("zone",i,zones[n])

func alerts() -> Array[String]:
	var out: Array[String]=[]
	for i in park.animals.size():
		var title: String=park.animal_name(i)
		if park.crisis.escaped(i): out.append(title+"｜逃脫")
		if park.crisis.ill(i): out.append(title+("｜受傷" if park.crisis.sick[park.population.records[i].id].get("kind")=="injury" else "｜患病"))
		var eco: Dictionary=park.ecology.report(i)
		if eco.score<65: out.append(title+"｜"+park.ecology.advice(i))
		for reason in eco.advice: out.append(title+"｜混養："+reason)
		if park.welfare_scores(i).min()<40: out.append(title+"｜福利警告")
		if park.hunger[i]<58 and park.food_source(i)==null: out.append(title+"｜缺飼料")
		if park.find_facility(i,"water")==null: out.append(title+"｜缺水槽或故障")
	for c in park.welfare.facilities:
		if not park.staff.serviceable(c): out.append("設備故障｜"+str(c))
		elif park.welfare.facilities[c]=="water" and not park.staff.water_available(c): out.append("缺水｜"+str(c))
	for e in park.crisis.gate_health:
		if park.crisis.condition(e)<75 and park.construction.gates.has(e): out.append("大門維修｜"+str(e))
	for w in park.staff.workers:
		if w.debt>0: out.append("員工欠薪｜#%d"%w.id)
		if w.state=="blocked": out.append("道路不通｜#%d"%w.id)
		if w.state=="tired": out.append("員工體力不足｜#%d"%w.id)
	for role in park.staff.ROLES:
		var capable:=false
		for w in park.staff.workers:
			if w.role==role and w.debt==0: capable=true
		# Role needs are evaluated on actual pending work, not an arbitrary headcount.
		var pending: Array=park.staff.job_candidates({"role":role,"zone":null})
		if pending.size()>0 and (not capable or pending.size()>3*park.staff.workers.filter(func(w):return w.role==role and w.debt==0).size()):
			out.append("人力不足｜"+park.staff.ROLES[role].label)
		if not capable and pending.is_empty():
			if role=="vet" and not park.crisis.sick.is_empty(): out.append("人力不足｜獸醫")
			if role=="cleaner" and not park.staff.litter.is_empty(): out.append("人力不足｜清潔員")
			if role=="mechanic" and not park.crisis.gate_health.values().filter(func(x):return x<75).is_empty(): out.append("人力不足｜維修員")
			if role=="keeper" and park.animals.size()>0: out.append("人力不足｜飼養員")
	if park.economy.upkeep_debt>0: out.append("營運欠款 %d"%park.economy.upkeep_debt)
	return out

func toggle_heat():
	heat_on=not heat_on
	refresh_heat()
	close()

func refresh_heat():
	var current: Dictionary={}
	if heat_on:
		for c in park.guests.occupancy:
			var count: int=park.guests.occupancy[c]
			current[c]=2 if count>=4 else 1 if count>=2 else 0
	if current==heat_snapshot: return
	heat_snapshot=current
	for n in heat.get_children():
		heat.remove_child(n)
		n.queue_free()
	if not heat_on: return
	for c in park.guests.occupancy:
		var count: int=park.guests.occupancy[c]
		var color: String="d76a50" if count>=4 else "e0be58" if count>=2 else "83bd75"
		park.shape(heat,park.construction.cell_world(c)+Vector3.UP*.14,Vector3(1.6,.035,1.6),color)
