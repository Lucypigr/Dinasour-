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
	for i in 4:
		button(bar,["動物","棲地","遊客","警告"][i],choose_tab.bind(i))
	filter_button=button(bar,"全部",cycle_filter)
	button(bar,"熱區",toggle_heat)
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
		1:
			row("原棲地｜清潔 %d｜飼料 %d"%[roundi(park.staff.cleanliness_zone("starter")),park.stock])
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
		2:
			row("遊客 %d｜排隊 %d｜滿意 %d%%"%[park.visitors.size(),park.guests.queue_total(),roundi(park.guests.rating)])
			for c in park.guests.facilities:
				var kind: String=park.guests.facilities[c]
				row("%s %s｜現場 %d／容量 %d"%[park.guests.LABEL[kind],str(c),park.guests.queue_count(c),park.guests.SERVICE_CAPACITY[kind]])
			3:
			for message in alerts(): row(message)
	if listing.get_child_count()==0: row("無資料")

func alerts() -> Array[String]:
	var out: Array[String]=[]
	for i in park.animals.size():
		var title: String=park.animal_name(i)
		if park.crisis.escaped(i): out.append(title+"｜逃脫")
		if park.crisis.ill(i): out.append(title+"｜患病")
		if park.welfare_scores(i).min()<40: out.append(title+"｜福利警告")
		if park.hunger[i]<58 and park.food_source(i)==null: out.append(title+"｜缺飼料")
		if park.find_facility(i,"water")==null: out.append(title+"｜缺水槽或故障")
	for c in park.welfare.facilities:
		if not park.staff.serviceable(c): out.append("設備故障｜"+str(c))
	for w in park.staff.workers:
		if w.debt>0: out.append("員工欠薪｜#%d"%w.id)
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
