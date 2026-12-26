extends RefCounted
## The companion only routes player input. ParkTutorial owns all evidence.
const LIN=preload("res://ParkLin.gd")
const WHY=[
	"我是林伯。先找水豚吧，牠們可不會看地圖！",
	"食槽有固定位置，水豚餓了才找得到飯。",
	"食槽空著，水豚只能聞聞盤子啦。",
	"吃飽還不夠。看看牠渴不渴、累不累。",
	"赤狐是肉食動物，和水豚分開住才安心。",
	"先把路接通，遊客和員工才走得到新家。",
	"圍欄要連成一圈，少一段狐狸就溜走啦。",
	"沒有門，飼養員只能隔著圍欄乾瞪眼。",
	"有飯、有水、有地方打盹，才像個家。",
	"狐狸愛吃肉。記得看水槽，池水不能代替飲水。",
	"樹能遮陽，躲藏處能讓動物安心。",
	"先選好住處再買，別讓狐狸去找水豚串門子。",
	"飼養員得有備料室，也得有地方歇腳。",
	"別急，看看狐狸和員工有沒有真的用上設施。",
	"遊客看得到狐狸才開心，觀景台也要留好視線。",
	"好日子要過得久，福利穩定才算照顧得好。",
	"有收入也要付薪水。手裡有餘錢，再談擴建。"]
const RESULT=[
	"找得到方向了！","食槽就位了。","瞧，水豚吃到了！","看懂福利了。","知道赤狐習性了。",
	"步道接通了。","圍欄合起來了！","員工有門可走了。","家當齊了！","肉和水都備好了。",
	"有遮蔭也有玩具了。","赤狐住進來了！","飼養員有責任區了。","狐狸吃喝休息，員工也到位了。",
	"有遊客看到狐狸了！","穩穩過了三十秒。","帳本也看懂了！"]
var g:Node
var p:Node
var t:RefCounted
var face:Control
var portrait:Control
var route:Button
var speech:Label
var feedback:=""
var until:=0
var alert:=""
var thirsty_uid:=-1
var alert_until:=0
var last_check:=-1.
var job:=Callable()
var pressed_label:=""

func _init(guide:Node):
	g=guide
	p=g.park
	t=g.tutorial

func build():
	face=LIN.new()
	g.assistant_row.add_child(face)
	var stack:=VBoxContainer.new()
	stack.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	stack.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	stack.add_theme_constant_override("separation",1)
	g.assistant_row.add_child(stack)
	var title:=HBoxContainer.new()
	stack.add_child(title)
	title.add_child(g.assistant_section)
	title.add_child(g.assistant_progress)
	g.assistant_progress.custom_minimum_size.x=36
	speech=Label.new()
	speech.add_theme_font_size_override("font_size",14)
	speech.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	speech.max_lines_visible=2
	stack.add_child(speech)
	route=g.make_button(g.assistant_row,"定位",perform,60)
	route.button_down.connect(func():pressed_label=route.text)
	route.resized.connect(g.update_guidance,CONNECT_DEFERRED)
	route.add_theme_font_size_override("font_size",14)
	route.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	g.assistant_detail.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	g.assistant_detail.custom_minimum_size.y=44
	g.assistant_row.move_child(g.assistant_detail,-1)
	portrait=LIN.new()
	portrait.custom_minimum_size=Vector2(94,104)

func perform():
	if g.modal.is_empty() and job.is_valid() and (pressed_label.is_empty() or pressed_label==route.text):
		var action:=job
		job=Callable()
		action.call()
		p.refresh()

func finished(previous:int):
	feedback=RESULT[previous] if t.status=="completed" or t.ordinal(t.step)>t.ordinal(previous) else "先修好這裡，再往下走。"
	until=Time.get_ticks_msec()+2700

func check_needs():
	if not t.contextual_enabled:
		alert=""
		return
	if not g.modal.is_empty() or not g.academy.primary().is_empty():return
	if Time.get_ticks_msec()>alert_until:alert=""
	if not alert.is_empty() or last_check>=0 and p.elapsed-last_check<3.:return
	last_check=p.elapsed
	var reason:=""
	if p.cash<30 and not t.contexts.has("lin_budget"):
		reason="lin_budget"
		thirsty_uid=-1
		alert="錢快見底了。先停擴建，查收支，留錢買飼料。"
	elif not t.contexts.has("lin_water"):
		for i in p.welfare.individuals.size():
			if p.welfare.individuals[i].water<30:
				reason="lin_water"
				thirsty_uid=p.crisis.id_at(i)
				alert="動物渴了。棲地 → 設施 → 點水槽補水，檢查門是否可達。" if p.relocated[i] else "水豚渴了。看看通往池邊的路有沒有被擋住。"
				break
	if reason!="":
		alert_until=Time.get_ticks_msec()+12000
		g.context(reason,alert)
		t.context_message=""

func present(course:String)->String:
	var now:=Time.get_ticks_msec()
	job=Callable()
	if not course.is_empty():
		face.react("concern" if course=="vet" else "calm")
		speech.text=g.hint()
		route.visible=course=="vet" and g.academy.notice_key=="vet"
		if course=="vet" and g.academy.notice_key=="vet":set_action("看病患",resolve_alert.bind(true))
		return ""
	if not t.contextual_enabled or now>=alert_until:alert=""
	if alert!="":
		face.react("concern")
		speech.text=alert
		g.assistant_section.text="林伯 · 園區提醒"
		g.assistant_row.show()
		set_action("找動物" if thirsty_uid>=0 else "查收支",resolve_alert.bind(false))
		return alert
	if g.step<0 or not g.main_relevant():
		route.hide()
		return ""
	var a:=prompt()
	var repair:String=g.recovery("")
	if not t.planned and t.ordinal(g.step)>=t.ordinal(5):repair=g.hint()
	if a.size()>4 and p.cash<a[4]:
		repair="還差 %d 元。等門票收入，先別擴建。"%(a[4]-p.cash)
		a=[a[0],"可先暫停教學，查看收支。"]
	var happy:=now<until and repair.is_empty()
	face.react("concern" if not repair.is_empty() else "joy" if happy else "calm")
	speech.text=repair if not repair.is_empty() else a[0]
	var title:String=feedback if happy else "林伯 · %d/5  "%(t.chapter_index(g.step)+1)+t.TITLES[g.step]
	g.assistant_section.text=title
	route.visible=a.size()>2
	if a.size()>2:set_action(a[2],a[3])
	return a[1]

func set_action(label:String,action:Callable):
	if not route.visible or route.text!=label:g.call_deferred("update_guidance")
	route.text=label
	job=action
	route.show()

func resolve_alert(vet:bool):
	if g.academy.notice_key=="vet":g.academy.notice_key=""
	alert=""
	if vet:g.care.open_top()
	elif thirsty_uid>=0:g.care.open("water",thirsty_uid)
	else:g.care.open("finance",null)

func focus():
	if g.step==3:
		p.selected=-1
		p.set_view(false)
		p.camera_control.center=g.expected_points()[0]
		p.camera_control.overview_size=10.
		p.camera_control.apply_overview()
	else:g.locate()

func open_tool(key:String):
	if p.watching:p.set_view(false)
	p.selected=-1
	p.ux.open_category(key)
	if g.step in [5,6,7,8,9,10,12]:focus()

func build_mode(mode:String):
	p.select_build_mode(mode)
	focus()

func prop(key:String):
	var art:Node=p.habitat_art
	art.category=1 if key=="log" else 2
	art.page=0
	art.select_prop(key)
	focus()

func prepare_fox():
	open_tool("")
	p.market.open()
	p.market.select_species("fox")

func pick_home():
	p.market.choose_home()
	focus()

func fox_book():
	open_tool("")
	g.open_encyclopedia("fox")

func accounts():
	open_tool("")
	p.show_book()

func manage():
	if p.account:p.show_book()
	p.management.open()

func prompt()->Array:
	var s:int=g.step
	var why:String=WHY[s]
	var tip:String=g.instruction()
	match s:
		0:
			if not t.camera_bits&1:return [why,"在草地上滑一下，移動視野。"]
			if not t.camera_bits&2:return ["遠看找路，近看找動物。","兩指在草地上張開或捏合。"]
			if not t.camera_bits&4:return ["換個方向，就看得到樹後面了。","兩指在草地上轉動，或點旋轉箭頭。","旋轉",p.rotate_camera]
			return ["迷路就回到全園。","點地圖圖示，找回整座園區。","全園",p.fit_park]
		1:
			if p.preview<0:return [why,"選近側食槽，先看位置。","近側",p.choose.bind(0)]
			return ["看清位置和價格再付錢。","確認食槽，花費 60 元。","建造 −60",p.build,60]
		2:
			if p.stock<=0:return [why,"補一批飼料，花費 12 元。","補料 −12",p.feed,12]
			return ["看牠走到食槽，吃進肚子才算數。",tip,"加速",p.set_speed.bind(3)]
		3:return [why,"點水豚，查看個體福利。","找水豚",focus]
		4:return [why,"翻開百科，看看赤狐的飲食。","看赤狐",fox_book]
		5,6,7:
			if p.build_mode.is_empty():
				if s==5 and p.watching and p.selected>=0 and p.selected<p.animals.size():
					var scores:Array=p.welfare_scores(p.selected)
					why="福利 %d%%，水分 %d，體力 %d。點「個體」細看。"%[roundi(p.welfare.overall(scores)),roundi(scores[1]),roundi(scores[2])]
				return [why,"先接路，員工和遊客才走得到。","建造",open_tool.bind("build")]
			var mode:String=["path","fence","gate"][s-5]
			if p.build_mode!=mode:return [why,tip,["步道","圍欄","大門"][s-5],build_mode.bind(mode)]
			if (p.build_end_selected or mode=="gate") and not p.build_plan.is_empty():
				if not p.build_plan.get("valid",false):return [why,"取消預覽，重新選位置。","重選",p.cancel_construction]
				var price:int=p.build_plan.price
				if p.cash<price:return ["錢不夠了，先等門票收入。","可取消預覽，不會扣款。","取消",p.cancel_construction]
				return [why,"核對預覽後再付款。","確認 −"+str(price),p.apply_construction]
			return [why,tip,"定位",focus]
		8:
			if not p.habitat_mode:return [why,"打開棲地，點選新家的地格。","棲地",open_tool.bind("habitat")]
			if not t.in_home(p.habitat_target):return [why,tip,"定位",focus]
			if not p.facility_mode:return [why,tip,"設施",p.toggle_facilities]
			var k:String="food" if t.facility("food")==null else "water" if t.facility("water")==null else "rest"
			var title:String={"food":"食槽","water":"水槽","rest":"休息區"}[k]
			why={"food":"大食槽能存放狐狸的肉。","water":"水槽才有飲用水，水景可不算喔。","rest":"找個安靜角落，讓狐狸睡好覺。"}[k]
			if not p.facility_valid(k):return [why,"點亮起的空格，放"+title+"。","定位",focus]
			return [why,tip,title+" −"+str(p.facility_cost(k)),p.place_facility.bind(k),p.facility_cost(k)]
		9:
			if not p.habitat_mode:return [why,tip,"棲地",open_tool.bind("habitat")]
			if p.habitat_meat.get(t.facility("food"),0)<=0:
				if p.facility_mode:return [why,"回到棲地補肉。","返回",p.toggle_facilities]
				if not t.in_home(p.habitat_target):return [why,tip,"定位",focus]
				return [why,tip,"補肉 −18",p.feed_habitat.bind("meat"),18]
			if not p.facility_mode:return [why,tip,"設施",p.toggle_facilities]
			if p.habitat_target==t.facility("water"):return [why,tip,"補水",p.refill_water]
		10:
			if not p.habitat_art.active:return [why,"進入造景，挑一棵樹。","造景",open_tool.bind("scenery")]
			var k:String="tree" if not t.deco("tree") else "shelter" if not t.deco("shelter") else "log"
			var art:Node=p.habitat_art
			var title:String=art.ITEMS[k][0]
			if k=="log":why="氣味木能讓狐狸動動鼻子，解解悶。"
			if art.pending!=k:return [why,"選"+title+"，再挑位置。",title,prop.bind(k)]
			if not t.in_home(art.target) or not art.free_cell(art.target):return [why,"點亮起的空位，預覽"+title+"。","定位",focus]
			return [why,tip,"放置 −"+str(art.ITEMS[k][1]),art.confirm_prop,art.ITEMS[k][1]]
		11:
			if not p.market.active:return [why,"到市場查看赤狐。","市場",prepare_fox]
			if p.market.species!="fox":return [why,tip,"赤狐",p.market.select_species.bind("fox")]
			if p.market.picking:return [why,tip,"定位",focus]
			if not t.in_home(p.market.target):return [why,tip,"選棲地",pick_home]
			return [why,tip,"購買 −50",p.market.buy,50]
		12:
			if not p.staff_mode:return [why,"進入員工，安排照護。","員工",open_tool.bind("staff")]
			if not p.staff.workers.any(func(w):return w.role=="keeper"):return ["再勤快的狐狸也不會自己補肉。",tip,"聘僱 −30",p.hire_staff,30]
			if not p.staff.prep_built:return [why,tip,"備料 −45",p.build_staff_room.bind("prep"),45]
			if not p.staff.rest_built:return ["累壞了就沒人送飯囉。",tip,"休息 −30",p.build_staff_room.bind("rest"),30]
			if p.staff.workers[p.staff_selected].role!="keeper":return [why,tip,"切換",p.cycle_staff]
			return [why,tip,"定位",focus]
		13,14,15:
			if s==13 and t.seen:why="遊客看見狐狸啦！觀景台前得留好視線。"
			if s==15:tip=t.micro_progress(15)+"，維持在 70% 以上。"
			if p.staff_mode:return [why,"回園區看看照護成果。","返回",p.exit_staff]
			if p.stock<=1 and p.cash>=12:return ["狐狸有人照顧，水豚的飯也別忘了。","補水豚飼料，花費 12 元。","補料 −12",p.feed,12]
			if p.clock.speed<3:return [why,tip,"加速",p.set_speed.bind(3)]
			return [why,tip,"定位",focus]
		16:
			if not t.ledger_viewed:
				if not p.account:return [why,"打開帳本，看看錢去哪了。","帳本",accounts]
				return [why,tip,"報表",p.cycle_report]
			var d:Dictionary=p.economy.daily()
			why="今日營運收入 %d，支出 %d，淨利 %d。"%[d.operating_income,d.operating_expense,d.operating_profit]
			return [why,"進管理，查看棲地或遊客。","管理",manage]
	return [why,tip,"定位",focus]
