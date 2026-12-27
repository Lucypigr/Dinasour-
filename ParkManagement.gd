extends Node
var park: Node
var panel := PanelContainer.new()
var listing := VBoxContainer.new()
var filter := 0
var tab := 0
var filters := ["全部","恐龍","動物","低福利","患病","幼年"]
var filter_button: Button
const JOURNAL=preload("res://ParkTheme.gd")
const CATALOG=preload("res://ParkSpecies.gd")
const TABS=["動物","棲地","遊客","警告","員工","繁殖","族群","保育","氣候"]
var pages:=GridContainer.new()
var shortcuts:=HFlowContainer.new()
var tools_button:Button
var back_button:Button
var scroll:=ScrollContainer.new()
var heading:=Label.new()
var heat := Node3D.new()
var heat_on := false
var heat_mode:=0
var heat_snapshot: Dictionary = {}
var breed_species:="capybara"
var family_uid:=-1
var conservation_species:="capybara"
var pop_status:=""
var logistics_zone:Variant=null
var logistics_diet:="plant"
var logistics_status:=""
const SPECIES=preload("res://ParkSpecies.gd").DATA

func _init(p: Node):
	park=p

func button(parent: Control, title: String, action: Callable) -> Button:
	var b:=Button.new()
	b.text=title
	if parent==listing:
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.alignment=HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_disabled_color",Color("b5c9bf"))
	b.custom_minimum_size=Vector2(44,44)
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
	heading.text="園區管理"
	heading.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	heading.add_theme_color_override("font_color",Color("f3d39a"))
	heading.add_theme_font_size_override("font_size",20)
	bar.add_child(heading)
	filter_button=button(bar,"全部",cycle_filter)
	tools_button=button(bar,"工具",toggle_shortcuts)
	tools_button.icon=park.ux.icon("settings")
	tools_button.add_theme_constant_override("icon_max_width",17)
	back_button=button(bar,"返回",close)
	col.add_child(shortcuts)
	shortcuts.hide()
	button(shortcuts,"熱區",toggle_heat)
	button(shortcuts,"交通運輸",func():close();park.transport.open())
	button(shortcuts,"區域",func():close();park.expansion.open())
	button(shortcuts,"百科",open_catalog)
	button(shortcuts,"園長學院",func():close();park.guide.open_academy())
	col.add_child(pages)
	for i in TABS.size():
		var item:=button(pages,TABS[i],choose_tab.bind(i))
		item.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		item.toggle_mode=true
		item.add_theme_stylebox_override("normal",JOURNAL.surface("163734","00000000",10,4,4))
		item.add_theme_color_override("font_pressed_color",Color("ffe4a0"))
		item.add_theme_stylebox_override("pressed",JOURNAL.style("325950","deb871"))
		item.add_theme_stylebox_override("hover_pressed",JOURNAL.style("325950","deb871"))
	pages.columns=3
	panel.resized.connect(fit)
	panel.theme_changed.connect(fit)
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone=10
	listing.add_theme_constant_override("separation",9)
	col.add_child(scroll)
	scroll.add_child(listing)
	listing.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	panel.hide()

func fit():
	if not panel.is_inside_tree():return
	var width:=panel.size.x-18.
	var large:bool=park.ui.theme.default_font_size>=20
	pages.columns=9 if width>=(610 if large else 545) else 3
	for i in TABS.size():
		var item:Button=pages.get_child(i)
		if width/pages.columns>=(91 if large else 81):
			item.icon=park.ux.icon(["animal","ledger_habitat","ledger_guests","alert","staff","ledger_family","ledger_population","ledger_conserve","ledger_climate"][i])
			item.add_theme_constant_override("icon_max_width",17)
		else:item.icon=null
	heading.text="園區管理" if width>=325 else "管理"

func toggle_shortcuts():
	shortcuts.visible=not shortcuts.visible
	pages.visible=not shortcuts.visible
	tools_button.text="分頁" if shortcuts.visible else "工具"

func open():
	if not park.guide.modal.is_empty(): return
	park.guide.pause_for_modal()
	park.guide.modal="management"
	park.set_speed(0)
	if shortcuts.visible:toggle_shortcuts()
	panel.show()
	fit()
	rebuild()

func close():
	if park.guide.modal!="management": return
	panel.hide()
	park.guide.modal=""
	park.guide.resume_from_modal()

func open_catalog():
	close()
	park.guide.open_encyclopedia()

func choose_tab(i: int,learning:=true):
	if park.guide.step==16 and i in [1,2]: park.guide.tutorial.management_viewed=true
	if i==7: park.guide.context("conservation","保育：真實繁殖、族群多樣及野放里程碑可領一次獎勵。")
	if i==5:park.guide.context("birth","繁殖：選擇物種查看血統。")
	if i==4:park.guide.context("logistics","後勤：選擇區域查看補給站。")
	if shortcuts.visible:toggle_shortcuts()
	tab=i
	scroll.scroll_vertical=0
	rebuild()
	if learning and park.guide.modal=="management":
		if i==4:park.guide.learning_event("staff","管理：員工工作量")
		if i==2:park.guide.learning_event("crowd","管理：遊客需求與道路")
		if i==8:park.guide.learning_event("climate","管理：查看氣候與三日預報")
		park.guide.update_guidance()

func cycle_filter():
	scroll.scroll_vertical=0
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
	label.add_theme_color_override("font_color",Color("d3e2d8"))
	listing.add_child(label)

func animal_card(i:int,key:String,score:int,state:String):
	var card:=PanelContainer.new()
	var skin:=JOURNAL.style("1b3939","40615a",10)
	skin.content_margin_left=10
	skin.content_margin_right=10
	skin.content_margin_top=8
	skin.content_margin_bottom=9
	card.add_theme_stylebox_override("panel",skin)
	listing.add_child(card)
	var stack:=VBoxContainer.new()
	card.add_child(stack)
	var header:=HBoxContainer.new()
	stack.add_child(header)
	var open_animal:=button(header,park.animal_name(i),locate.bind(i))
	open_animal.icon=CATALOG.thumbnail(key)
	open_animal.expand_icon=true
	open_animal.add_theme_constant_override("icon_max_width",44)
	open_animal.custom_minimum_size.y=52
	open_animal.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	open_animal.alignment=HORIZONTAL_ALIGNMENT_LEFT
	open_animal.clip_text=true
	open_animal.name="LocateAnimal"+str(i)
	open_animal.tooltip_text="定位 "+park.animal_name(i)
	var welfare:=Label.new()
	welfare.text="福利 %d%%"%score
	var tint:=Color("93d9b0" if score>=70 else "f6ce80" if score>=40 else "ff9e88")
	welfare.add_theme_color_override("font_color",tint)
	header.add_child(welfare)
	var meter:=ProgressBar.new()
	meter.show_percentage=false
	meter.value=score
	meter.custom_minimum_size.y=5
	meter.add_theme_stylebox_override("background",JOURNAL.style("0d2729","0d2729",2))
	meter.add_theme_stylebox_override("fill",JOURNAL.style(tint.to_html(false),tint.to_html(false),2))
	stack.add_child(meter)
	for line in [park.population.description(i),"目前"+state+"　"+park.ecology.advice(i)]:
		var detail:=Label.new()
		detail.text=line
		detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		detail.add_theme_color_override("font_color",Color("d3e2d8"))
		stack.add_child(detail)

func rebuild():
	for n in listing.get_children():
		listing.remove_child(n)
		n.queue_free()
	for i in pages.get_child_count():pages.get_child(i).set_pressed_no_signal(i==tab)
	filter_button.visible=tab==0
	filter_button.text=filters[filter]+" ↻"
	match tab:
		0:
			for i in park.animals.size():
				if not animal_matches(i): continue
				var r: Dictionary=park.population.records[i]
				var score: int=roundi(park.welfare.overall(park.welfare_scores(i)))
				var state: String="逃脫" if park.crisis.escaped(i) else "患病" if park.crisis.ill(i) else park.actions[i]
				animal_card(i,r.species,score,state)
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
					food+=int(park.habitat_food.get(c,0))+int(park.habitat_meat.get(c,0))+int(park.habitat_eucalyptus.get(c,0))
					for supply in park.specialist_food.values():food+=int(supply.get(c,0))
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
			guest_page()
		3:
			for message in alerts():
				var item:Array=alert_targets[message]
				button(listing,message+"  ›",park.guide.care.open.bind(item[0],item[1],message))
		4: staff_page()
		5: breeding_page()
		6: population_page()
		7: conservation_page()
		8: climate_page()
	if listing.get_child_count()==0: row("沒有符合篩選條件的動物" if tab==0 else "目前沒有警告" if tab==3 else "無資料")

func climate_page():
	var c=park.climate
	row(c.summary())
	if c.readonly():row("劇情／挑戰固定使用原版氣候，保留原獎牌平衡。");return
	button(listing,"停用動態氣候" if c.enabled else "啟用動態氣候",func():c.set_enabled(not c.enabled);park.persist();rebuild())
	if not c.enabled and c.schedule.is_empty():
		row("每季 %d 財務日"%c.days_per_season)
		button(listing,"增加季節長度",func():c.set_season_length(c.days_per_season+1);park.persist();rebuild())
		button(listing,"縮短季節長度",func():c.set_season_length(c.days_per_season-1);park.persist();rebuild())
	for f in c.forecast():row("預報 第%d日 %s季｜%s｜約 %.0f%% 全天"%[f.day,c.SEASONS[c.season(f.day)],c.NAMES[f.kind],f.duration*100])
	row("每日氣候設備營運 %d（已含於維護）"%c.cost_rate())
	row("氣溫圖：藍色＝偏冷，綠色＝溫和，紅色＝偏熱（物種適應區間不同）")
	button(listing,"棲地氣溫熱區",func():select_heat(4))
	button(listing,"氣候設備建造",func():close();park.ux.open_category("scenery");park.habitat_art.category=13;park.habitat_art.page=0;park.habitat_art.refresh_target();park.habitat_art.update())
	button(listing,"天氣粒子：開" if c.effects else "天氣粒子：關",func():c.effects=not c.effects;park.persist();rebuild())
	for cell in c.conditions:row(c.details(cell))
	for i in park.animals.size():
		var cell:Vector2i=park.construction.cell(park.animals[i].position)
		var e:Dictionary=c.local(cell)
		var pr:Dictionary=c.profiles[park.population.records[i].species]
		row("%s｜%.1f°C｜適應 %.0f–%.0f°C｜RH %.0f%%"%[park.animal_name(i),e.temperature,pr.low,pr.high,pr.humidity])

func guest_page():
	var g:Node=park.guests
	var stats:Dictionary=g.statistics()
	var fb:Dictionary=g.feedback()
	row("遊客 %d｜排隊 %d｜滿意 %d%%｜垃圾 %d 處"%[park.visitors.size(),g.queue_total(),roundi(g.rating),park.staff.litter.size()])
	row("園區五星評價 %.1f／5｜聲望 %d｜吸引 %d%%"%[g.stars(),roundi(park.research.reputation),roundi(g.attraction)])
	for i in 6:
		var line:=HBoxContainer.new()
		listing.add_child(line)
		var label:=Label.new()
		label.text=g.EXP.SCORE_NAMES[i]
		label.custom_minimum_size.x=160
		line.add_child(label)
		var bar:=ProgressBar.new()
		bar.max_value=100
		bar.value=g.scores[i]
		bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		line.add_child(bar)
	var types:Array[String]=[]
	for i in 6:types.append("%s %d%%"%[g.EXP.TYPES[i],roundi(100.0*stats.types[i]/maxi(1,park.visitors.size()))])
	row("遊客類型｜"+"／".join(types))
	row("近期離園 %d 人｜平均停留 %.1f 秒｜平均消費 %.1f 元"%[stats.sample,stats.age,stats.spend] if stats.sample>0 else "尚無新版離園體驗紀錄")
	var popular:Array=g.species_visits.keys()
	popular.sort_custom(func(a,b):return g.species_visits[a]>g.species_visits[b])
	if not popular.is_empty():row("熱門物種｜"+"／".join(popular.slice(0,3).map(func(k):return SPECIES[k].name+" "+str(g.species_visits[k]))))
	var points:Array=g.point_visits.keys()
	points.sort_custom(func(a,b):return g.point_visits[a]>g.point_visits[b])
	if not points.is_empty():row("熱門觀景點｜"+"／".join(points.slice(0,3).map(func(c):return str(c)+" "+str(g.point_visits[c]))))
	var overlays:=HFlowContainer.new()
	listing.add_child(overlays)
	for i in 4:button(overlays,["道路熱區","觀景品質","服務壅塞","動物福利"][i],select_heat.bind(i))
	row("設施使用｜目前占用／容量，累計服務及平均等待")
	for c in g.facilities:
		var kind:String=g.facilities[c]
		if kind=="bin":row("垃圾桶 %s｜%d/6"%[str(c),park.staff.bin_load.get(c,0)]);continue
		var ss:Dictionary=g.service_stats.get(c,{"visits":0,"attempts":0,"wait":0.0})
		row("%s %s｜現場 %d／容量 %d｜使用率 %d%%｜完成 %d｜等待 %.1f 秒"%[g.LABEL[kind],str(c),g.queue_count(c),g.SERVICE_CAPACITY[kind],mini(100,roundi(100.0*g.queue_count(c)/g.SERVICE_CAPACITY[kind])),ss.visits,ss.wait/maxi(1,ss.attempts)])
		if kind=="education":
			row(g.lesson_text(c)+"｜"+("活動開放" if g.lesson_available(c) else "等待下一場"))
			var picker:=OptionButton.new()
			picker.custom_minimum_size.y=44
			for k in SPECIES:picker.add_item(SPECIES[k].name)
			picker.select(SPECIES.keys().find(g.education.get(c,"capybara")))
			picker.item_selected.connect(func(i):g.set_education(c,SPECIES.keys()[i]);park.persist();rebuild())
			listing.add_child(picker)
	row("導覽牌設定｜先從造景放置導覽牌，須鄰接連通步道")
	for c in park.habitat_art.items:
		if park.habitat_art.items[c]!="sign" or g.access(c).is_empty():continue
		row("導覽牌 "+str(c))
		var targets:Dictionary=g.guide_options()
		var picker:=OptionButton.new()
		picker.custom_minimum_size.y=44
		picker.add_item("未設定")
		for k in targets:picker.add_item(targets[k])
		picker.select(targets.keys().find(g.directions.get(c,""))+1)
		picker.item_selected.connect(func(i):
			if i==0:g.directions.erase(c);g.refresh_guide_labels()
			else:g.set_direction(c,targets.keys()[i-1])
			park.persist())
		listing.add_child(picker)
	row("遊客評論｜近 %d 人｜好評 %d%%"%[fb.sample,roundi(100.0*fb.happy/maxi(1,fb.sample))])
	var issues:Dictionary={"food":"增設餐飲或降低價格","drink":"增加飲水服務","toilet":"增設廁所","bench":"增設休憩區","queue":"增加服務容量、疏通步道","view":"改善圍欄透明度及視線"}
	var ranked:Array=stats.reasons.keys()
	ranked.sort_custom(func(a,b):return stats.reasons[a]>stats.reasons[b])
	for k in ranked:row("改善建議｜%s（%d 人）"%[issues[k],stats.reasons[k]])
	if ranked.is_empty():row("改善建議｜目前未有足夠不滿紀錄")
	for r in g.reports:
		row("%s｜%s｜%d 分｜%s"%[g.EXP.TYPES[r.type],g.review_category(r),r.rating,r.get("comment",g.comment(r))])

func select_heat(mode:int):
	heat_mode=mode
	heat_on=true
	heat_snapshot={}
	refresh_heat()
	close()

func species_picker(key: String,action: Callable):
	var select:=OptionButton.new()
	select.custom_minimum_size.y=44
	for k in SPECIES: select.add_item(SPECIES[k].name)
	select.select(SPECIES.keys().find(key))
	select.item_selected.connect(func(i): action.call(SPECIES.keys()[i]))
	listing.add_child(select)

func choose_breed_species(key: String):
	breed_species=key
	family_uid=-1
	pop_status=""
	rebuild()
	if park.guide.modal=="management" and tab==5:park.guide.learning_event("birth","繁殖："+SPECIES[key].name)

func view_family(uid: int):
	family_uid=uid
	pop_status=""
	rebuild()
	if park.guide.modal=="management" and tab==5:park.guide.learning_event("birth","個體血統 "+str(uid))

func gene_bars(r: Dictionary):
	var labels:=["體型","活力","生育","抗病","適應"]
	for n in labels.size():
		var line:=HBoxContainer.new()
		listing.add_child(line)
		var label:=Label.new()
		label.custom_minimum_size.x=96
		label.text="%s %d"%[labels[n],roundi(float(r.genes.get(park.population.GENE_KEYS[n],.5))*100)]
		line.add_child(label)
		var bar:=ProgressBar.new()
		bar.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		bar.show_percentage=false
		bar.value=float(r.genes.get(park.population.GENE_KEYS[n],.5))*100
		bar.custom_minimum_size.y=12
		line.add_child(bar)

func family_members(title: String,ids: Array):
	row(title+"："+("血統未知或無紀錄" if ids.is_empty() else "%d 位"%ids.size()))
	for uid in ids:
		var r: Dictionary=park.population.lookup(uid)
		if r.is_empty(): row("#%d 血統未知"%uid)
		else:
			var b:=button(listing,"%s #%d｜%s"%[r.name,uid,r.get("status","園內")],view_family.bind(uid))
			b.tooltip_text=park.population.member_text(uid)

func toggle_breeding(uid: int):
	var r: Dictionary=park.population.lookup(uid)
	if park.population.set_breeding(uid,not r.get("breeding",true)): park.persist()
	rebuild()

func prefer_pair(uid: int,other: int):
	pop_status="優先配對已設定" if park.population.set_preferred(uid,other) else "配對不符血統或性別要求"
	park.persist()
	rebuild()

func breeding_page():
	var pop: RefCounted=park.population
	species_picker(breed_species,choose_breed_species)
	var st: Dictionary=pop.stats(breed_species)
	row("可繁殖 %d｜懷孕或待產 %d｜蛋 %d｜幼獸 %d"%[st.eligible,st.pregnant,st.eggs,st["幼年"]])
	var ids: Array=[]
	var picker:=OptionButton.new()
	picker.custom_minimum_size.y=44
	listing.add_child(picker)
	for r in pop.records+pop.history.values():
		if r.species==breed_species:
			ids.append(r.id)
			picker.add_item("%s #%d｜%s"%[r.name,r.id,r.get("status","園內")])
	# stable ID selection includes archived family, not a stale array index.
	if ids.is_empty(): row("尚無此物種紀錄"); picker.hide()
	else:
		if family_uid not in ids: family_uid=ids[0]
		picker.select(ids.find(family_uid))
		picker.item_selected.connect(func(n): view_family(ids[n]))
		var r: Dictionary=pop.lookup(family_uid)
		var i: int=pop.index_of(family_uid)
		row("%s #%d｜%s｜%s 世代"%[r.name,r.id,"雌性" if r.sex=="F" else "雄性",str(r.get("generation",0)) if r.get("generation",0)>0 else "創始／祖先未知"])
		gene_bars(r)
		if i>=0:
			row(pop.description(i)+"｜"+("可繁殖" if pop.breed_reason(i).is_empty() else pop.breed_reason(i)))
			if pop.dependency(i)>0:
				row("幼獸依附 %d%%｜健康 %.0f｜%s"%[roundi(pop.dependency(i)*100),park.welfare.individuals[i].health,"需飼養員育幼" if pop.needs_keeper(i) else "已有親代或照護"])
			button(listing,"停用繁殖" if r.get("breeding",true) else "啟用繁殖",toggle_breeding.bind(r.id))
			var preference: int=r.get("preferred",-1)
			row("優先配對："+("自動" if preference<0 else pop.member_text(preference)))
			button(listing,"取消優先配對",prefer_pair.bind(r.id,-1))
			for j in pop.records.size():
				var other: Dictionary=pop.records[j]
				if other.species!=r.species or other.sex==r.sex: continue
				var reason: String=pop.pair_reason(i,j)
				row("%s #%d｜%s｜%s"%[other.name,other.id,"近親" if pop.related(r,other) else "未發現共同祖先",reason if not reason.is_empty() else "可配對"])
				row(pop.gene_text(other.genes))
				button(listing,"指定 "+other.name,prefer_pair.bind(r.id,other.id)).disabled=pop.related(r,other)
			if not pop_status.is_empty(): row(pop_status)
		var family: Dictionary=pop.family(family_uid)
		family_members("父母",family.parents)
		family_members("祖父母",family.grandparents)
		family_members("子女",family.children)
	for egg in pop.eggs:
		if egg.child.species==breed_species: row("蛋 #%d｜孵化剩餘 %.0f 秒"%[egg.child.id,maxf(0,egg.remaining)])

func population_page():
	var pop: RefCounted=park.population
	row("園內及預留 %d / %d｜多樣性為遊戲血統與基因分散程度指標"%[pop.pending_count(),park.capacity.animal_limit()])
	for key in SPECIES:
		var st: Dictionary=pop.stats(key)
		if st.count==0 and st.eggs==0: continue
		row("%s %d｜雄 %d 雌 %d｜幼 %d 成 %d 老 %d"%[SPECIES[key].name,st.count,st.M,st.F,st["幼年"],st["成年"],st["老年"]])
		row("繁殖中 %d｜蛋 %d｜可繁殖 %d｜多樣性 %d%%｜近親配對 %d/%d"%[st.pregnant,st.eggs,st.eligible,roundi(st.diversity),st.risk,st.pairs])
		var p: Dictionary=preload("res://ParkSpecies.gd").ecology(key)
		if st.count<int(p.ideal): row("族群不足：合適棲地引進不同血統")
		if st.count>int(p.max_group): row("族群過多：擴建棲地或停止繁殖")
		if st.risk>0 or (st.count>=2 and st.diversity<65): row("建議引進新血統、調整配對")
		if st.F==0 or st.M==0: row("缺少可配對性別")
		for i in pop.records.size():
			if pop.records[i].species==key and not pop.room(i):
				row("空間不足：增加棲地面積")
				break
		button(listing,"管理 "+SPECIES[key].name+" 血統",go_breed.bind(key))

func go_breed(key: String):
	breed_species=key
	family_uid=-1
	choose_tab(5)

func choose_conservation(key: String):
	conservation_species=key
	rebuild()
	if park.guide.modal=="management" and tab==7:park.guide.learning_event("conservation","保育計畫："+SPECIES[key].name)

func claim_plan(key: String,task: int):
	if park.population.claim(key,task): park.persist()
	rebuild()

func conservation_page():
	var pop: RefCounted=park.population
	species_picker(conservation_species,choose_conservation)
	var key:=conservation_species
	var dino: bool=key in park.research.DINOS
	row("保育 %d 點｜聲望 %.0f｜%s"%[park.research.conservation,park.research.reputation,"虛構史前保育計畫" if dino else "現生物種保育計畫"])
	var labels:=["園內繁殖出生","培育健康下一代","遺傳多樣族群（3 隻、雙性別、65%，維持30秒）","健康成年史前族群" if dino else "完成合格園內繁殖個體野放","完成物種計畫"]
	row("多樣族群維持 %.0f / 30 秒"%float(pop.diversity_time.get(key,0)))
	var status: Array=pop.conservation_status(key)
	var all_claimed:=true
	for task in 4:
		if not pop.claimed.has(key+":"+str(task)): all_claimed=false
	status.append(all_claimed)
	for task in 5:
		var done: bool=pop.claimed.has(key+":"+str(task))
		var btn:=button(listing,labels[task]+"｜"+("已領取" if done else "領取 %d 點"%(3 if task<4 else 5) if status[task] else "未達成"),claim_plan.bind(key,task))
		btn.disabled=done or not status[task]
	if not dino:
		for i in pop.records.size():
			if pop.records[i].species==key:
				var reason: String=park.research.release_reason(i)
				row(park.animal_name(i)+"｜"+("符合野放" if reason.is_empty() else reason))
				button(listing,"野放 "+park.animal_name(i),release_from_plan.bind(pop.records[i].id)).disabled=not reason.is_empty()

func release_from_plan(uid: int):
	park.research.release(park.population.index_of(uid))
	rebuild()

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
		"assist":
			var worker:Dictionary=staff.workers[index]
			worker.assist=not worker.get("assist",false)
			staff.release(worker)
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

func logistics_zones()->Array:
	var zones:Array=[null,"starter","public"]
	for id in park.habitats.regions.size():
		if park.habitats.usable(id):zones.append(park.habitats.regions[id].entries[0])
	for x in ceili(park.construction.SIZES[park.construction.size_index]/26.0):
		for z in ceili(park.construction.SIZES[park.construction.size_index]/26.0):
			zones.append(Vector3i(x,z,1))
	return zones

func logistics_zone_name(zone:Variant)->String:
	if zone==null:return "全園共享"
	if zone is String and zone=="starter":return "原棲地"
	if zone is String and zone=="public":return "公共步道"
	if zone is Vector3i:return park.capacity.zone_name(Vector2i(zone.x,zone.y))
	if zone is Vector2i:return "棲地 %d"%(park.habitats.region_at(zone)+1)
	return "全園共享"

func logistics_build(kind:String):
	var l:RefCounted=park.staff.logistics
	var site:Variant=l.find_site(logistics_zone)
	if site==null:park.info="選定區域沒有可達的空地。"
	elif l.build(kind,site,logistics_zone):park.info="已付費建造 "+str(l.SPEC[kind].label)+" "+str(site)
	else:park.info="無法建造：檢查預算、路線及站點上限。"
	logistics_status=park.info
	park.refresh();rebuild()

func select_logistics_zone(n:int,zones:Array):
	if n<0 or n>=zones.size():return
	logistics_zone=zones[n];rebuild()
	if park.guide.modal=="management" and tab==4:park.guide.learning_event("logistics","後勤工作區："+logistics_zone_name(logistics_zone))

func assign_logistics_zone(n:int,c:Vector2i,zones:Array):
	park.staff.logistics.assign(c,zones[n]);park.persist();rebuild()

func choose_logistics_diet(n:int,diets:Array):
	logistics_diet=diets[n];rebuild()

func restock_logistics(c:Vector2i):
	var count:int=park.staff.logistics.restock(c,logistics_diet,3)
	park.info="已付費補貨 %d 包"%count;logistics_status=park.info;park.persist();park.refresh();rebuild()

func remove_logistics(c:Vector2i):
	if park.staff.logistics.remove(c):park.info="已拆除，無退款。"
	else:park.info="站點仍有庫存或員工使用。"
	logistics_status=park.info;park.refresh();rebuild()

func station_section():
	var l:RefCounted=park.staff.logistics
	row("區域後勤｜站點須在可達步道旁；施工、補貨及每日維護計費")
	var zones:=logistics_zones()
	var picker:=OptionButton.new();picker.custom_minimum_size.y=44;listing.add_child(picker)
	for zone in zones:picker.add_item(logistics_zone_name(zone))
	picker.select(maxi(0,zones.find(logistics_zone)));picker.item_selected.connect(select_logistics_zone.bind(zones))
	var candidate:Variant=l.find_site(logistics_zone)
	row("建議可達空地："+str(candidate) if candidate!=null else "所選區域沒有可建空地。")
	if not logistics_status.is_empty():row(logistics_status)
	var builds:=HFlowContainer.new();listing.add_child(builds)
	for kind in l.SPEC:
		var spec:Dictionary=l.SPEC[kind]
		button(builds,"%s −%d"%[spec.label,spec.cost],logistics_build.bind(kind)).disabled=park.cash<spec.cost or candidate==null
	var diets:Array=park.FOOD_LABELS.keys()
	var diet_picker:=OptionButton.new();diet_picker.custom_minimum_size.y=44;listing.add_child(diet_picker)
	for diet in diets:diet_picker.add_item(park.FOOD_LABELS[diet])
	diet_picker.select(maxi(0,diets.find(logistics_diet)));diet_picker.item_selected.connect(choose_logistics_diet.bind(diets))
	for c in l.sites:
		var site:Dictionary=l.sites[c]
		var spec:Dictionary=l.SPEC[site.kind]
		var details:="｜維護 %d/日"%spec.upkeep
		if site.kind=="prep":details+="｜庫存 "+str(site.stock)
		row(spec.label+" "+str(c)+details)
		var bar:=HFlowContainer.new();listing.add_child(bar)
		var selector:=OptionButton.new();selector.custom_minimum_size.y=44;bar.add_child(selector)
		for zone in zones:selector.add_item(logistics_zone_name(zone))
		selector.select(maxi(0,zones.find(site.zone)));selector.item_selected.connect(assign_logistics_zone.bind(c,zones))
		if site.kind=="prep":button(bar,"購買3包 −%d"%(park.feed_cost(logistics_diet)*3),restock_logistics.bind(c)).disabled=park.cash<park.feed_cost(logistics_diet)
		button(bar,"拆除（無退款）",remove_logistics.bind(c)).disabled=not site.stock.is_empty()

func staff_page():
	var staff: Node=park.staff
	row("員工 %d/%d｜薪資每 60 秒｜點選工作區域與優先順序"%[staff.workers.size(),park.capacity.staff_limit()])
	var rooms:=HFlowContainer.new()
	listing.add_child(rooms)
	button(rooms,"備料室 −45",staff_action.bind("room",-1,"prep")).disabled=staff.prep_built or park.cash<staff.PREP_COST
	button(rooms,"休息室 −30",staff_action.bind("room",-1,"rest")).disabled=staff.rest_built or park.cash<staff.REST_COST
	button(rooms,"獸醫中心 −80",staff_action.bind("clinic",-1)).disabled=park.crisis.clinic or park.cash<park.crisis.CLINIC_COST
	station_section()
	var hires:=HFlowContainer.new()
	listing.add_child(hires)
	for role in staff.ROLES:
		var spec: Dictionary=staff.ROLES[role]
		button(hires,"%s −%d"%[spec.label,spec.hire],staff_action.bind("hire",-1,role)).disabled=staff.workers.size()>=park.capacity.staff_limit() or park.cash<spec.hire
	var load_report:Dictionary=staff.workload()
	row("補給待辦 %d｜累計完成 %d｜改派 %d"%[load_report.shortages,load_report.completed.values().reduce(func(a,b):return a+b,0),load_report.preemptions])
	for role in staff.ROLES:
		var work:Dictionary=load_report.roles[role]
		row("%s｜%d 人｜執行 %d｜待處理 %d｜積壓 %d｜缺人 %d"%[staff.ROLES[role].label,work.staff,work.active,work.pending,work.overdue,work.uncovered])
	for i in staff.workers.size():
		var w: Dictionary=staff.workers[i]
		var spec: Dictionary=staff.ROLES[w.role]
		row("#%d %s｜薪資 %d｜體力 %d｜%s %s｜欠薪 %d"%[w.id,spec.label,spec.wage,roundi(w.energy),park.STAFF_STATES.get(w.state,"待命"),staff.JOB_LABEL.get(w.job.get("kind"),""),w.debt])
		if not w.get("cargo",{}).is_empty():row("已付費攜帶 "+str(w.cargo)+"｜須配送或入庫後才能解僱")
		var bar:=HFlowContainer.new()
		listing.add_child(bar)
		button(bar,"定位",staff_action.bind("locate",i))
		button(bar,"解僱",staff_action.bind("fire",i)).disabled=park.cash<w.debt or not w.get("cargo",{}).is_empty()
		button(bar,"跨區支援開" if w.get("assist",false) else "跨區支援關",staff_action.bind("assist",i))
		button(bar,"急迫優先" if w.priority=="urgent" else "鄰近優先",staff_action.bind("priority",i))
		var choice:=OptionButton.new()
		choice.custom_minimum_size.y=44
		bar.add_child(choice)
		var zones: Array=[null,"starter","public"]
		choice.add_item("全園")
		choice.add_item("原棲地")
		choice.add_item("公共步道")
		for id in park.habitats.regions.size():
			if park.habitats.usable(id):
				zones.append(park.habitats.regions[id].cells[0])
				choice.add_item("棲地 %d"%(id+1))
		for x in ceili(park.construction.SIZES[park.construction.size_index]/26.0):
			for z in ceili(park.construction.SIZES[park.construction.size_index]/26.0):
				zones.append(Vector3i(x,z,1))
				choice.add_item(park.capacity.zone_name(Vector2i(x,z)))
		var selected_zone:=zones.find(w.zone)
		if selected_zone<0 and w.zone is Vector2i:
			for z in range(3,zones.size()):
				if zones[z] is Vector2i and staff.same_zone(zones[z],w.zone): selected_zone=z; break
		choice.select(selected_zone)
		choice.item_selected.connect(select_staff_zone.bind(i,zones))

func select_staff_zone(n: int,i: int,zones: Array):
	staff_action("zone",i,zones[n])

var alert_targets:Dictionary={}
func add_alert(out:Array[String],kind:String,key:Variant,text:String):
	var label:=text
	if alert_targets.has(label):label+=" #"+str(key)
	out.append(label)
	alert_targets[label]=[kind,key]

func alerts() -> Array[String]:
	var out: Array[String]=[]
	alert_targets.clear()
	if park.climate.active():
		for c in park.climate.conditions:
			if park.climate.service_target(c):add_alert(out,"equipment",c,"氣候設備維修｜"+str(c))
		for i in park.animals.size():
			if park.climate.animal(i).score<65:add_alert(out,"climate",park.crisis.id_at(i),park.animal_name(i)+"｜氣候不適，建議設置冷暖設備或遮蔽")
	for i in park.animals.size():
		var title: String=park.animal_name(i)
		if park.crisis.escaped(i): add_alert(out,"escape",park.crisis.id_at(i),title+"｜逃脫")
		if park.crisis.ill(i): add_alert(out,"ill",park.crisis.id_at(i),title+("｜受傷" if park.crisis.sick[park.population.records[i].id].get("kind")=="injury" else "｜患病"))
		var eco: Dictionary=park.ecology.report(i)
		if eco.score<65: add_alert(out,"eco",park.crisis.id_at(i),title+"｜"+park.ecology.advice(i))
		for reason in eco.advice: add_alert(out,"eco",park.crisis.id_at(i),title+"｜混養："+reason)
		if park.welfare_scores(i).min()<40: add_alert(out,"animal",park.crisis.id_at(i),title+"｜福利警告")
		if park.population.needs_keeper(i): add_alert(out,"nursery",park.crisis.id_at(i),title+"｜幼獸需要飼養員育幼")
		if park.hunger[i]<58 and park.food_source(i)==null: add_alert(out,"food",park.crisis.id_at(i),title+"｜缺飼料")
		if park.find_facility(i,"water")==null: add_alert(out,"water",park.crisis.id_at(i),title+"｜缺水槽或故障")
	for c in park.welfare.facilities:
		if not park.staff.serviceable(c): add_alert(out,"facility",c,"設備故障｜"+str(c))
		elif park.welfare.facilities[c]=="water" and not park.staff.water_available(c): add_alert(out,"facility",c,"缺水｜"+str(c))
	for e in park.crisis.gate_health:
		if park.crisis.condition(e)<75 and park.construction.gates.has(e): add_alert(out,"gate",e,"大門維修｜"+str(e))
	for w in park.staff.workers:
		if w.debt>0: add_alert(out,"worker",w.id,"員工欠薪｜#%d"%w.id)
		if w.state=="blocked": add_alert(out,"worker",w.id,"道路不通｜#%d"%w.id)
		if w.state=="tired": add_alert(out,"worker",w.id,"員工體力不足｜#%d"%w.id)
	var work:Dictionary=park.staff.workload()
	if work.shortages>0:
		var note:="查看派工管理"
		for i in park.animals.size():
			if park.crisis.escaped(i):continue
			if not park.relocated[i] and park.site>=0 and park.stock<=park.staff.starter_threshold():
				note="原區・"+park.staff.feed_note(i)
				break
			if park.relocated[i]:
				var id:int=park.habitats.region_at(park.staff.animal_cell(i))
				var supply:Dictionary=park.staff.habitat_supply(id,park.feed_kind(i))
				if supply.total<=supply.threshold:
					note="棲地 %d・"%(id+1)+park.staff.feed_note(i)
					break
		add_alert(out,"staff","keeper","補給不足｜%d 項待服務｜"%work.shortages+note)
	for role in work.roles:
		var r:Dictionary=work.roles[role]
		if r.uncovered>0 or r.pending>3*r.staff:add_alert(out,"staff",role,"人力不足｜"+park.staff.ROLES[role].label)
		if r.overdue>0:add_alert(out,"staff",role,"工作積壓｜%s %d 項"%[park.staff.ROLES[role].label,r.overdue])
	if not park.crisis.sick.is_empty() and not park.crisis.clinic and not park.staff.logistics.has_kind("clinic"):add_alert(out,"ill",park.crisis.sick.keys()[0],"缺少獸醫中心")
	if park.economy.upkeep_debt>0: add_alert(out,"finance",null,"營運欠款 %d"%park.economy.upkeep_debt)
	if park.economy.arrears()>0:add_alert(out,"finance",null,"貸款逾期 %d"%park.economy.arrears())
	if park.economy.health()>=2:add_alert(out,"finance",null,"財務警告｜請查看財務管理")
	return out

func toggle_heat():
	heat_on=not heat_on
	refresh_heat()
	close()

func refresh_heat():
	var current:Dictionary={}
	if heat_on:
		match heat_mode:
			0:
				for c in park.guests.occupancy:
					var count:int=park.guests.occupancy[c]
					current[c]=2 if count>=4 else 1 if count>=2 else 0
			1:
				for c in park.guests.quality_by_cell:
					var q:float=park.guests.quality_by_cell[c]
					current[c]=0 if q>=65 else 1 if q>=35 else 2
			2:
				for c in park.guests.facilities:
					var k:String=park.guests.facilities[c]
					if not park.guests.SERVICE_CAPACITY.has(k):continue
					var ratio:float=float(park.guests.queue_count(c))/park.guests.SERVICE_CAPACITY[k]
					for n in park.guests.access(c): current[n]=maxi(current.get(n,0),2 if ratio>1 else 1 if ratio>=.5 else 0)
			3:
				var totals:Dictionary={}
				for i in park.animals.size():
					if park.crisis.escaped(i):continue
					var id:int=park.habitats.region_at(park.construction.cell(park.animals[i].position))
					var row:Vector2=totals.get(id,Vector2.ZERO)
					row.x+=park.welfare.overall(park.welfare_scores(i));row.y+=1;totals[id]=row
				for id in totals:
					var ratio:float=totals[id].x/maxf(1,totals[id].y)
					var category:=0 if ratio>=65 else 1 if ratio>=40 else 2
					if id>=0:
						for c in park.habitats.regions[id].cells:current[c]=category
					else:
						for x in range(-3,3):
							for z in range(-2,1):current[Vector2i(x,z)]=category
			4:
				for id in park.habitats.regions.size():
					if not park.habitats.usable(id):continue
					for c in park.habitats.regions[id].cells:
						var t:float=park.climate.local(c).temperature
						current[c]=0 if t<12 else 2 if t>28 else 1
				for x in range(-3,3):
					for z in range(-2,1):
						var c:=Vector2i(x,z);var t:float=park.climate.local(c).temperature
						current[c]=0 if t<12 else 2 if t>28 else 1
	if current==heat_snapshot:return
	heat_snapshot=current
	for n in heat.get_children():
		heat.remove_child(n)
		n.queue_free()
	if not heat_on:return
	var bins:=[[],[],[]]
	for c in current:
		bins[current[c]].append(park.construction_view.transform_at(park.construction.grounded(park.construction.cell_world(c))+Vector3.UP*.14,Vector3(1.6,.035,1.6)))
	for i in 3:
		if bins[i].is_empty():continue
		var batch:MultiMeshInstance3D=park.construction_view.batch(Color((["6bb2e0","83bd75","d76a50"] if heat_mode==4 else ["83bd75","e0be58","d76a50"])[i]))
		batch.reparent(heat)
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		park.construction_view.update_group(batch,bins[i])
