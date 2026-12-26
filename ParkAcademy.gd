extends Node
## Optional, read-only learning state. Actions open existing screens; never
## purchase, place, grant funds or change simulation rules on the player's behalf.
# id: [group, title, icon, why, instruction, objective, FAQ]
const GROUPS=["全部","日常照護","經營管理","研究與保育","專業場館","進階建造"]
const COURSES={
	"transport":["進階建造","園區交通與觀光管理","build","車站需接上可達道路，票價與維護費影響營運。","建造→交通運輸，建造路線、啟用、搭載乘客，再查看帳目。","完成付費施工並安全送達首位乘客，查看路線帳目。","觀光船只走真實航道；故障或天候停止接客。"],
	"free_build":["進階建造","自由建造與藍圖","build","高架路網獨立於地面；裝飾元件不等於營運設施。","開啟自由建造，選擇一項合法施工並預覽。","實際預覽合法的道路、藍圖或元件。","確認前不收費；施工後可在暫停且未使用時撤銷。"],
	"climate":["經營管理","氣候管理","scenery","季節、預報、冷暖設備與遮蔽影響福利及成本。","管理→氣候，檢查三日預報或造景→氣候設備查看地格。","實際開啟氣候管理或選取氣候地格。","新園教學後自動啟用；原劇情維持原設定。"],
	"staff":["日常照護","員工與派工","staff","飼養、清潔、維修、獸醫各有工作。","管理→員工，查看目前工作量。","開啟員工管理分頁。","沒有員工？先查看成本與空缺，不必立即聘僱。"],
	"logistics":["日常照護","區域後勤","staff","區域站能縮短來回路程，補給與維護仍需付費。","管理→員工→區域後勤，選一個工作區。","選擇後勤工作區，查看其設定。","原園區設施仍能使用；新站不是免費飼料。"],
	"welfare":["日常照護","動物福利","animal","七項需求、環境、健康和安全共同決定福利。","點選一隻動物，檢查福利面板。","實際選取個體並顯示福利。","有食槽仍缺食？檢查食性、庫存與通路。"],
	"vet":["日常照護","獸醫與疾病","alert","病患需及時診療；逃脫先修門再捕捉。","進入危機，點下一隻查看個體疾病與大門。","切換危機畫面內的動物並查看狀態。","沒有病患也能查看，不必故意讓動物生病。"],
	"crowd":["經營管理","遊客需求與道路","guest","觀景、飲食、休息與排隊影響滿意度。","管理→遊客，查看需求、評價及路網。","開啟遊客管理分頁。","服務不足時先看道路可達性及容量。"],
	"finance":["經營管理","財務與預算","manage","收入不等於獲利，薪資及維護都有成本。","財務管理→收入支出，檢查實際帳本。","切換到收入支出報表。","貸款不是獲利；預算提醒不會停止必要照護。"],
	"research":["研究與保育","研究與解鎖","manage","聲望研究、探勘和 DNA 解析會解鎖物種。","研究中心內選擇一個研究物種。","實際選取研究物種並查看研究進度。","沙盒可自由使用；經營仍依正常解鎖。"],
	"birth":["研究與保育","繁殖與遺傳","animal","健康、親緣、性別及空間決定繁殖機會。","管理→繁殖，選一個物種查看血統。","選擇繁殖物種或開啟個體血統。","沒有幼獸也可學習；不強迫動物繁殖。"],
	"conservation":["研究與保育","保育與野放","animal","保育目標靠真實繁殖、健康及族群多樣達成。","管理→保育，選一個物種查看計畫。","選擇物種並查看保育條件。","領取獎勵需真正達標，重播不會加發。"],
	"dinosaur":["研究與保育","恐龍與史前動物","animal","史前動物需要合適的安全空間和食性。","物種百科內選擇一種史前動物。","實際開啟史前物種的百科及模型。","化石與 DNA 研究為遊戲化玩法。"],
	"aviary":["專業場館","鳥園","fence","飛行物種需要安全圍牆、屋頂及入口。","造景→鳥園，點選一格查看建造條件。","在鳥園工具實際選取園區地格。","未封閉或入口不通時不能判為安全。"],
	"arboreal":["專業場館","樹棲動物","scenery","攀爬架、枝葉與高處休息可改善樹棲需求。","造景→動物造景，選樹棲設施預覽。","實際選取一項樹棲設施。","先檢查食性及相鄰連接，不必購買即可學習。"],
	"wetland":["專業場館","濕地與水域","water","水深、水質及可達岸線影響水域活動。","造景→濕地水域，點選一格查看水深。","在濕地工具實際選取園區地格。","保留可達岸線；排水前先確認動物安全。"],
	"aquarium":["專業場館","水族館","water","魚類與海洋生物需要合適鹽度、水深及水質。","造景→水族館，點選一格查看水族館資訊。","在水族館工具實際選取園區地格。","遊客需沿道路抵達觀景區；不是普通陸地棲地。"],
	"rainforest":["專業場館","室內雨林館","scenery","玻璃屋頂、通風、加溫及濕度需要維護成本。","造景→雨林與展示箱，點選封閉棲地或地格。","在雨林工具實際選取園區地格。","先圈出棲地並連接道路，近看可切換屋頂。"],
	"exhibit":["專業場館","兩棲爬蟲展示箱","habitat","不同動物有地棲、樹棲、乾燥或潮濕需求。","市場選擇一種兩棲爬蟲，查看安置條件。","實際選取展示箱物種及市場資料。","依物種選箱型；不相容環境不能入住。"],
	"advanced":["進階建造","進階建造與工具箱","build","預覽、價格及合法位置先確認，避免反覆施工。","開啟建造工具箱並搜尋一項設施。","實際搜尋到建造項目。","搜尋與預覽不扣款，確認才會施工。"]
}
var guide:Node
var park:Node
var panel:=PanelContainer.new()
var lesson_index:=VBoxContainer.new()
var search:=LineEdit.new()
var group:=OptionButton.new()
var detail:=VBoxContainer.new()
var current:=""
var emergency:=""
var notice_key:=""
var notice_until:=0
var completion:=""
var completion_until:=0
var practice_button:Button
var list_scroll:=ScrollContainer.new()
var detail_scroll:=ScrollContainer.new()
var split:BoxContainer
var t:RefCounted:
	get:return guide.tutorial

func _init(g:Node):
	guide=g
	park=g.park

func label(parent:Control,txt:String,font_size:=15)->Label:
	var l:=Label.new()
	l.text=txt
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size",font_size)
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	parent.add_child(l)
	return l

func build_ui():
	park.ui.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left=8;panel.offset_top=8;panel.offset_right=-8;panel.offset_bottom=-8
	var box:=VBoxContainer.new()
	panel.add_child(box)
	var header:=HBoxContainer.new()
	box.add_child(header)
	var title:=label(header,"園長學院",22)
	title.add_theme_color_override("font_color",Color("ead695"))
	guide.make_button(header,"返回",close)
	var filters:=HBoxContainer.new()
	box.add_child(filters)
	for k in GROUPS:group.add_item(k)
	group.custom_minimum_size.y=44
	filters.add_child(group)
	group.item_selected.connect(func(_i):rebuild())
	search.placeholder_text="搜尋課程、用途"
	search.custom_minimum_size=Vector2(70,44)
	search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(search)
	search.text_changed.connect(func(_v):rebuild())
	split=BoxContainer.new()
	split.size_flags_vertical=Control.SIZE_EXPAND_FILL
	box.add_child(split)
	list_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(list_scroll)
	lesson_index.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	list_scroll.add_child(lesson_index)
	detail_scroll.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
	detail_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(detail_scroll)
	detail.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(detail)
	panel.hide()
	adapt()

func adapt():
	if not is_instance_valid(split) or split.get_parent()==null:return
	var size:Vector2=park.get_viewport().get_visible_rect().size
	split.vertical=size.x<650
	if split.vertical:
		list_scroll.custom_minimum_size=Vector2(0,120)
		list_scroll.size_flags_stretch_ratio=0.8
		detail_scroll.size_flags_stretch_ratio=1.2
	else:
		list_scroll.custom_minimum_size=Vector2(190,0)
		list_scroll.size_flags_stretch_ratio=0.9
		detail_scroll.size_flags_stretch_ratio=1.2
	if is_instance_valid(park.ux):
		var safe:Vector4=park.ux.safe
		panel.offset_left=8+safe.x;panel.offset_top=8+safe.y
		panel.offset_right=-8-safe.z;panel.offset_bottom=-8-safe.w

func open(key:String=""):
	if not guide.modal.is_empty():return
	guide.pause_for_modal()
	guide.modal="academy"
	park.set_speed(0)
	if COURSES.has(key):current=key
	elif not COURSES.has(current):current="staff"
	if not key.is_empty():
		group.select(0)
		search.text=""
	panel.show()
	rebuild()
	guide.update_guidance()

func close():
	if guide.modal!="academy":return
	panel.hide()
	guide.modal=""
	guide.resume_from_modal()
	park.refresh()

func status_label(key:String)->String:
	match t.course_status(key):
		"completed":return "已完成"
		"in_progress":return "進行中"
	return "未學習"

func matches(key:String)->bool:
	var row:Array=COURSES[key]
	if group.selected>0 and row[0]!=GROUPS[group.selected]:return false
	var query:=search.text.strip_edges().to_lower()
	return query.is_empty() or (str(row)+key).to_lower().contains(query)

func clear_box(box:Control):
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func rebuild():
	if not panel.visible:return
	clear_box(lesson_index)
	clear_box(detail)
	var keys:Array=COURSES.keys().filter(matches)
	if not current in keys:current=str(keys[0]) if not keys.is_empty() else ""
	for key in keys:
		var row:Array=COURSES[key]
		var b:Button=guide.make_button(lesson_index,"%s｜%s"%[row[1],status_label(key)],select_course.bind(key),0)
		b.icon=park.ux.icon(row[2])
		b.add_theme_constant_override("icon_max_width",25)
		b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		if key==current:b.modulate=Color("f2d38e")
	if current.is_empty():
		label(detail,"沒有相符課程")
		return
	var row:Array=COURSES[current]
	var title:=label(detail,row[1]+"｜"+status_label(current),20)
	title.add_theme_color_override("font_color",Color("ead695"))
	label(detail,row[3])
	label(detail,"如何操作："+row[4])
	var goal:=label(detail,"學習目標："+row[5])
	goal.add_theme_color_override("font_color",Color("a8d6b8"))
	var faq:=label(detail,"常見問題："+row[6])
	faq.add_theme_color_override("font_color",Color("d7c6a1"))
	practice_button=guide.make_button(detail,"再次練習" if t.course_status(current)=="completed" else "實際操作引導",practice.bind(current),0)
	guide.make_button(detail,"暫停進階引導",stop,0).visible=t.course_active==current
	detail_scroll.scroll_vertical=0

func select_course(key:String):
	if not COURSES.has(key):return
	current=key
	rebuild()

func stop():
	t.course_active=""
	t.course_manual=false
	notice_key=""
	park.persist()
	rebuild()

func practice(key:String):
	if not COURSES.has(key):return
	t.course_begin(key,true)
	t.course_notices[key]=true
	notice_key=""
	park.persist()
	close()
	# Only navigate to existing features. A user still must perform the learning action.
	# Close an unrelated tool without changing any data or confirming a purchase.
	if park.ux.active_mode():park.ux.open_category("")
	match key:
		"staff","logistics":
			park.management.open()
			park.management.choose_tab(4,false)
		"welfare":
			park.ux.open_category("animal")
		"vet":
			park.crisis.open()
		"crowd":
			park.management.open()
		"finance":
			park.finance.tab=0
			park.finance.open()
		"research":
			park.research.open()
		"birth","conservation":
			park.management.open()
			park.management.choose_tab(5 if key=="birth" else 7,false)
		"dinosaur":
			park.guide.open_encyclopedia("capybara")
		"aviary","arboreal","wetland","aquarium","rainforest":
			park.ux.open_category("scenery")
			park.habitat_art.category={"aviary":10,"arboreal":8,"wetland":9,"aquarium":11,"rainforest":12}[key]
			park.habitat_art.page=3 if key=="arboreal" else 0
			park.habitat_art.cancel_prop()
			park.habitat_art.refresh_target()
			park.habitat_art.update()
		"exhibit":
			park.market.open()
		"climate":
			park.management.open();park.management.choose_tab(8,false)
		"transport":
			park.transport.open()
		"free_build":
			park.advanced_build.open()
		"advanced":
			park.builder.open()
	park.refresh()

func trigger(key:String,urgent:=false):
	if not COURSES.has(key) or not t.contextual_enabled or t.course_status(key)=="completed":return
	# First exposure is recorded independently of whether an overlay was appropriate.
	if not t.contexts.has(key):
		t.contexts[key]=COURSES[key][3]+" "+COURSES[key][4]
		t.courses[key]="in_progress"
		park.persist()
	if t.course_notices.has(key):return
	# No routine reminder can displace the main story or a manually chosen lesson.
	var relevant_modal:bool=(guide.modal=="management" and key in ["staff","logistics","crowd","birth","conservation"]) or (guide.modal=="finance" and key=="finance") or (guide.modal=="gallery" and key=="dinosaur") or (guide.modal=="build_tools" and key=="advanced")
	if not urgent and (guide.step>=0 or t.course_manual or (not guide.modal.is_empty() and not relevant_modal)):return
	if notice_key!="" and not urgent:return
	t.course_notices[key]=true
	notice_key=key
	notice_until=Time.get_ticks_msec()+18000
	park.persist()

func evidence(key:String,proof:String):
	if not COURSES.has(key):return
	# Learning is free, but a real read/selection/inspection event must occur.
	# Automatic first-operation completion is opt-in via contextual guidance;
	# manual lessons remain available even when automatic hints are disabled.
	if not t.contextual_enabled and not (t.course_manual and t.course_active==key):return
	if t.course_status(key)=="completed" and not (t.course_manual and t.course_active==key):return
	if not t.contexts.has(key):t.contexts[key]=COURSES[key][3]+" "+COURSES[key][4]
	t.course_evidence[key]=proof
	t.course_complete(key)
	if notice_key==key:notice_key=""
	completion=COURSES[key][1]+" 已完成｜"+COURSES[key][3]
	completion_until=Time.get_ticks_msec()+2000
	park.persist()
	if panel.visible:rebuild()
	guide.update_guidance()

func primary()->String:
	var cause: String="escape" if park.crisis.closed() else "ill" if not park.crisis.sick.is_empty() else ""
	if cause!=emergency:
		emergency=cause
		if notice_key=="vet":notice_key=""
		if t.contextual_enabled and cause!="":
			notice_key="vet"
			notice_until=Time.get_ticks_msec()+18000
	if Time.get_ticks_msec()>notice_until:notice_key=""
	if notice_key=="vet" and t.contextual_enabled:return notice_key
	if t.course_manual and COURSES.has(t.course_active):return t.course_active
	if guide.step>=0:return ""
	return notice_key

func caption(key:String)->String:
	match key:
		"staff","logistics","crowd","birth","conservation":return "管理" if guide.modal.is_empty() else {"staff":"員工","logistics":"區域","crowd":"遊客","birth":"繁殖","conservation":"保育"}[key]
		"welfare":return "動物"
		"vet":
			if not park.crisis.active:return "危機"
			if park.crisis.closed():return "捕捉" if park.crisis.escape.get("repaired",false) else "維修"
			if not park.crisis.sick.is_empty():return "診療"
			return "下一隻"
		"finance":return "財務管理" if guide.modal.is_empty() else "收入支出"
		"research":return "研究" if not park.research.active else ""
		"dinosaur":return "百科" if guide.modal.is_empty() else ""
		"aviary","arboreal","wetland","aquarium","rainforest":return "造景" if not park.habitat_art.active else ""
		"exhibit":return "市場" if not park.market.active else ""
		"free_build":return "自由建造"
		"advanced":return "建造工具箱" if guide.modal.is_empty() else ""
	return ""

func observe():
	if not t.contextual_enabled:return
	# Actual events are checked in one priority order. A disease/escape alert
	# always gets the first opportunity to appear.
	if park.crisis.closed() or not park.crisis.sick.is_empty():trigger("vet",true)
	if park.staff_mode:trigger("staff")
	if park.research.active:trigger("research")
	if park.population.births>0:trigger("birth")
	if park.guests.occupancy.values().any(func(v):return v>=4):trigger("crowd")
	if park.crisis.active:trigger("vet")
	if park.guest_mode:trigger("crowd")
	if park.habitat_art.active:
		match park.habitat_art.category:
			8:trigger("arboreal")
			9:trigger("wetland")
			10:trigger("aviary")
			11:trigger("aquarium")
			12:trigger("rainforest")
