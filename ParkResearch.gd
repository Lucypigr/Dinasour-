extends Node
## Fossil and conservation progression shares the simulation clock and population.
const SPECIES=preload("res://ParkSpecies.gd").DATA
const DINOS=preload("res://ParkSpecies.gd").DINOS
const MODERN=["tiger","elephant","rhino","jaguar","hippo","koala"]+preload("res://ParkSpecies.gd").PHASE242
const OLD_LOCKED=["stegosaurus","parasaurolophus","apatosaurus","brachiosaurus","spinosaurus","tiger","elephant"]
const LOCKED=OLD_LOCKED+preload("res://ParkSpecies.gd").NEW_DINOS+preload("res://ParkSpecies.gd").EXTRA_DINOS+["rhino","jaguar","hippo","koala"]+preload("res://ParkSpecies.gd").PHASE242
const LAB_COST=90
const HATCHERY_COST=75
const EXPEDITION_COST=24
const ANALYSIS_COST=18
const MODERN_COST=45
var park: Node
var lab_built:=false
var hatchery_built:=false
var legacy_market:=false
var fossils: Dictionary={}
var dna: Dictionary={}
var researched: Dictionary={}
var job: Dictionary={}
var reputation:=50.0
var conservation:=0
var released:=0
var sample_time:=0.0
var active:=false
var picking:=false
var conservation_mode:=false
var release_index:=0
var key:="triceratops"
var sex:="F"
var target: Variant=null
var status:=""
var panel:=PanelContainer.new()
var display:=Label.new()
var cards: Dictionary={}
var buildings:=Node3D.new()
var building_signs: Dictionary={}

func _ready():
	park.add_child.call_deferred(buildings)

func unlocked(k: String) -> bool:
	return park.sandbox or (legacy_market and k in OLD_LOCKED) or k not in LOCKED or (dna.get(k,0)>=100 if k in DINOS else researched.get(k,false))

func genome(k: String) -> int:
	return 100 if park.sandbox else int(dna.get(k,0))

func charge(cost: int) -> bool:
	if not park.economy.allows("research",cost):return fail("研究預算不足")
	if park.cash<cost:
		return fail("資金不足")
	park.cash-=cost
	park.economy.research_spent+=cost
	return true

func fail(message: String) -> bool:
	status=message
	update()
	return false

func finish(message: String) -> bool:
	status=message
	park.persist()
	update()
	return true

func build(kind: String) -> bool:
	if kind=="lab" and not lab_built:
		if not charge(LAB_COST): return false
		lab_built=true
	elif kind=="hatchery" and lab_built and not hatchery_built:
		if not charge(HATCHERY_COST): return false
		hatchery_built=true
	else:
		return fail("已建造或缺少研究室")
	draw_buildings()
	return finish("設施已建造")

func draw_buildings():
	building_signs.clear()
	for n in buildings.get_children():
		buildings.remove_child(n)
		n.queue_free()
	for pair in [[lab_built,Vector3(9.0,0,0.0),"研究室","4c9398"],[hatchery_built,Vector3(13.3,0,-5.5),"孵化中心","d1a15e"]]:
		if not pair[0]: continue
		var p: Vector3=pair[1]
		park.shape(buildings,p+Vector3(0,.15,0),Vector3(3.1,.3,2.9),"b9b9a7")
		park.shape(buildings,p+Vector3(0,.88,0),Vector3(2.8,1.5,2.6),"dce1d6")
		park.shape(buildings,p+Vector3(0,1.7,0),Vector3(3.1,.25,2.9),pair[3])
		park.shape(buildings,p+Vector3(0,.66,1.31),Vector3(.7,1.1,.06),"344e48")
		for x in [-.93,.93]:
			park.shape(buildings,p+Vector3(x,1.1,1.32),Vector3(.55,.48,.06),"649b9e")
		park.shape(buildings,p+Vector3(0,1.96,0),Vector3(1.3,.25,.9),"344e48")
		var label:=Label3D.new()
		label.text="RESEARCH" if pair[2]=="研究室" else "HATCHERY"
		label.font_size=48
		label.pixel_size=.008
		label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		label.position=p+Vector3(0,2.4,0)
		buildings.add_child(label)
		var lab: bool=pair[2]=="研究室"
		building_signs["lab" if lab else "hatchery"]=label
		park.shape(buildings,p+Vector3(0,.12,1.48),Vector3(1.15,.18,.25),"a0a99d")
		park.shape(buildings,p+Vector3(0,1.48,1.53),Vector3(1.3,.14,.42),pair[3])
		for x in [-1.28,1.28]:
			park.shape(buildings,p+Vector3(x,.91,1.34),Vector3(.12,1.47,.12),"788f89")
		if lab:
			park.shape(buildings,p+Vector3(.96,2.01,-.55),Vector3(.12,.72,.12),"374e50")
			park.shape(buildings,p+Vector3(.96,2.39,-.55),Vector3(.65,.08,.08),"374e50")
		else:
			for x in [-.78,.78]:
				park.shape(buildings,p+Vector3(x,1.96,-.35),Vector3(.54,.39,.65),"e7ce99",true)

func update_building_signs():
	if building_signs.has("lab"):
		building_signs.lab.text="RESEARCH" if job.is_empty() else "RESEARCH  %ds" % ceili(job.remaining)
	if building_signs.has("hatchery"):
		building_signs.hatchery.text="HATCHERY"

func start(kind: String,k: String) -> bool:
	if not lab_built: return fail("請先建研究室")
	if not job.is_empty(): return fail("另一項研究正在進行")
	var cost:=0
	var duration:=0.0
	match kind:
		"expedition":
			if k not in DINOS or genome(k)>=100: return fail("此物種不需探勘")
			cost=EXPEDITION_COST
			duration=18.0
		"analysis":
			if k not in DINOS or genome(k)>=100 or fossils.get(k,0)<1: return fail("需要尚未完成 DNA 的化石")
			cost=ANALYSIS_COST
			duration=12.0
		"modern":
			if k not in MODERN or researched.get(k,false) or reputation<55 or park.sandbox: return fail("現生研究需聲望 55")
			cost=MODERN_COST
			duration=30.0
		_: return false
	if not charge(cost): return false
	if kind=="analysis": fossils[k]-=1
	job={"kind":kind,"key":k,"remaining":duration}
	return finish("已開始，依模擬時間進行")

func hatch_cost(k: String) -> int:
	return maxi(20,roundi(SPECIES[k].price*.4))

func destination() -> int:
	return -1 if target==null else park.habitats.region_at(target)

func hatch(k: String,gender: String,cell: Variant) -> bool:
	if k not in DINOS or gender not in ["F","M"] or not hatchery_built or genome(k)<100:
		return fail("需要孵化中心與完整 DNA")
	var id: int=park.habitats.region_at(cell) if cell is Vector2i else -1
	if not park.habitats.usable(id): return fail("請先選擇封閉新棲地")
	var reason: String=park.market.rejection(k,id)
	if not reason.is_empty(): return fail(reason)
	if park.population.pending_count()>=park.population.MAX_ANIMALS: return fail("已達動物上限")
	if not charge(hatch_cost(k)): return false
	var uid: int=park.population.next_id
	park.population.next_id+=1
	var child: Dictionary=park.population.founder(uid,"%s %d"%[SPECIES[k].name,uid],gender,0.0,park.population.rng.randf(),k)
	var egg: Dictionary={"child":child,"remaining":SPECIES[k].incubation,"position":park.cell_slot(uid,cell),"relocated":true}
	park.population.eggs.append(egg)
	park.population.draw_egg(egg)
	return finish("蛋已送至棲地，等待孵化")

func welfare_mean(i: int) -> float:
	var values: Array=park.welfare_scores(i)
	var total:=0.0
	for v in values: total+=v
	return total/maxi(1,values.size())

func release_reason(i: int) -> String:
	if i<0 or i>=park.population.records.size(): return "沒有動物"
	var r: Dictionary=park.population.records[i]
	if park.crisis.ill(i) or park.crisis.escaped(i): return "須先處理患病或逃脫"
	if r.species in DINOS: return "史前物種不可野放"
	if r.parents.is_empty(): return "須為園內繁殖個體"
	if park.population.stage(r)!="成年" or not r.pregnancy.is_empty(): return "須為非懷孕成年"
	if park.welfare.overall(park.welfare_scores(i))<75 or park.welfare.individuals[i].health<75: return "福利及健康須達 75"
	return ""

func release(i: int) -> bool:
	var reason:=release_reason(i)
	if not reason.is_empty(): return fail(reason)
	var name_: String=park.population.records[i].name
	park.population.record_evidence(park.population.records[i],"released")
	park.population.archive(park.population.records[i],"野放")
	park.population.records.remove_at(i)
	park.population.prune_history()
	conservation+=5
	released+=1
	release_index=clampi(release_index,0,maxi(0,park.population.records.size()-1))
	park.remove_individual(i)
	park.population.last_event=name_+" 保育野放"
	return finish("已野放，獲得 5 保育點")

func rank() -> int:
	return 1+int(reputation>=40)+int(reputation>=55)+int(reputation>=70)+int(reputation>=85)

func step(dt: float):
	update_building_signs()
	if not job.is_empty():
		job.remaining-=dt
		if job.remaining<=0:
			var k: String=job.key
			match job.kind:
				"expedition": fossils[k]=mini(9,int(fossils.get(k,0))+2)
				"analysis": dna[k]=mini(100,int(dna.get(k,0))+35)
				"modern": researched[k]=true
			job={}
			status=SPECIES[k].name+" 研究工作完成"
			park.persist()
			if active: update()
			elif park.market.active: park.market.update()
	sample_time+=dt
	if sample_time>=20.0:
		sample_time=fmod(sample_time,20.0)
		var total:=0.0
		var diversity: Dictionary={}
		for i in park.animals.size():
			total+=welfare_mean(i)
			diversity[park.population.records[i].species]=true
		var score: float=park.guests.rating*.5+total/maxi(1,park.animals.size())*.35+minf(15,diversity.size()*5.0)+minf(20,float(conservation))
		reputation=lerpf(reputation,clampf(score,0,100),.2)
		if active: update()

func snapshot() -> Dictionary:
	return {"lab":lab_built,"hatchery":hatchery_built,"legacy":legacy_market,"fossils":fossils.duplicate(),"dna":dna.duplicate(),"modern":researched.duplicate(),"job":job.duplicate(),"reputation":reputation,"conservation":conservation,"released":released,"time":sample_time}

func restore(data: Variant):
	if not data is Dictionary:
		legacy_market=true
		return
	lab_built=data.get("lab",false)==true
	hatchery_built=lab_built and data.get("hatchery",false)==true
	legacy_market=data.get("legacy",false)==true
	for k in DINOS:
		for pair in [["fossils",fossils,9],["dna",dna,100]]:
			var source: Variant=data.get(pair[0],{})
			if source is Dictionary and source.get(k) is int: pair[1][k]=clampi(source[k],0,pair[2])
	for k in MODERN:
		var source: Variant=data.get("modern",{})
		if source is Dictionary: researched[k]=source.get(k,false)==true
	var j: Variant=data.get("job",{})
	if lab_built and j is Dictionary and not j.is_empty() and j.get("kind") in ["expedition","analysis","modern"] and ((j.kind=="modern" and j.get("key") in MODERN) or (j.kind!="modern" and j.get("key") in DINOS)) and (j.get("remaining") is float or j.get("remaining") is int) and is_finite(j.remaining):
		job={"kind":j.kind,"key":j.key,"remaining":clampf(j.remaining,.01,30)}
	reputation=clampf(float(data.get("reputation",50)),0,100)
	conservation=maxi(0,int(data.get("conservation",0)))
	released=maxi(0,int(data.get("released",0)))
	sample_time=clampf(float(data.get("time",0)),0,19.99)
	draw_buildings()

var responsive_grid:GridContainer
func build_ui():
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left=-320
	panel.offset_right=320
	panel.offset_top=-115
	panel.offset_bottom=75
	var layout:=VBoxContainer.new()
	var content_scroll:=ScrollContainer.new()
	content_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(content_scroll)
	content_scroll.add_child(layout)
	layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var title:=Label.new()
	title.text="自然保育與古生物研究中心"
	title.add_theme_color_override("font_color",Color("e8d0a2"))
	layout.add_child(title)
	var grid:=GridContainer.new()
	responsive_grid=grid
	grid.columns=5
	layout.add_child(grid)
	for k in DINOS+MODERN:
		var b:=Button.new()
		b.custom_minimum_size=Vector2(98,44)
		b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		b.pressed.connect(select_species.bind(k))
		grid.add_child(b)
		cards[k]=b
	display.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	display.custom_minimum_size.y=54
	layout.add_child(display)
	panel.hide()

func open():
	active=true
	picking=false
	conservation_mode=false
	park.selected=-1
	park.set_view(false)
	panel.show()
	update()

func close():
	active=false
	panel.hide()
	park.construction_view.highlight_habitat([])
	park.info="研究中心｜探勘、解鎖與保育"
	park.draw_buttons()
	park.refresh()

func select_species(k: String):
	key=k
	status=""
	update()

func choose_home():
	picking=true
	panel.hide()
	status="點選封閉新棲地"
	update()

func tap(p: Vector3):
	if not picking: return
	var c: Vector2i=park.construction.cell(p)
	var id: int=park.habitats.region_at(c)
	if not park.habitats.usable(id):
		fail("此處不是可入住棲地")
		return
	target=c
	picking=false
	park.construction_view.highlight_habitat(park.habitats.regions[id].cells)
	panel.show()
	status=""
	update()

func flip_sex():
	sex="M" if sex=="F" else "F"
	update()

func toggle_conservation():
	conservation_mode=not conservation_mode
	picking=false
	panel.visible=not conservation_mode
	status=""
	update()

func cycle(delta: int):
	release_index=posmod(release_index+delta,maxi(1,park.animals.size()))
	status=""
	update()

func details() -> String:
	var title: String="聲望 %.0f｜園區 %d 級｜保育 %d 點｜野放 %d 隻"%[reputation,rank(),conservation,released]
	if conservation_mode:
		var i:=release_index
		if i>=park.animals.size(): return title+"｜沒有動物"
		var reason:=release_reason(i)
		return title+"\n%s｜福利 %.0f｜%s"%( [park.animal_name(i),welfare_mean(i),status if not status.is_empty() else ("可以野放" if reason.is_empty() else reason)])
	if picking: return title+"｜"+status
	return title+"｜"+status

func refresh_display():
	if not active: return
	for k in cards:
		cards[k].text="%s %s"%[SPECIES[k].name,("%d%%"%genome(k)) if k in DINOS else ("開放" if unlocked(k) else "鎖定")]
		cards[k].disabled=k==key
	var work: String="待命" if job.is_empty() else "%s %s %d 秒"%[SPECIES[job.key].name,{"expedition":"探勘","analysis":"解析","modern":"研究"}[job.kind],ceili(job.remaining)]
	var home: String="未選棲地" if destination()<0 else "棲地 %d"%(destination()+1)
	display.text="%s｜%s｜%s\n%s｜%s"%[SPECIES[key].name,("化石 %d｜DNA %d%%"%[fossils.get(key,0),genome(key)]) if key in DINOS else ("市場已開放" if unlocked(key) else "聲望 55 後可研究"),work,"孵化中心已建" if hatchery_built else "尚未建孵化中心",home]

func update():
	if not active: return
	refresh_display()
	park.draw_buttons()
	park.refresh()

func buttons():
	if conservation_mode:
		park.button("上一隻",cycle.bind(-1))
		park.button("下一隻",cycle.bind(1))
		park.button("野放",release.bind(release_index))
		park.button("研究",toggle_conservation)
		park.button("返回",close)
		return
	if picking:
		park.button("取消",open)
		park.button("返回",close)
		return
	if not lab_built:
		park.button("研究室 −90",build.bind("lab"))
	elif key in DINOS:
		park.button("探勘 −24",start.bind("expedition",key)).disabled=not job.is_empty() or genome(key)>=100
		park.button("解析 −18",start.bind("analysis",key)).disabled=not job.is_empty() or genome(key)>=100 or fossils.get(key,0)<1
		if not hatchery_built:
			park.button("孵化中心 −75",build.bind("hatchery"))
		else:
			park.button("雌性" if sex=="F" else "雄性",flip_sex)
			park.button("選棲地",choose_home)
			park.button("孵化 −%d"%hatch_cost(key),hatch.bind(key,sex,target)).disabled=genome(key)<100 or destination()<0
	else:
		park.button("物種研究 −45",start.bind("modern",key)).disabled=not job.is_empty() or reputation<55 or researched.get(key,false) or park.sandbox
	park.button("保育",toggle_conservation)
	park.button("經營模式" if park.sandbox else "沙盒模式",park.switch_mode)
	park.button("返回",close)

func adapt(extent:Vector2):
	if responsive_grid==null:return
	responsive_grid.columns=2 if extent.x<450 else 3 if extent.x<650 else 5
	panel.offset_left=-minf(320,extent.x/2-5)
	panel.offset_right=minf(320,extent.x/2-5)
	panel.offset_top=-minf(210 if extent.x<650 else 115,extent.y/2-5)
	panel.offset_bottom=minf(170 if extent.x<650 else 75,extent.y/2-5)

func fit_between(top:float,bottom:float):
	if responsive_grid==null:return
	var mid:float=park.get_viewport().get_visible_rect().size.y/2
	panel.offset_top=top-mid
	panel.offset_bottom=maxf(top+64,bottom)-mid
