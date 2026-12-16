extends Node
## Three independent, persistent scenario parks. Timers use simulation time only.
const SCENARIOS={
	"care":{"name":"照護典範","cash":650,"limit":480.0,"goals":[["welfare","全體福利穩定秒數",45],["sight","成功觀賞",12],["staff","在職員工",1]]},
	"visitor":{"name":"人氣園區","cash":850,"limit":720.0,"goals":[["species2","可觀賞物種",2],["service","服務種類",3],["happy","滿意離園人次",15]]},
	"finance":{"name":"精打細算","cash":450,"limit":720.0,"goals":[["profit_days","正營業淨利期數",2],["cash","現金",400],["sight","成功觀賞",20]]}
}
const CAREER=preload("res://ParkCareer.gd")
var career:RefCounted
var story_course:Button
var classic_nodes:Array[Control]=[]
var park:Node
var id:=""
var seconds:=0.0
var stable:=0.0
var sample:=0.0
var status:="running"
var medal:=0
var panel:=PanelContainer.new()
var body:=VBoxContainer.new()
var title:=Label.new()
var detail:=Label.new()
var buttons:Dictionary={}
var exit_button:Button
var hint:=Label.new()

func _init(p:Node):
	park=p
	career=CAREER.new(p,self)

func is_story()->bool:return CAREER.owns(id)

static func path(key:String)->String:
	return "user://pond-challenge-"+key+"-v1.cfg" if SCENARIOS.has(key) else ""

func metrics()->Dictionary:
	var result:Dictionary=park.progress.metrics()
	result.welfare=floori(stable)
	result.cash=park.cash
	result.profit_days=0
	for row in park.economy.history:
		if int(row.get("operating_profit",0))>0:result.profit_days+=1
	return result

func safe_park()->bool:
	return park.progress.good_welfare() and park.economy.upkeep_debt==0 and park.economy.loan.is_empty() and park.staff.workers.all(func(w):return w.debt==0)

func step(dt:float):
	if is_story():career.step(dt);return
	if id.is_empty() or status!="running":return
	var limit:float=SCENARIOS[id].limit
	var delta:=minf(maxf(dt,0),limit-seconds)
	seconds+=delta
	sample+=delta
	if sample>=1.0 or seconds>=limit:
		stable=stable+sample if park.progress.good_welfare() else 0.0
		sample=0.0
		var values:=metrics()
		var achieved:=0
		for goal in SCENARIOS[id].goals:
			if values.get(goal[0],0)>=goal[2]:achieved+=1
		if achieved==3 and safe_park():
			status="won"
			medal=3 if seconds<=limit*0.6 else 2 if seconds<=limit*0.85 else 1
		elif seconds>=limit:
			status="lost"
		if status!="running":park.persist()

func snapshot()->Dictionary:
	if is_story():return career.snapshot()
	return {"id":id,"seconds":seconds,"stable":stable,"status":status,"medal":medal,"sample":sample}

func restore(data:Variant):
	if id.is_empty() or not data is Dictionary or data.get("id")!=id:return
	if is_story():career.restore(data);return
	seconds=clampf(float(data.get("seconds",0)),0,SCENARIOS[id].limit)
	stable=clampf(float(data.get("stable",0)),0,seconds)
	sample=clampf(float(data.get("sample",0)),0,0.999)
	status=data.get("status","running")
	if status not in ["running","won","lost"]:status="running"
	medal=clampi(int(data.get("medal",0)),1,3) if status=="won" else 0

func button(parent:Control,label:String,action:Callable)->Button:
	var b:=Button.new()
	b.text=label
	b.custom_minimum_size.y=48
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func build_ui():
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left=8
	panel.offset_top=8
	panel.offset_right=-8
	panel.offset_bottom=-8
	var col:=VBoxContainer.new()
	panel.add_child(col)
	var head:=HBoxContainer.new()
	col.add_child(head)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	button(head,"返回園區",close)
	var scroll:=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(detail)
	for key in SCENARIOS:
		var scenario:Dictionary=SCENARIOS[key]
		var label:=Label.new()
		var goals:Array[String]=[]
		for goal in scenario.goals:goals.append("%s %d"%[goal[1],goal[2]])
		label.text="%s｜起始資金 %d｜限時 %d 分鐘\n%s"%[scenario.name,scenario.cash,int(scenario.limit/60),"、".join(goals)]
		label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		body.add_child(label)
		buttons[key]=button(body,"",choose.bind(key))
		classic_nodes.append(label);classic_nodes.append(buttons[key])
	hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)
	exit_button=button(body,"回到經營模式",choose.bind(""))
	story_course=button(body,"相關園長學院課程",func():
		var course:String=CAREER.STORIES[id].course
		close();park.guide.open_academy(course))
	story_course.hide()
	panel.hide()

func open():
	if not park.guide.modal.is_empty():return
	park.guide.pause_for_modal()
	park.guide.modal="challenge"
	park.set_speed(0)
	update_panel()
	panel.show()

func close():
	if park.guide.modal!="challenge":return
	panel.hide()
	park.guide.modal=""
	park.guide.resume_from_modal()

func update_panel():
	for node in classic_nodes:node.visible=not is_story()
	story_course.visible=is_story()
	if is_story():
		title.text=CAREER.STORIES[id].name+"｜園長生涯"
		detail.text=career.description()
		hint.text="三階段目標無時限；獎牌不解鎖物種、不發放額外資源。"
		exit_button.visible=true;exit_button.text="返回主選單"
		return
	title.text="挑戰模式"
	detail.text="各挑戰使用獨立園區存檔，無須重置經營或沙盒。完成所有目標且健康、無維護欠款與貸款才通過。"
	if not id.is_empty():
		var values:=metrics()
		var scenario:Dictionary=SCENARIOS[id]
		var rows:Array[String]=[]
		for goal in scenario.goals:rows.append("%s %d / %d"%[goal[1],mini(int(values.get(goal[0],0)),goal[2]),goal[2]])
		var left:=ceili(maxf(0,scenario.limit-seconds))
		var result:="進行中" if status=="running" else "已完成｜%s獎牌"%["","銅","銀","金"][medal] if status=="won" else "時間到｜未完成"
		detail.text="%s｜%s\n剩餘 %d:%02d\n%s\n健康及無欠款：%s"%[scenario.name,result,left/60,left%60,"\n".join(rows),"符合" if safe_park() else "尚未符合"]
	for key in SCENARIOS:
		var b:Button=buttons[key]
		b.disabled=key==id
		b.text="目前挑戰" if key==id else ("到主選單選擇挑戰" if not park.slot_mode.is_empty() else ("繼續挑戰" if FileAccess.file_exists(path(key)) else "開始挑戰"))
	exit_button.visible=not id.is_empty()
	exit_button.text="返回主選單" if not park.slot_mode.is_empty() else "回到經營模式"
	hint.text="獎牌依完成時間：60% 期限內金牌、85% 內銀牌、期限內銅牌。切換模式會儲存目前園區。"

func choose(key:String):
	if is_story():
		if key.is_empty():park.return_home()
		return
	if key==id or (not key.is_empty() and not SCENARIOS.has(key)):return
	if not park.change_challenge(key):
		hint.text="無法儲存目前園區，未切換。"
