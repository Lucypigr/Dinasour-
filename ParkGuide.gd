extends Node
## Optional hands-on onboarding and a read-only dinosaur model viewer.
const SPECIES=preload("res://ParkSpecies.gd").DATA
const DINOS=preload("res://ParkSpecies.gd").DINOS
const CATALOG=preload("res://ParkSpecies.gd")
const TUTORIAL=preload("res://ParkTutorial.gd")
var park: Node
var tutorial: RefCounted
var step: int:
	get: return tutorial.step if tutorial!=null and tutorial.status=="active" else -1
var review_step:=0
var context_index:=0
var outline:=Panel.new()
var arrow:=Label.new()
var world_markers:=Node3D.new()
var mark_key:=""
var last_highlight:=""
var feedback_until:=0
var locate_button:Button
var catalog_button:Button
var context_button:Button
var replan_button:Button
var context_review:Button
var success_pending:=false
var help_button: Button
var dino_button: Button
var help_panel:=PanelContainer.new()
var gallery:=PanelContainer.new()
var lesson_title:=Label.new()
var lesson_text:=Label.new()
var previous_button: Button
var next_button: Button
var practice_button: Button
var saved_speed:=1
var old_market_update:=SubViewport.UPDATE_WHEN_VISIBLE
var modal:=""
var gallery_view:=SubViewport.new()
var gallery_root:=Node3D.new()
var gallery_camera:=Camera3D.new()
var gallery_model: Node3D
var gallery_label:=Label.new()
var gallery_cards: Dictionary={}
var gallery_title:=Label.new()
var card_box:=VBoxContainer.new()
var encyclopedia_mode:=false
var encyclopedia_selector:=OptionButton.new()
var catalog_filter:=OptionButton.new()
var catalog_search:=LineEdit.new()
var card_scroll:=ScrollContainer.new()
var encyclopedia_scroll:=ScrollContainer.new()
var encyclopedia_label:=Label.new()
var encyclopedia_uid:=-1
var species:="trex"
var angle:=.85
var elevation:=.35
var gallery_gesture:=preload("res://ParkInput.gd").new()
var magnification:=1.0
var base_size:=5.0
var focus:=Vector3.ZERO
var clip:="idle"
var water_buttons:Array[Button]=[]
var flight_buttons:Array[Button]=[]

func make_button(parent: Control,caption: String,action: Callable,min_width:=64) -> Button:
	var btn:=Button.new()
	btn.text=caption
	btn.custom_minimum_size=Vector2(min_width,44)
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func build_ui(header: HBoxContainer):
	help_button=make_button(header,"教學",open_help)
	dino_button=make_button(header,"動物觀察室",open_gallery,86)
	park.ui.add_child(help_panel)
	help_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	help_panel.offset_left=-240
	help_panel.offset_right=240
	help_panel.offset_top=-90
	help_panel.offset_bottom=70
	var col:=VBoxContainer.new()
	col.custom_minimum_size=Vector2(0,0)
	help_panel.add_child(col)
	lesson_title.add_theme_font_size_override("font_size",20)
	lesson_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lesson_title)
	lesson_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lesson_text.custom_minimum_size=Vector2(0,55)
	lesson_text.add_theme_font_size_override("font_size",16)
	col.add_child(lesson_text)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	park.ux.row_scroll(col,row)
	previous_button=make_button(row,"上一步",manual_step.bind(-1))
	next_button=make_button(row,"下一步",manual_step.bind(1))
	practice_button=make_button(row,"開始操作",practice,96)
	make_button(row,"暫停教學",pause_tutorial,96)
	make_button(row,"略過教學",dismiss,96)
	var bottom:=HBoxContainer.new()
	park.ux.row_scroll(col,bottom)
	make_button(bottom,"重新開始",restart,96)
	catalog_button=make_button(bottom,"赤狐百科",catalog_from_help,96)
	context_button=make_button(bottom,"情境提示 開",toggle_context,110)
	replan_button=make_button(bottom,"換建地",replan,80)
	context_review=make_button(bottom,"情境回顧",review_context,96)
	make_button(bottom,"返回",close_help,64)
	help_panel.hide()
	# Noninteractive outline above the HUD; never steals mouse/touch events.
	park.ui.add_child(outline)
	outline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	outline.z_index=10
	var border:=StyleBoxFlat.new()
	border.bg_color=Color(1,.78,.2,.08)
	border.border_color=Color("ffe07a")
	border.set_border_width_all(3)
	border.set_corner_radius_all(6)
	outline.add_theme_stylebox_override("panel",border)
	outline.hide()
	park.ui.add_child(arrow)
	arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	arrow.z_index=10
	arrow.text="▼"
	arrow.add_theme_color_override("font_color",Color("ffe07a"))
	arrow.add_theme_font_size_override("font_size",20)
	arrow.hide()
	park.add_child(world_markers)
	locate_button=make_button(park.speed_buttons[0].get_parent(),"定位",locate,54)
	locate_button.hide()
	build_gallery()
	refresh_button()

var gallery_row:BoxContainer
var gallery_holder:SubViewportContainer
func build_gallery():
	park.ui.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery.offset_left=8
	gallery.offset_top=8
	gallery.offset_right=-8
	gallery.offset_bottom=-8
	var col:=VBoxContainer.new()
	gallery.add_child(col)
	var header:=HBoxContainer.new()
	park.ux.row_scroll(col,header)
	var title:=gallery_title
	title.text="動物觀察室｜不影響園區"
	title.add_theme_font_size_override("font_size",20)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	make_button(header,"返回園區",close_gallery,96)
	header.add_child(encyclopedia_selector)
	encyclopedia_selector.custom_minimum_size.x=140
	for label in CATALOG.CATEGORIES:catalog_filter.add_item(label)
	header.add_child(catalog_filter)
	catalog_search.placeholder_text="名稱／棲地／價格"
	catalog_search.custom_minimum_size.x=125
	header.add_child(catalog_search)
	encyclopedia_selector.item_selected.connect(func(i): select_dino(str(encyclopedia_selector.get_item_metadata(i))))
	catalog_filter.item_selected.connect(func(_i):refresh_catalog_filter())
	catalog_search.text_changed.connect(func(_s):refresh_catalog_filter())
	refresh_catalog_filter()
	var row:=BoxContainer.new()
	gallery_row=row
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var cards:=card_box
	cards.custom_minimum_size.x=140
	row.add_child(card_scroll)
	card_scroll.add_child(cards)
	card_scroll.custom_minimum_size.x=145
	for key in DINOS:
		var b:=make_button(cards,SPECIES[key].name,select_dino.bind(key),130)
		b.custom_minimum_size.y=44
		b.icon=CATALOG.thumbnail(key)
		b.add_theme_constant_override("icon_max_width",32)
		b.size_flags_vertical=Control.SIZE_EXPAND_FILL
		gallery_cards[key]=b
	var stage:=VBoxContainer.new()
	stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	var holder:=SubViewportContainer.new()
	gallery_holder=holder
	holder.stretch=true
	holder.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical=Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size=Vector2(280,180)
	holder.mouse_filter=Control.MOUSE_FILTER_STOP
	holder.gui_input.connect(gallery_input)
	stage.add_child(holder)
	gallery_view.own_world_3d=true
	gallery_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	holder.add_child(gallery_view)
	gallery_view.add_child(gallery_root)
	var world:=WorldEnvironment.new()
	world.environment=Environment.new()
	world.environment.background_mode=Environment.BG_COLOR
	world.environment.background_color=Color("263b36")
	world.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color=Color("f5e3c8")
	world.environment.ambient_light_energy=.78
	gallery_root.add_child(world)
	var light:=DirectionalLight3D.new()
	gallery_root.add_child(light)
	light.rotation_degrees=Vector3(-48,-35,0)
	light.light_energy=1.2
	park.shape(gallery_root,Vector3(0,-.13,0),Vector3(11,.2,11),"52664e",true)
	gallery_root.add_child(gallery_camera)
	gallery_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	gallery_camera.current=true
	gallery_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(gallery_label)
	encyclopedia_scroll.custom_minimum_size.x=260
	encyclopedia_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(encyclopedia_scroll)
	encyclopedia_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	encyclopedia_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	encyclopedia_label.add_theme_font_size_override("font_size",14)
	encyclopedia_scroll.add_child(encyclopedia_label)
	encyclopedia_scroll.hide()
	var tools:=HBoxContainer.new()
	tools.alignment=BoxContainer.ALIGNMENT_CENTER
	park.ux.row_scroll(col,tools)
	make_button(tools,"左轉",turn.bind(-1))
	make_button(tools,"右轉",turn.bind(1))
	make_button(tools,"放大",zoom.bind(1.2))
	make_button(tools,"縮小",zoom.bind(1.0/1.2))
	make_button(tools,"待機",play_clip.bind("idle"))
	make_button(tools,"行走",play_clip.bind("walk"))
	make_button(tools,"進食",play_clip.bind("eat"))
	make_button(tools,"奔跑",play_clip.bind("run"))
	make_button(tools,"飲水",play_clip.bind("drink"))
	make_button(tools,"休息",play_clip.bind("rest"))
	make_button(tools,"警戒",play_clip.bind("alert"))
	make_button(tools,"社交",play_clip.bind("social"))
	make_button(tools,"覓食",play_clip.bind("forage"))
	for pair in [["游泳","swim"],["潛水","dive"],["涉水","wade"],["曬背","bask"],["水中覓食","water_forage"],["水底推進","bottom_walk"]]:
		var b:=make_button(tools,pair[0],play_clip.bind(pair[1]))
		water_buttons.append(b)
		b.hide()
	for pair in [["起飛","takeoff"],["拍翅","flap"],["滑翔","glide"],["降落","land"],["停棲","perch"],["求偶","court"],["築巢","nest"],["攀爬","climb"],["跳躍","hop"],["蜿蜒","slither"],["隱藏","hide"]]:
		var b:=make_button(tools,pair[0],play_clip.bind(pair[1]))
		b.set_meta("clip",pair[1]);flight_buttons.append(b);b.hide()
	gallery.hide()

func refresh_button():
	if is_instance_valid(help_button):
		help_button.text="教學 %d/%d"%[step+1,TUTORIAL.TITLES.size()] if step>=0 else "教學"

func pause_for_modal():
	saved_speed=park.clock.speed
	old_market_update=park.market.preview_view.render_target_update_mode
	park.market.preview_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	outline.hide()
	arrow.hide()
	world_markers.hide()

func resume_from_modal():
	park.market.preview_view.render_target_update_mode=old_market_update
	park.set_speed(saved_speed)

func open_help():
	if not modal.is_empty(): return
	pause_for_modal()
	modal="help"
	park.set_speed(0)
	review_step=maxi(0,tutorial.step)
	help_panel.show()
	update_lesson()
	update_guidance()

func update_lesson():
	var completed:bool=tutorial.status=="completed"
	lesson_title.text="恭喜成為動物園管理者" if completed and review_step==TUTORIAL.TITLES.size()-1 else "%s %d/%d  %s"%[tutorial.chapter(review_step),review_step+1,TUTORIAL.TITLES.size(),TUTORIAL.TITLES[review_step]]
	lesson_text.text=("新棲地：赤狐｜福利 %d%%｜已完成照護及遊客觀賞。自由經營開始！"%roundi(park.welfare.overall(park.welfare_scores(tutorial.uid_index()))) if tutorial.target_valid() else "已完成教學，可自由經營及回顧。") if completed and review_step==TUTORIAL.TITLES.size()-1 else TUTORIAL.LESSONS[review_step]
	if tutorial.status=="not_started":lesson_text.text+=" 舊園區不重置，不另發補助。"
	elif tutorial.subsidy and review_step==0:lesson_text.text+=" 初始 160＋一次教學補助 600。"
	previous_button.disabled=review_step==0
	next_button.disabled=review_step>= (TUTORIAL.TITLES.size()-1 if completed else maxi(0,tutorial.step))
	next_button.text="下一步"
	practice_button.text="繼續操作" if tutorial.status in ["active","paused","skipped"] else "開始操作" if not completed else "返回園區"
	catalog_button.visible=review_step==4
	replan_button.visible=not completed and tutorial.status!="not_started" and tutorial.target_uid<0 and tutorial.step>=4
	context_review.visible=not tutorial.contexts.is_empty()
	context_button.text="情境提示 開" if tutorial.contextual_enabled else "情境提示 關"
	refresh_button()

func manual_step(direction: int):
	if modal!="help":return
	review_step=clampi(review_step+direction,0,TUTORIAL.TITLES.size()-1 if tutorial.status=="completed" else maxi(0,tutorial.step))
	update_lesson()

func restart():
	if tutorial.status=="not_started":tutorial.start()
	else:tutorial.restart()
	review_step=maxi(0,tutorial.step)
	update_lesson()
	park.persist()

func practice():
	if modal!="help": return
	if tutorial.status!="completed": tutorial.start()
	close_help()
	park.persist()

func close_help():
	help_panel.hide()
	modal=""
	resume_from_modal()
	park.refresh()

func pause_tutorial():
	if tutorial.status=="active":tutorial.status="paused"
	close_help()
	park.persist()

func dismiss():
	if tutorial.status=="not_started":tutorial.start()
	if tutorial.status!="completed":tutorial.status="skipped"
	close_help()
	park.persist()

func toggle_context():
	tutorial.contextual_enabled=not tutorial.contextual_enabled
	if not tutorial.contextual_enabled:tutorial.context_message=""
	update_lesson()
	park.persist()

func replan():
	if tutorial.target_uid>=0 or tutorial.status=="completed":return
	if tutorial.choose_plot():
		tutorial.step=mini(tutorial.step,5)
		review_step=tutorial.step
		update_lesson()
		lesson_text.text+=" 新建地已選定；原有建築與金錢保留。"
	else:lesson_text.text="現在沒有合適空地。清理道路旁空地或平整地形後再試。"
	park.persist()

func review_context():
	if tutorial.contexts.is_empty():return
	var messages:Array=tutorial.contexts.values()
	lesson_text.text=str(messages[posmod(context_index,messages.size())])
	context_index+=1
	tutorial.context_message=""

func catalog_from_help():
	close_help()
	open_encyclopedia("fox")

func camera_action(kind:String="rotate"):
	tutorial.camera_action(kind)
	observe()

func observe():
	if tutorial==null:return
	if modal.is_empty() and tutorial.evaluate():
		feedback_until=Time.get_ticks_msec()+1800
		refresh_button()
		park.persist()
		if tutorial.status=="completed":
			success_pending=true
			call_deferred("show_success")
	update_guidance()
	if modal.is_empty():context_check()

func show_success():
	if not success_pending or not modal.is_empty():return
	success_pending=false
	open_help()
	review_step=TUTORIAL.TITLES.size()-1
	update_lesson()

func context_check():
	if not tutorial.contextual_enabled:return
	if park.research.active:context("research","研究：探勘化石、解析 DNA、孵化恐龍；需研究室及孵化中心。")
	if not park.crisis.sick.is_empty():context("vet","疾病：危機 → 獸醫中心，或聘僱獸醫進行診療。")
	if park.population.births>0:context("birth","出生：管理 → 繁殖，可看血統、親代及育幼。")
	if park.guests.occupancy.values().any(func(v):return v>=4):context("crowd","壅塞：管理 → 遊客 → 道路熱區，改善步道。")

func context(key:String,message:String):
	if not tutorial.contextual_enabled or tutorial.contexts.has(key):return
	tutorial.contexts[key]=message
	tutorial.context_message=message
	tutorial.context_until=park.elapsed+20.0
	park.persist()

func hint()->String:
	if tutorial==null:return ""
	if park.elapsed>=tutorial.context_until:tutorial.context_message=""
	if not tutorial.context_message.is_empty() and (step<0 or park.research.active or park.crisis.active):return tutorial.context_message
	if step<0:return ""
	var prefix:="%s %d/%d "%[tutorial.chapter(step),step+1,TUTORIAL.TITLES.size()]
	if Time.get_ticks_msec()<feedback_until:prefix="✓ "+prefix
	var tip:=instruction()
	if not tutorial.planned and step>=4:tip+="｜教學 → 換建地。清理空地再試。"
	if park.cash<18 or (park.build_plan.get("valid",false) and park.cash<int(park.build_plan.get("price",0))):tip+="｜資金不足：目標補助、等門票收入。"
	if step>=11 and tutorial.target_uid<0 and step>11:tip+="｜動物已離園，請重新引進。"
	if step in [2,3] and not park.population.records.any(func(r):return r.species=="capybara"):tip+="｜市場先補回水豚。"
	if step in [13,14,15] and park.stock<=1:tip+="｜水豚食槽也需補料。"
	if step in [13,14,15,16] and tutorial.target_valid():
		var i:int=tutorial.uid_index()
		if park.crisis.ill(i):tip+="｜赤狐患病：危機／獸醫。"
		elif park.welfare.overall(park.welfare_scores(i))<70:tip+="｜查看赤狐福利，改善不足項目。"
	if park.crisis.closed():tip+="｜先開啟危機修復大門及捕捉動物。"
	return prefix+tip

func instruction()->String:
	match step:
		0:
			for pair in [[1,"拖曳園區"],[2,"雙指縮放"],[4,"點旋轉"],[8,"點全園"]]:
				if (tutorial.camera_bits & pair[0])==0:return pair[1]
		1:return "選近側食槽，再確認建造。"
		2:return "補料，等待水豚實際進食；可用 3x。"
		3:return "點水豚查看七項福利。"
		4:return "教學 → 赤狐百科。獨居肉食；推薦 36 平方公尺。"
		5:
			if park.build_mode!="path":return "點自由建造 → 步道，再按定位。"
			if not park.build_anchored:return "點亮起的道路起點 1。"
			if not park.build_end_selected:return "點道路終點 2。"
			return "確認鋪設；紅色預覽需重選。"
		6:
			if park.build_mode!="fence":return "點圍欄（原圍欄安全 100）。"
			if not park.build_anchored:return "點圍欄起點 1；弱圍欄用升級。"
			if not park.build_end_selected:return "點圍欄終點 2。"
			return "確認此邊，再依亮點建下一邊。"
		7:return "選大門，再點亮起的圍欄。" if park.build_mode!="gate" or not park.build_plan.get("valid",false) else "確認大門，員工必須能抵達。"
		8:
			if not park.habitat_mode:return "返回後點棲地。"
			if not tutorial.in_home(park.habitat_target):return "點亮起的棲地地格。"
			if not park.facility_mode:return "點設施。"
			return "選亮起空格，建"+("大食槽" if tutorial.facility("food")==null else "水槽" if tutorial.facility("water")==null else "休息區")+"。"
		9:return "返回棲地 → 補肉；水槽須有水。水景不能飲用。"
		10:
			if not park.habitat_art.active:return "返回後點造景。"
			if not park.habitat_art.pending.is_empty():return "點亮格，確認放置。"
			return "選"+("裝飾 → 樹木" if not tutorial.deco("tree") else "裝飾 → 遮蔭棚" if not tutorial.deco("shelter") else "豐容 → 氣味木")+"，點亮格。"
		11:
			if not park.market.active:return "返回後點市場。"
			if park.market.species!="fox":return "選赤狐 50 元，查看性別及遺傳。"
			if park.market.picking:return "點亮起的新棲地。"
			if not tutorial.in_home(park.market.target):return "點選棲地，不能混入水豚。"
			return "確認購買赤狐，安置至新棲地。"
		12:
			if not park.staff_mode:return "返回後點員工。"
			if not park.staff.workers.any(func(w):return w.role=="keeper"):return "聘僱飼養員 30 元。"
			if not park.staff.prep_built:return "建備料室，員工才能補料。"
			if not park.staff.rest_built:return "建休息室，讓員工恢復體力。"
			return "切換至飼養員，點亮棲地指派。"
		13:return "等實際照護：進食 %s 飲水 %s 休息 %s 員工 %s；可用 3x。"%[yes("food"),yes("water"),yes("rest"),"✓" if tutorial.care else "−"]
		14:return "等遊客親眼看見赤狐；保持道路及視線暢通。"
		15:return "福利穩定 %d/30 秒；缺料、水或健康問題請改善。"%floori(tutorial.stable)
		16:return "帳本 → 報表；管理 → 棲地／遊客。福利 %d/30 秒。"%floori(tutorial.stable)
	return ""

func yes(key:String)->String:
	return "✓" if tutorial.evidence.has(key) else "−"

func locate():
	if step<5 or not tutorial.planned:return
	park.camera_control.center=park.construction.cell_world(tutorial.origin+Vector2i.ONE)
	park.camera_control.overview_size=12.0
	park.set_view(false)
	park.refresh()

func expected_points()->Array:
	if not tutorial.planned:return []
	var a:Vector2i=tutorial.origin
	var m=park.construction
	match step:
		5:
			return [m.cell_world(Vector2i(6,1)),m.cell_world(a+Vector2i(2,-1))]
		6:
			var corners:Array=tutorial.corners_at(a)
			for i in 4:
				var plan:Dictionary=m.fence_preview(corners[i],corners[i+1])
				if not plan.items.is_empty():return [m.vertex_world(corners[i]),m.vertex_world(corners[i+1])]
			var weak:Variant=weak_edge()
			if weak!=null:
				var e:Vector3i=weak
				var v:=Vector2i(e.x,e.y)
				return [m.vertex_world(v),m.vertex_world(v+(Vector2i.RIGHT if e.z==0 else Vector2i.DOWN))]
			return [m.vertex_world(a),m.vertex_world(a+Vector2i(3,0))]
		7:return [m.edge_center(Vector3i(a.x,a.y,0))]
		8:
			for pair in [["food",Vector2i(1,0)],["water",Vector2i(2,0)],["rest",Vector2i(0,1)]]:
				if tutorial.facility(pair[0])==null:return [m.cell_world(free_tile(a+pair[1]))]
		9:return [m.cell_world(a+Vector2i(1,0))]
		10:
			for pair in [["tree",Vector2i(2,2)],["shelter",Vector2i(0,2)],["log",Vector2i(1,2)]]:
				if not tutorial.deco(pair[0]):return [m.cell_world(free_tile(a+pair[1]))]
		11,12:return [m.cell_world(a+Vector2i.ONE)]
	return []

func weak_edge()->Variant:
	var id:int=tutorial.home()
	if id<0:return null
	for c:Vector2i in park.habitats.regions[id].cells:
		for d:Vector2i in park.habitats.DIRECTIONS:
			if park.habitats.region_at(c+d)==id:continue
			var e:Vector3i=park.habitats.edge(c,c+d)
			if park.construction.security(e)<61:return e
	return null

func free_tile(preferred:Vector2i)->Vector2i:
	var id:int=tutorial.home()
	if id<0:return preferred
	var cells:Array=[preferred]+park.habitats.regions[id].cells
	for c:Vector2i in cells:
		if not park.habitats.regions[id].entries.has(c) and not park.welfare.facilities.has(c) and not park.habitat_art.items.has(c) and not park.habitat_food.has(c) and not park.habitat_meat.has(c) and park.construction.flat_cell(c):return c
	return preferred

func target_caption()->String:
	if step==0:return "旋轉" if (tutorial.camera_bits&4)==0 and (tutorial.camera_bits&3)==3 else "全園" if (tutorial.camera_bits&7)==7 else ""
	if park.market.active:
		if step==11:
			if park.market.species!="fox":return "赤狐" if park.market.panel.visible else "物種"
			if not tutorial.in_home(park.market.target):return "" if park.market.picking else "選棲地"
			return "購買 −"
		return "返回"
	if park.habitat_art.active:
		if step!=10:return "返回"
		if not park.habitat_art.pending.is_empty():return "確認"
		var group:="tree" if not tutorial.deco("tree") else "shelter" if not tutorial.deco("shelter") else "log"
		var category:=2 if group!="log" else 1
		return ("樹木" if group=="tree" else "遮蔭棚" if group=="shelter" else "氣味木") if park.habitat_art.category==category else park.habitat_art.LABELS[park.habitat_art.category]
	if park.habitat_mode:
		if step==8:
			if not tutorial.in_home(park.habitat_target):return ""
			if not park.facility_mode:return "設施"
			return "大食槽" if tutorial.facility("food")==null else "水槽" if tutorial.facility("water")==null else "休息區"
		if step==9:return "返回棲地" if park.facility_mode else "補肉" if tutorial.in_home(park.habitat_target) else ""
		return "返回"
	if not park.build_mode.is_empty():
		if step not in [5,6,7]:return "返回"
		var mode:String=["path","fence","gate"][step-5]
		if park.build_mode!=mode:return ["步道","圍欄","大門"][step-5]
		if mode=="fence" and weak_edge()!=null and not park.build_replace:return "新建"
		if mode=="fence" and park.BUILD_CATALOG.FENCES[park.build_style][3]<61:return park.BUILD_CATALOG.FENCES[park.build_style][0]
		return "確認 " if park.build_plan.get("valid",false) and (park.build_end_selected or mode=="gate") else ""
	if park.staff_mode:
		if step==12:
			if not park.staff.workers.any(func(w):return w.role=="keeper"):return "聘僱"
			if not park.staff.prep_built:return "備料室"
			if not park.staff.rest_built:return "休息室"
			return ""
		return "返回"
	if park.account:return "報表" if step==16 and not tutorial.ledger_viewed else "返回"
	match step:
		1:return "近側食槽" if park.preview<0 else "確認 −60"
		2:return "補料"
		3:return "動物"
		4:return "教學"
		5,6,7:return "自由建造"
		8,9:return "棲地"
		10:return "造景"
		11:return "市場"
		12:return "員工"
		13,14,15:return "補料" if park.stock<=1 and park.cash>=12 else "3x" if park.clock.speed<3 else ""
		16:return "帳本" if not tutorial.ledger_viewed else "管理"
	return ""

func find_button(node:Node,caption:String)->Button:
	if node is Button and node.is_visible_in_tree() and not node.disabled and node.text.begins_with(caption):return node
	for child in node.get_children():
		var found:=find_button(child,caption)
		if found!=null:return found
	return null

func update_guidance():
	var active:bool=step>=0 and modal.is_empty()
	var modal_target:bool=step==4 and modal in ["help","gallery"] or step==16 and modal=="management"
	locate_button.visible=active and step>=5 and step<=15 and tutorial.planned
	for b in park.speed_buttons:b.custom_minimum_size.x=48
	world_markers.visible=active
	if not active and not modal_target:
		outline.hide()
		arrow.hide()
		return
	var points:Array=expected_points() if active else []
	var k:=str(points)
	if k!=mark_key:
		mark_key=k
		for child in world_markers.get_children():child.free()
		for j in points.size():
			var mark:=Label3D.new()
			mark.text=str(j+1)+" ▼"
			mark.font=park.ui.theme.default_font
			mark.font_size=64
			mark.pixel_size=.012
			mark.modulate=Color("ffe07a")
			mark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			mark.no_depth_test=true
			world_markers.add_child(mark)
			mark.position=points[j]+Vector3.UP*.3
	var caption:=target_caption() if active else "赤狐百科" if modal=="help" else "返回園區" if modal=="gallery" else "返回" if tutorial.management_viewed else "棲地"
	if active and not caption.is_empty():park.ux.reveal(caption)
	var scope:Node=park.ui if active else help_panel if modal=="help" else gallery if modal=="gallery" else park.management.panel
	var b:Button=find_button(scope,caption) if not caption.is_empty() else null
	if b==null:
		outline.hide()
		arrow.hide()
		last_highlight=""
		return
	var scroll:Node=b.get_parent()
	while scroll!=null and not scroll is ScrollContainer:scroll=scroll.get_parent()
	var token:=str(b.get_instance_id())
	if scroll is ScrollContainer and last_highlight!=token:ensure_visible.call_deferred(scroll,b)
	last_highlight=token
	var rect:=b.get_global_rect()
	if scroll is ScrollContainer:rect=rect.intersection(scroll.get_global_rect())
	if rect.size.x<12 or rect.size.y<10:
		outline.hide()
		arrow.hide()
		return
	outline.position=rect.position
	outline.size=rect.size
	outline.show()
	arrow.position=Vector2(rect.get_center().x-10,rect.position.y-23)
	arrow.show()

func ensure_visible(scroll:ScrollContainer,b:Button):
	if is_instance_valid(scroll) and is_instance_valid(b) and scroll.is_ancestor_of(b):scroll.ensure_control_visible(b)

func set_catalog_mode(value: bool):
	encyclopedia_mode=value
	card_scroll.visible=not value and not gallery_row.vertical
	encyclopedia_selector.visible=true
	catalog_filter.select(0)
	catalog_search.text=""
	refresh_catalog_filter()
	encyclopedia_scroll.visible=value
	gallery_title.text="物種百科｜遊戲生態" if value else "動物觀察室｜不影響園區"

func refresh_catalog_filter():
	encyclopedia_selector.clear()
	for k in SPECIES:
		if CATALOG.matches(k,catalog_filter.selected,catalog_search.text,park.research.unlocked(k)):
			encyclopedia_selector.add_icon_item(CATALOG.thumbnail(k),SPECIES[k].name)
			encyclopedia_selector.set_item_metadata(encyclopedia_selector.item_count-1,k)
	for i in encyclopedia_selector.item_count:
		if encyclopedia_selector.get_item_metadata(i)==species:encyclopedia_selector.select(i)

func open_encyclopedia(key: String="capybara",index: int=-1):
	if not modal.is_empty(): return
	pause_for_modal()
	modal="gallery"
	park.set_speed(0)
	encyclopedia_uid=park.population.records[index].id if index>=0 and index<park.animals.size() else -1
	set_catalog_mode(true)
	gallery.show()
	gallery_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	select_dino(key)
	update_guidance()

func update_catalog(key: String):
	var p: Dictionary=preload("res://ParkSpecies.gd").ecology(key)
	var dinos: bool=key in CATALOG.PREHISTORIC
	var labels={"grass":"草地","jungle":"雨林","desert":"乾旱","alpine":"高地","mud":"泥土","snow":"雪地","leaf":"落葉","ball":"球","log":"木樁","feeder":"覓食器","bath":"浸水池","arboreal":"樹棲攀爬","shelter":"躲藏處"}
	var text: String="%s｜%s｜%s\n%s｜理想 %d／上限 %d\n領域 %d%%｜活動 %d%%\n攻擊傾向 %d%%｜遊客敏感 %d%%\n地表 %s｜地形 %s\n植被 %d｜水景 %d｜遮蔽 %d\n豐容 %s\n"%[SPECIES[key].name,"史前生物（遊戲推測）" if dinos else "現生動物",CATALOG.diet_label(key),"群居" if p.group else "獨居",p.ideal,p.max_group,roundi(p.territory*100),roundi(p.activity*100),roundi(p.aggression*100),roundi(p.sensitivity*100),"／".join(p.biomes.map(func(k):return labels[k])),"平坦" if p.slope=="flat" else "起伏",p.trees,p.ponds,p.shelter,"／".join(p.enrich.map(func(k):return labels[k]))]
	if key in CATALOG.PHASE242:
		text+="偏好溫度（遊戲值） %d°C｜冷暖區可調整局部適合度\n"%CATALOG.preferred_temperature(key)
		text+="保育重點（遊戲化）："+CATALOG.CONSERVATION_FOCUS[key]+"\n"
	if key in CATALOG.PHASE243+["great_white_pelican","white_stork"]:
		var water:Array=park.wetland.PROFILES[key]
		text+="水域深度 %.1f–%.1f m｜理想水格 %d（遊戲值）\n"%[water[0],water[1],water[4]]
	if key in CATALOG.PHASE244:
		var f:Array=CATALOG.FLIGHT[key]
		text+="翼展 %.1f m｜屋頂 %.1f m｜飛行體積 %.0f m³（遊戲值）\n"%[f[0],f[1],f[2]] if f[0]>0 else "不具飛行能力｜夜行地面覓食\n"
		if key in CATALOG.PTEROSAURS:text+="翼膜、骨架及化石為已知證據；飛行、社交、繁殖數值是遊戲化推測。\n"
	if CATALOG.EXHIBIT.has(key):
		var ex:Dictionary=CATALOG.EXHIBIT[key]
		text+="%s｜%.0f°C / %.0f%% RH（遊戲值）｜%s｜%s\n"%[park.rainforest.TYPES[ex.box][0],ex.temperature,ex.humidity,"日行" if ex.activity=="day" else "夜行",{"climb":"攀爬","crawl":"爬行","slither":"蜿蜒","hop":"跳躍"}[ex.motion]]
	if CATALOG.MARINE.has(key):
		var marine:Dictionary=CATALOG.MARINE[key]
		text+="海水 %.0f‰｜水溫 %.0f°C｜水深 %.1f m｜游泳體積 %.0f m³（遊戲值）\n"%[marine.salinity,marine.temperature,marine.depth,marine.volume]
		text+=("需定期換氣｜" if marine.air else "全水域活動｜")+("需休息／產卵岸" if marine.shore else "不應移動到陸地")+"\n"
		if key in CATALOG.MARINE_REPTILES:text+="化石支持其類群水中胎生；此物種繁殖、游泳及社交細節為遊戲化推測。\n"
		if key=="moon_jelly":text+="水母以水中幼體與水螅期簡化為遊戲繁殖週期。\n"
	var meta:Dictionary=CATALOG.META.get(key,{})
	if not meta.is_empty():text=meta.english+"｜"+meta.scientific+"\n"+meta.region+"\n"+text
	text+="價格 %d｜面積 %d｜建議空間 %d｜%s\n"%[SPECIES[key].price,SPECIES[key].area,SPECIES[key].space,"已解鎖" if park.research.unlocked(key) else "未解鎖"]
	var index: int=park.population.index_of(encyclopedia_uid)
	if index>=0 and park.population.records[index].species==key:
		text+="\n目前個體｜"+park.ecology.advice(index)+"\n"+park.population.genetic_text(index)+"\n"
		var family: Dictionary=park.population.family(encyclopedia_uid)
		text+="父母："+("血統未知" if family.parents.is_empty() else "、".join(family.parents.map(func(uid):return str(uid))))+"｜管理→繁殖 查看完整血統\n"
		for reason in park.ecology.report(index).advice: text+=reason+"\n"
	text+="\n混養建議（遊戲規則）\n"
	for k in SPECIES:
		if k==key: continue
		var mix: Dictionary=preload("res://ParkSpecies.gd").mixing(key,k)
		text+="%s｜%s：%s\n"%[SPECIES[k].name,["適合","有條件","不適合"][mix.level],mix.reason]
	encyclopedia_label.text=text
	encyclopedia_scroll.scroll_vertical=0

func open_gallery():
	if not modal.is_empty(): return
	set_catalog_mode(false)
	pause_for_modal()
	modal="gallery"
	park.set_speed(0)
	gallery.show()
	gallery_view.render_target_update_mode=SubViewport.UPDATE_WHEN_VISIBLE
	select_dino("trex")

func select_dino(key: String):
	if modal!="gallery" or not SPECIES.has(key): return
	if is_instance_valid(gallery_model): gallery_model.free()
	species=key
	if encyclopedia_mode and key=="fox" and tutorial.status=="active": tutorial.encyclopedia=true
	for i in encyclopedia_selector.item_count:
		if encyclopedia_selector.get_item_metadata(i)==key:encyclopedia_selector.select(i)
	if encyclopedia_mode:update_catalog(key)
	angle=.85
	elevation=.35
	gallery_gesture.reset()
	magnification=1.0
	gallery_model=park.create_animal_visual(gallery_root,1.0,key)
	var h: float=maxf(.012 if CATALOG.EXHIBIT.has(key) else .45,float(gallery_model.get_meta("focus_height",.45)))
	focus=Vector3(0,h,0)
	base_size=maxf(h*2.9,float(SPECIES[key].length)*.86)
	for k in gallery_cards:
		gallery_cards[k].disabled=k==key
	frame_model()
	for b in water_buttons:b.visible=species in CATALOG.PHASE243 or species in ["capybara","hippo","tapir","great_white_pelican","white_stork"]
	for b in flight_buttons:b.visible=gallery_model.get_meta("animation_player").has_animation(b.get_meta("clip"))
	play_clip("idle")

func frame_model():
	gallery_camera.position=focus+Vector3(cos(angle)*cos(elevation),sin(elevation),sin(angle)*cos(elevation))*8.5
	gallery_camera.look_at(focus)
	gallery_camera.size=base_size/magnification

func gallery_input(e: InputEvent):
	if modal!="gallery": return
	gallery_gesture.handle(e,func(_at):pass,orbit_drag,func(factor):zoom(1.0/factor))

func orbit_drag(delta: Vector2):
	angle-=delta.x*.012
	elevation=clampf(elevation-delta.y*.008,.12,1.1)
	frame_model()

func turn(direction: int):
	angle+=float(direction)*PI/4
	frame_model()

func zoom(factor: float):
	magnification=clampf(magnification*factor,.65,1.8)
	frame_model()

func play_clip(name: String):
	if not is_instance_valid(gallery_model) or name not in preload("res://ParkAnimalMotion.gd").CLIPS+preload("res://ParkAnimalMotion.gd").WATER_CLIPS+preload("res://ParkAnimalMotion.gd").FLIGHT_CLIPS: return
	var player: AnimationPlayer=gallery_model.get_meta("animation_player")
	if not player.has_animation(name): return
	clip=name
	player.play(name,.15)
	player.speed_scale=preload("res://ParkAnimalMotion.gd").playback_rate(name)
	var source: String=gallery_model.get_meta("motion_sources").get(name,"derived")
	var source_label: String={"native":"原生動作","procedural":"自製動作","derived":"補製動作","walk_variant":"延伸動作","authored":"原創骨架動作"}.get(source,"")
	gallery_label.text="%s｜%s｜%s｜%s"%[SPECIES[species].name,CATALOG.diet_label(species),{"idle":"待機","walk":"行走","eat":"進食","run":"奔跑","drink":"飲水","rest":"休息","alert":"警戒","social":"社交","forage":"覓食","swim":"游泳","dive":"潛水","wade":"涉水","bask":"曬背","water_forage":"水中覓食","bottom_walk":"水底推進","takeoff":"起飛","flap":"拍翅","glide":"滑翔","land":"降落","perch":"停棲","court":"求偶","nest":"築巢","climb":"攀爬","hop":"跳躍","slither":"蜿蜒","hide":"隱藏"}[name],source_label]

func close_gallery():
	if modal!="gallery": return
	if park.preview_session:
		park.return_home()
		return
	gallery_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	gallery.hide()
	if is_instance_valid(gallery_model):
		gallery_model.free()
	gallery_model=null
	gallery_gesture.reset()
	modal=""
	resume_from_modal()
	park.refresh()

func adapt(extent:Vector2):
	if gallery_row==null:return
	var narrow:=extent.x<650
	gallery_row.vertical=narrow
	gallery_holder.custom_minimum_size=Vector2(160,110 if narrow else 150)
	card_box.custom_minimum_size.x=0 if narrow else 140
	card_scroll.visible=not encyclopedia_mode and not narrow
	encyclopedia_scroll.custom_minimum_size.x=0 if narrow else 260
	encyclopedia_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
