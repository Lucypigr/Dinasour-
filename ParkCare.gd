extends RefCounted
## A temporary action in Lin's existing HUD. Re-resolve the animal ID after every change.
var g:Node
var p:Node
var day:RefCounted
var showing:=false
var action:=Button.new()
var command:=Callable()
var uid:=-1
var kind:=""
var target:Variant
var message:=""
var urgent:=false

func _init(guide:Node):
	g=guide
	p=g.park
	day=g.first
	action.hide()
	action.custom_minimum_size.y=44
	action.pressed.connect(func():
		if showing and not day.active() and command.is_valid():
			var request:=command
			command=Callable()
			request.call()
			p.refresh())
	p.park_alert.get_parent().add_child(action)

func top(text:String)->String:
	if day.protected() and text.begins_with("福利"):return "餓了 · 照護" if p.hunger[0]<40 else "照護提醒"
	if not g.mentor.alert.is_empty() and (text=="" or text.begins_with("福利")):return "缺水" if g.mentor.thirsty_uid>=0 else "收支警告"
	if text!="":return text
	for c in p.welfare.facilities:
		if not p.staff.serviceable(c):return "設備故障"
		if p.welfare.facilities[c]=="water" and not p.staff.water_available(c):return "缺水"
	return "收支警告" if p.cash<30 or p.economy.upkeep_debt>0 else "照護"

func open_top():
	if not g.modal.is_empty():return
	if day.active() and g.step==3 and day.patient()>=0 and p.crisis.ill(day.patient()):
		showing=false
		focus_crisis(day.patient())
		return
	if p.crisis.closed():open("escape",p.crisis.escape.id);return
	if not p.crisis.sick.is_empty():
		open("ill",p.crisis.sick.keys()[0]);return
	if p.crisis.storm_left>0:open("storm",null);return
	if p.park_alert.text=="髒污易病":
		open("staff","cleaner","棲地髒污、健康下降，請優先清掃。")
		return
	if not g.mentor.alert.is_empty():
		var animal:int=g.mentor.thirsty_uid
		g.mentor.alert=""
		if animal>=0:open("water",animal)
		else:open("finance",null)
		return
	for i in p.animals.size():
		if p.welfare_scores(i).min()<40:
			open("animal",p.crisis.id_at(i));return
	for c in p.welfare.facilities:
		if not p.staff.serviceable(c) or p.welfare.facilities[c]=="water" and not p.staff.water_available(c):
			open("facility",c);return
	if p.cash<30 or p.economy.upkeep_debt>0:open("finance",null);return
	p.management.open()
	p.management.choose_tab(3)

func close():
	if showing and kind in ["ill","escape"]:
		if g.academy.notice_key=="vet":g.academy.notice_key=""
		if p.crisis.active:p.crisis.close()
	showing=false
	p.refresh()

func focus_crisis(i:int):
	p.ux.open_category("")
	p.crisis.open()
	p.crisis.selected_id=p.crisis.id_at(i)
	p.crisis.focus()
	p.crisis.update()

func focus_point(at:Vector3):
	p.set_view(false)
	p.camera_control.center=at
	p.camera_control.overview_size=11.
	p.camera_control.apply_overview()

func open(key:String,value:Variant,reason:=""):
	if g.modal=="management":p.management.close()
	if not g.modal.is_empty():return
	p.ux.open_category("")
	kind=key
	message=reason
	target=value
	uid=value if key in ["ill","escape","animal","food","water","climate","eco","nursery"] else -1
	var i:int=p.population.index_of(uid)
	if i>=0:
		if key in ["ill","escape"]:focus_crisis(i)
		else:day.center(i)
	elif value is Vector2i:focus_point(p.construction.cell_world(value))
	elif value is Vector3i:focus_point(p.construction.edge_center(value))
	elif key=="worker":
		for w in p.staff.workers:
			if w.id==value:focus_point(w.node.position)
	showing=true
	p.refresh()

func tool(key:String):
	showing=false
	p.ux.open_category(key)

func finance():
	tool("")
	p.finance.open()

func money(cost:int)->Array:
	return ["還差 %d 元，先留點飯錢。"%(cost-p.cash),"經營 → 財務管理，查貸款或等門票。","看財務",finance]

func habitat(c:Vector2i,facility:bool):
	tool("habitat")
	p.select_habitat(p.construction.cell_world(c))
	if p.facility_mode!=facility:p.toggle_facilities()
	focus_point(p.construction.cell_world(c))
	p.refresh()

func water(c:Vector2i):
	habitat(c,true)
	p.refill_water()

func assign(role:String):
	var n:int=day.worker(role)
	if n<0:
		if p.staff.workers.size()>=p.capacity.staff_limit():tool("staff");return
		day.hire(role)
		n=day.worker(role)
	if n>=0:
		p.staff_selected=n
		p.assign_staff(null)
	tool("staff")

func staff_action(role:String,why:String)->Array:
	if role not in p.staff.ROLES:return [why,"查看工作區、欠薪與積壓工作。","查員工",tool.bind("staff")]
	var profile:Dictionary=p.staff.ROLES[role]
	if day.worker(role)<0:
		if p.staff.workers.size()>=p.capacity.staff_limit():return [why,"員工已滿，先調整人力或擴充。","查員工",tool.bind("staff")]
		return [why,"聘%s，每分鐘薪水 %d 元。"%[profile.label,profile.wage],"聘用 −%d"%profile.hire,assign.bind(role),profile.hire]
	return [why,"改派一名%s巡視全園。"%profile.label,"全園支援",assign.bind(role)]

func animal_action(i:int)->Array:
	var name:String=p.animal_name(i)
	var score:Array=p.welfare_scores(i)
	var need:int=score.find(score.min())
	if kind=="climate" or kind=="eco":return [message,"查看棲地與遮蔭，按物種調整。","造景",tool.bind("scenery")]
	if kind=="nursery":return staff_action("keeper",message)
	if p.crisis.ill(i):
		var data:Dictionary=p.crisis.sick[uid]
		var cause:String="受傷" if data.get("kind")=="injury" else "感染，留意同住動物及清潔"
		if data.treatment>0:return [name+"治療中，剩 %d 秒。"%ceili(data.treatment),"繼續時間，等獸醫完成。","繼續",p.set_speed.bind(1)]
		if not p.crisis.clinic:return [name+cause,"缺獸醫中心，請先建院。","建院 −80",p.crisis.build_clinic,80]
		return [name+cause,"診療需 18 秒。現金不足會記欠款。","診療 −18",p.crisis.treat.bind(i)]
	if kind=="ill":return [name+"已無病症。","留意清潔和飲食，避免再次生病。","返回",close]
	var c:Vector2i=p.staff.animal_cell(i)
	if kind=="food" or kind=="animal" and need==0:
		if not p.relocated[i]:
			if p.site<0:
				if p.preview<0:return [name+"餓了，還沒有食槽。","預覽近側食槽。","選食槽",p.choose.bind(0)]
				return ["確認位置才會扣款。","建好還要補料。","建造 −60",p.build,60]
			if p.stock<=0:return [name+"沒飯吃，食槽空了。","補草料，等水豚進食。","補料 −12",p.feed,12]
			return ["草料已備好。","等水豚走到食槽。","觀察",close]
		return [name+"需要"+str(p.FOOD_LABELS.get(p.diet(i),"飼料")),"選棲地補料，檢查食槽是否可達。","去補料",habitat.bind(c,false)]
	if kind=="water" or need in [1,2]:
		var k:String="water" if kind=="water" or need==1 else "rest"
		var label:String="水槽" if k=="water" else "休息區"
		if not p.relocated[i]:return [name+"需要"+("喝水" if k=="water" else "休息"),"原區已有池塘和草床，讓時間繼續。","繼續",p.set_speed.bind(1)]
		var cell:Variant=p.find_facility(i,k,true)
		if cell==null:return [name+"缺少可用的"+label,"點棲地空格，建"+label+"。","設施",habitat.bind(c,true)]
		if not p.staff.serviceable(cell):return staff_action("mechanic",label+"故障，動物無法使用。")
		if k=="water" and not p.staff.water_available(cell):return ["水槽已空，動物會脫水。","直接補滿這座水槽。","補水",water.bind(cell)]
		return [label+"可用，檢查通道。","觀察動物能否抵達。","定位",habitat.bind(cell,true)]
	if p.staff.cleanliness(i)<70:return staff_action("cleaner",name+"的棲地髒亂，健康有風險。")
	return [name+"的"+p.WELFARE_LABELS[need]+"偏低。","對照物種的空間和群居需求。","看百科",g.open_encyclopedia.bind(p.population.records[i].species,i)]

func advice()->Array:
	var i:int=p.population.index_of(uid)
	urgent=kind in ["animal","ill","escape","water","food","facility","gate","finance"]
	if kind=="escape" and p.crisis.closed():
		var e:Dictionary=p.crisis.escape
		if not e.repaired:return ["動物逃出，破門會再造成逃脫。","先修門，再捕捉。缺款記欠款。","修門 −24",p.crisis.repair.bind(e.gate)]
		if e.capture>0:return ["捕捉隊已出動。","保持時間運行。","繼續",p.set_speed.bind(1)]
		return ["門已修好，動物還在外面。","安排捕捉，缺款記欠款。","捕捉 −35",p.crisis.capture]
	if kind=="escape":return ["逃脫已解除。","檢查圍欄和壓力。","返回",close]
	if i>=0:return animal_action(i)
	match kind:
		"facility","equipment":
			if kind=="equipment" or not p.staff.serviceable(target):return staff_action("mechanic","設備故障，維修員需要通路和維修費。")
			if p.welfare.facilities.get(target)=="water" and not p.staff.water_available(target):return ["水槽已空。","補滿水槽，避免缺水。","補水",water.bind(target)]
		"gate":
			if p.crisis.condition(target)<100:return ["門有磨損，可能逃脫。","先修好這扇門。","維修 −24",p.crisis.repair.bind(target),24]
		"staff":return staff_action(target,message)
		"worker":
			if message.contains("欠薪"):return [message,"先補足現金，才會自動付薪。","收支",finance]
			return [message,"查工作區，接通道路或建休息室。","員工",tool.bind("staff")]
		"finance":return ["現金或還款能力不足。","查看支出與貸款，先停擴建。","看財務",finance]
		"storm":return ["暴風雨會磨損大門。","查看門況，優先維修破損處。","查警告",warnings]
	return ["問題已解除或目標已離開。","回園區繼續觀察。","返回",close]

func warnings():
	showing=false
	p.management.open()
	p.management.choose_tab(3)

func render()->String:
	var m:RefCounted=g.mentor
	var a:Array=advice() if showing else m.lesson()
	if showing and a.size()>4 and p.cash<a[4]:
		var purchase:String=a[2].get_slice(" ",0)
		var shortage:int=a[4]-p.cash
		a=money(a[4])
		a[0]=purchase+"還差 %d 元。先停擴建。"%shortage
	var group:int=day.chapter(g.step)
	var happy:bool=not showing and Time.get_ticks_msec()<day.until
	g.assistant_row.show()
	g.assistant_progress.visible=not showing
	g.assistant_progress.max_value=5
	g.assistant_progress.value=group+1
	g.assistant_detail.text="返回" if showing else "詳情"
	g.assistant_section.text=("緊急處理" if urgent else "照護建議") if showing else "林伯 %d/5 · "%(group+1)+day.TITLES[group]
	m.face.react("concern" if showing or g.step==3 and not day.recovered() else "joy" if happy else "calm")
	m.speech.text=a[0]
	command=Callable()
	if showing and not day.active() and a.size()>3:
		action.text=a[2]
		command=a[3]
		action.show()
	else:action.hide()
	if not showing and a.size()==2 and g.step>=5 and g.step<=11:return m.flag_hint(a[1])
	return a[1]
