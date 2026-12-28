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
var outline:Panel
var arrow:Label
var world_markers:Node3D
var mark_key:=""
var last_highlight:=""
var layout_frames:=0
var highlighted:Button
var highlight_scroll:ScrollContainer
var feedback_until:=0
var locate_button:Button
var catalog_button:Button
var context_button:Button
var replan_button:Button
var context_review:Button
var success_pending:=false
var academy:Node
var chapter_feedback:=""
var course_modal_note:Label
var course_note_parent:Node
var assistant_row:HBoxContainer
var assistant_section:Label
var assistant_progress:ProgressBar
var assistant_detail:Button
var first:RefCounted
var care:RefCounted
var mentor:RefCounted
var last_instruction:=""

var help_button: Button
var dino_button: Button
var help_panel:PanelContainer
var gallery:=PanelContainer.new()
var lesson_title:Label
var lesson_text:Label
var previous_button: Button
var next_button: Button
var practice_button: Button
var saved_speed:=1
var old_market_update:=SubViewport.UPDATE_WHEN_VISIBLE
var modal:=""
var gallery_view:=SubViewport.new()
var gallery_root:=Node3D.new()
var gallery_camera:=Camera3D.new()
var gallery_floor:MeshInstance3D
var gallery_water:MeshInstance3D
var gallery_model: Node3D
var gallery_label:=Label.new()
var gallery_cards: Dictionary={}
var gallery_title:=Label.new()
var gallery_header:=BoxContainer.new()
var gallery_stage:=VBoxContainer.new()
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
var clip:="idle"
var water_buttons:Array[Button]=[]
var flight_buttons:Array[Button]=[]
var gesture_selector:=OptionButton.new()
var motion_menu:=MenuButton.new()

func make_button(parent: Control,caption: String,action: Callable,min_width:=64) -> Button:
	var btn:=Button.new()
	btn.text=caption
	btn.custom_minimum_size=Vector2(min_width,44)
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func build_ui(header: HBoxContainer):
	outline=Panel.new()
	arrow=Label.new()
	world_markers=Node3D.new()
	course_modal_note=Label.new()
	assistant_row=HBoxContainer.new()
	assistant_section=Label.new()
	assistant_progress=ProgressBar.new()
	mentor=preload("res://ParkMentor.gd").new(self)
	help_panel=PanelContainer.new()
	lesson_title=Label.new()
	lesson_text=Label.new()
	# Use the existing HUD strip: no floating card over the 3D build target.
	var hud:Node=park.banner.get_parent()
	hud.add_child(assistant_row)
	hud.move_child(assistant_row,park.banner.get_index())
	assistant_section.add_theme_font_size_override("font_size",13)
	assistant_section.add_theme_color_override("font_color",Color("edda9d"))
	assistant_section.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	assistant_section.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	assistant_progress.max_value=TUTORIAL.ORDER.size()
	assistant_progress.show_percentage=false
	assistant_progress.custom_minimum_size=Vector2(58,9)
	assistant_progress.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	assistant_detail=make_button(assistant_row,"詳情",open_assistant_detail,48)
	assistant_detail.add_theme_font_size_override("font_size",13)
	mentor.build()
	first=preload("res://ParkFirstDay.gd").new(self)
	care=preload("res://ParkCare.gd").new(self)
	assistant_row.hide()
	park.ui.add_child(course_modal_note)
	course_modal_note.hide()
	course_modal_note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	course_modal_note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	course_modal_note.add_theme_font_size_override("font_size",14)
	course_modal_note.add_theme_color_override("font_color",Color("edda9d"))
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
	var speech_row:=HBoxContainer.new()
	col.add_child(speech_row)
	speech_row.add_child(mentor.portrait)
	var message:=VBoxContainer.new()
	message.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	message.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	speech_row.add_child(message)
	lesson_title.add_theme_font_size_override("font_size",17)
	lesson_title.add_theme_color_override("font_color",Color("ffda94"))
	lesson_title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	message.add_child(lesson_title)
	lesson_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lesson_text.custom_minimum_size=Vector2(0,54)
	lesson_text.add_theme_font_size_override("font_size",16)
	message.add_child(lesson_text)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	park.ux.row_scroll(col,row)
	previous_button=make_button(row,"上一課",manual_step.bind(-1))
	next_button=make_button(row,"下一步",manual_step.bind(1))
	practice_button=make_button(row,"開始操作",practice,92)
	row.move_child(practice_button,0)
	practice_button.add_theme_stylebox_override("normal",preload("res://ParkTheme.gd").surface("f4d08a","ffdf9c",10))
	practice_button.add_theme_color_override("font_color",Color("18382d"))
	practice_button.add_theme_font_size_override("font_size",16)
	var skip:=make_button(row,"跳過",dismiss,60)
	row.move_child(skip,1)
	make_button(row,"暫停教學",pause_tutorial,96)
	var bottom:=HBoxContainer.new()
	park.ux.row_scroll(col,bottom)
	make_button(bottom,"園長學院",open_academy,84)
	if tutorial.opening.is_empty():make_button(bottom,"重播教學",restart,84)
	if not tutorial.opening.is_empty():bottom.move_child(make_button(bottom,"進階 17 課",toggle_review,104),1)
	catalog_button=make_button(bottom,"赤狐百科",catalog_from_help,96)
	context_button=make_button(bottom,"情境提示 開",toggle_context,102)
	replan_button=make_button(bottom,"換建地",replan,80)
	context_review=make_button(bottom,"情境回顧",review_context,96)
	make_button(bottom,"返回",close_help,54)
	for b in bottom.get_children():b.add_theme_font_size_override("font_size",15)
	help_panel.hide()
	# Noninteractive outline above the HUD; never steals mouse/touch events.
	park.ui.add_child(outline)
	outline.mouse_filter=Control.MOUSE_FILTER_IGNORE
	outline.z_index=10
	var border:=StyleBoxFlat.new()
	border.bg_color=Color(1,.78,.2,.08)
	border.shadow_color=Color("ffda8166")
	border.shadow_size=5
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
	academy=preload("res://ParkAcademy.gd").new(self)
	add_child(academy)
	academy.build_ui()
	refresh_button()

var gallery_row:BoxContainer
var gallery_holder:SubViewportContainer
func build_gallery():
	get_viewport().size_changed.connect(gallery_gesture.resize)
	park.ui.add_child(gallery)
	gallery.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gallery.offset_left=8
	gallery.offset_top=8
	gallery.offset_right=-8
	gallery.offset_bottom=-8
	var col:=VBoxContainer.new()
	gallery.add_child(col)
	col.add_child(gallery_header)
	var header:=HBoxContainer.new()
	gallery_header.add_child(header)
	var title:=gallery_title
	title.text="動物觀察室｜不影響園區"
	title.add_theme_font_size_override("font_size",20)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	make_button(header,"重置",reset_view,62)
	make_button(header,"返回首頁" if park.preview_session else "返回園區",close_gallery,92)
	title.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var filters:=HBoxContainer.new()
	gallery_header.add_child(filters)
	filters.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	filters.add_child(encyclopedia_selector)
	for field in [encyclopedia_selector,catalog_filter]:
		field.fit_to_longest_item=false
		field.clip_text=true
		field.custom_minimum_size=Vector2(68,44)
		field.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		field.add_theme_constant_override("icon_max_width",24)
	encyclopedia_selector.size_flags_stretch_ratio=1.55
	catalog_search.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	catalog_search.size_flags_stretch_ratio=1.3
	catalog_search.clear_button_enabled=true
	catalog_search.text_submitted.connect(func(_query):catalog_search.release_focus())
	for label in CATALOG.CATEGORIES:catalog_filter.add_item(label)
	filters.add_child(catalog_filter)
	catalog_search.placeholder_text="名稱／棲地／價格"
	catalog_search.custom_minimum_size=Vector2(78,44)
	filters.add_child(catalog_search)
	encyclopedia_selector.item_selected.connect(func(i): request_model(str(encyclopedia_selector.get_item_metadata(i))))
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
		var b:=make_button(cards,SPECIES[key].name,request_model.bind(key),130)
		b.custom_minimum_size.y=44
		b.icon=CATALOG.thumbnail(key)
		b.add_theme_constant_override("icon_max_width",32)
		b.size_flags_vertical=Control.SIZE_EXPAND_FILL
		gallery_cards[key]=b
	var stage:=gallery_stage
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
	gallery_floor=park.shape(gallery_root,Vector3(0,-.13,0),Vector3(11,.2,11),"52664e",true)
	gallery_root.add_child(gallery_camera)
	gallery_camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	gallery_camera.current=true
	gallery_view.size_changed.connect(frame_model)
	gallery_water=preload("res://ParkCatalogWater.gd").attach(gallery_camera)
	gallery_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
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
	preload("res://ParkUI.gd").row_scroll(col,tools)
	# Keep newly authored gestures reachable at the left of the original toolbar
	# without reducing the 3D viewport height on small mobile landscapes.
	gesture_selector.custom_minimum_size=Vector2(116,44)
	tools.add_child(gesture_selector)
	gesture_selector.item_selected.connect(func(i):
		var action:String=str(gesture_selector.get_item_metadata(i))
		if not action.is_empty():play_clip(action)
	)
	gesture_selector.hide()
	motion_menu.text="動作"
	motion_menu.custom_minimum_size=Vector2(82,44)
	motion_menu.flat=false
	tools.add_child(motion_menu)
	motion_menu.get_popup().index_pressed.connect(func(i):
		play_clip(motion_menu.get_popup().get_item_metadata(i))
	)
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

func toggle_review():
	first.reviewing=not first.reviewing
	review_step=0 if first.reviewing else tutorial.step
	update_lesson()

func refresh_button():
	if first and first.active() and is_instance_valid(help_button):
		help_button.text="任務 %d/5"%(first.chapter(step)+1)
		return
	if is_instance_valid(help_button):
		help_button.text="教學 %d/%d"%[tutorial.ordinal(step)+1,TUTORIAL.ORDER.size()] if step>=0 else "教學"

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
	if first:first.reviewing=false
	if not modal.is_empty(): return
	pause_for_modal()
	modal="help"
	park.set_speed(0)
	review_step=tutorial.step if tutorial.step>=0 else TUTORIAL.ORDER.back() if tutorial.status=="completed" else 0
	help_panel.show()
	update_lesson()
	update_guidance()

func update_lesson():
	var completed:bool=tutorial.status=="completed"
	var n:int=tutorial.ordinal(review_step)
	var final_lesson:bool=completed and review_step==TUTORIAL.ORDER.back()
	mentor.portrait.react("joy" if final_lesson or n==0 else "calm")
	lesson_title.text="林伯 · 畢業啦！" if final_lesson else "林伯 · 第%d章  %d/17"%[tutorial.chapter_index(review_step)+1,n+1]
	if final_lesson:
		lesson_text.text="赤狐安家，遊客也看見牠了。園長，換你帶路啦！"
	elif n==0:
		lesson_text.text="我是林伯，陪你從水豚的第一餐開始。先滑動畫面找找牠吧！"
		if tutorial.subsidy:lesson_text.text+="\n開園補助 600 元，限領一次。"
		elif tutorial.status=="not_started":lesson_text.text+="\n保留原園區，不重發補助。"
	else:
		lesson_text.text=mentor.WHY[review_step]+"\n"+TUTORIAL.LESSONS[review_step]
		if tutorial.status=="active" and review_step==step:lesson_text.text+="\n"+tutorial.micro_progress(step)
	previous_button.visible=n>0
	next_button.visible=n<(TUTORIAL.ORDER.size()-1 if completed else tutorial.ordinal(tutorial.step))
	previous_button.disabled=n==0
	next_button.disabled=n>=(TUTORIAL.ORDER.size()-1 if completed else tutorial.ordinal(tutorial.step))
	next_button.text="回顧下一步"
	practice_button.text="一起去" if n==0 and not completed else "繼續操作" if tutorial.status in ["active","paused","skipped"] else "開始操作" if not completed else "返回園區"
	catalog_button.visible=review_step==4
	replan_button.visible=not completed and tutorial.status!="not_started" and tutorial.target_uid<0 and tutorial.ordinal(tutorial.step)>=tutorial.ordinal(5)
	if not tutorial.opening.is_empty():
		if first.reviewing:
			lesson_title.text="進階 · %d/17  "%(n+1)+TUTORIAL.TITLES[review_step]
			lesson_text.text=mentor.WHY[review_step]+"\n"+TUTORIAL.LESSONS[review_step]
			next_button.visible=n<16
			next_button.disabled=n>=16
			practice_button.text="回園區"
		else:
			var group:int=first.chapter(tutorial.step)
			lesson_title.text="林伯 · %d/5 "%(group+1)+first.TITLES[group] if not completed else "林伯 · 赤狐搬來了"
			lesson_text.text=["我林伯啦。先陪我餵水豚，別急著蓋房子。\n讀提示時暫停，照護時走。跳過即正常營運。","看病不能拖，掃地也不能省。\n點患病 → 獸醫中心 → 診療。康復後請清潔員。","別把飼養員也擋在外頭啦。\n建造 → 道路圍欄 → 步道、圍欄、大門。每步先走六秒再停。","忙了一天，有沒有剩得翻帳本才曉得。\n經營 → 帳本 → 報表。","要接狐狸，總得先替牠鋪床吧。\n棲地 → 設施，備妥後到動物 → 市場。"][group] if not completed else "瞧，狐狸搬來了。水豚那頭的草也別忘了。\n原區用底部補料。新家從棲地補肉。回園恢復正常時間。"
			previous_button.hide()
			next_button.hide()
			practice_button.text="一起去" if tutorial.step==0 else "回園區" if completed else "繼續操作"
	context_review.visible=not tutorial.contexts.is_empty()
	context_button.text="情境提示 開" if tutorial.contextual_enabled else "情境提示 關"
	refresh_button()

func manual_step(direction: int):
	if modal!="help":return
	var max_pos:int=TUTORIAL.ORDER.size()-1 if first.reviewing or tutorial.status=="completed" else tutorial.ordinal(tutorial.step)
	review_step=TUTORIAL.ORDER[clampi(tutorial.ordinal(review_step)+direction,0,max_pos)]
	update_lesson()

func open_academy(key:String=""):
	if modal=="help":close_help()
	if is_instance_valid(academy):academy.open(key)

func open_assistant_detail():
	if care.showing:
		care.close()
		return
	if first.active():open_help();return
	var key:String=academy.primary() if is_instance_valid(academy) else ""
	if not key.is_empty():open_academy(key)
	else:open_help()

func restart():
	if not tutorial.opening.is_empty():
		first.reviewing=true
		review_step=0
		update_lesson()
		return
	if tutorial.status=="not_started":tutorial.start()
	else:tutorial.restart()
	review_step=maxi(0,tutorial.step)
	update_lesson()
	park.persist()

func practice():
	if first.reviewing:close_help();return
	if modal=="help" and not tutorial.opening.is_empty() and tutorial.status=="completed" and park.market.active:
		park.market.close()

	if modal!="help": return
	if tutorial.status!="completed":
		tutorial.start()
		if tutorial.course_manual:tutorial.course_active="";tutorial.course_manual=false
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
	if not tutorial.contextual_enabled:
		tutorial.context_message=""
		if is_instance_valid(academy):academy.notice_key=""
	update_lesson()
	park.persist()

func replan():
	if tutorial.target_uid>=0 or tutorial.status=="completed":return
	if tutorial.choose_plot():
		if tutorial.ordinal(tutorial.step)>=tutorial.ordinal(5):tutorial.step=5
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
	if first.active():
		first.advance()
		update_guidance()
		return
	var previous:int=tutorial.step
	if tutorial.opening.is_empty() and modal.is_empty() and tutorial.evaluate():
		feedback_until=Time.get_ticks_msec()+2400
		var previous_chapter:int=tutorial.chapter_index(previous)
		if tutorial.status=="completed" or tutorial.chapter_index(tutorial.step)!=previous_chapter:
			chapter_feedback="完成第%d章"%[previous_chapter+1]
			tutorial.chapter_seen[previous_chapter]=true
		else:chapter_feedback="完成："+TUTORIAL.TITLES[previous]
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
	review_step=TUTORIAL.ORDER.back()
	update_lesson()

func context_check():
	if is_instance_valid(academy):
		academy.observe()
		mentor.check_needs()

func context(key:String,message:String):
	# Existing integrations retain their stored text, including older save keys.
	if not tutorial.contextual_enabled:return
	if is_instance_valid(academy) and academy.COURSES.has(key):
		academy.trigger(key,key=="vet")
		return
	if tutorial.contexts.has(key):return
	tutorial.contexts[key]=message
	tutorial.context_message=message
	tutorial.context_until=park.elapsed+20.0
	park.persist()

func learning_event(key:String,proof:String):
	if is_instance_valid(academy):academy.evidence(key,proof)

func hint()->String:
	if tutorial==null:return ""
	var course:String=academy.primary() if is_instance_valid(academy) else ""
	if not course.is_empty():
		if course=="vet" and park.crisis.closed() and park.crisis.escape.capture>0:return "捕捉隊已出動，請保持時間運行，讓動物安全返舍。"
		if course=="vet" and park.crisis.closed() and park.crisis.escape.get("repaired",false):return "門修好了。危機 → 捕捉，把動物帶回家。"
		if course=="vet" and park.crisis.closed():return "緊急閉園：先修復破損大門，再捕捉逃脫動物。"
		if course=="vet" and not park.crisis.visits.is_empty() and park.crisis.visits.size()==park.crisis.sick.size():
			return park.crisis.phase(park.population.index_of(park.crisis.visits.keys()[0]))+"，請留意動物恢復情況。"
		if course=="vet" and not park.crisis.sick.is_empty():return "患病 %d 隻：進入危機，選取病患並診療。"%park.crisis.sick.size()
		return academy.COURSES[course][4]
	if step<0:
		if park.elapsed>=tutorial.context_until:tutorial.context_message=""
		return tutorial.context_message
	var tip:=instruction()
	if not tutorial.planned and tutorial.ordinal(step)>=tutorial.ordinal(5):return "找不到建地：詳情→換建地，先整理道路旁空地。"
	if park.cash<18 or (park.build_plan.get("valid",false) and park.cash<int(park.build_plan.get("price",0))):return "資金不足：查看目標補助或等待收入。可暫停教學，不扣額外資源。"
	if step>=11 and tutorial.target_uid<0 and step>11:return "赤狐已離園，請重新引進。"
	if step in [2,3] and not park.population.records.any(func(r):return r.species=="capybara"):return "缺少水豚：可從市場補回水豚。"
	if park.crisis.closed():return "緊急閉園：先修復大門及捕捉逃脫動物。"
	if step in [13,14,15,16] and tutorial.target_valid() and park.crisis.ill(tutorial.uid_index()):return "赤狐患病：危機→獸醫，先處理疾病。"
	return tip

# Do not replace the operational readout or auto-scroll a different tool
# while the player freely explores outside the current lesson.
func main_relevant()->bool:
	if first.active():return true
	if park.crisis.active or park.research.active:return false
	if park.habitat_art.active:return step in [10,4]
	if park.market.active:return step in [11,12]
	if park.guest_mode:return step==14
	if park.staff_mode:return step in [12,13,14]
	if park.account:return step==16
	if not park.build_mode.is_empty():return step in [5,6,7,8]
	if park.habitat_mode:return step in [8,9,10]
	return true

func live_text(detail:String)->String:
	if modal.is_empty() and (care.showing or first.active()):
		return care.render()
	care.action.hide()
	assistant_progress.max_value=TUTORIAL.ORDER.size()
	assistant_detail.text="詳情"
	var course:String=academy.primary() if is_instance_valid(academy) else ""
	var main:bool=step>=0 and course.is_empty()
	var assist:bool=main or not course.is_empty()
	if not is_instance_valid(assistant_detail):return detail
	assistant_row.visible=assist and modal.is_empty()
	assistant_progress.visible=main
	if modal.is_empty():
		var instruction_text:String=mentor.present(course)
		if main:assistant_progress.value=tutorial.ordinal(step)
		if not instruction_text.is_empty():
			if mentor.alert!="":return detail
			return instruction_text
	if main:
		if not main_relevant():
			assistant_section.text="下一步："+TUTORIAL.TITLES[step]
			mentor.speech.text="先忙你的，等會兒再一起做。"
		return detail
	if not course.is_empty():
		assistant_section.text="林伯 · "+academy.COURSES[course][1]
		var urgent:bool=course=="vet" and (park.crisis.closed() or not park.crisis.sick.is_empty())
		if urgent:assistant_section.text="林伯 · 緊急營運"
		return hint()+"
"+(park.crisis.details().split("
")[0] if urgent else academy.COURSES[course][5])
	if is_instance_valid(academy) and Time.get_ticks_msec()<academy.completion_until and modal.is_empty():
		return "✓ "+academy.completion+"｜"+detail
	if tutorial.status=="completed" and Time.get_ticks_msec()<feedback_until:return "✓ 主線教學完成｜"+detail
	var old:=hint()
	return old+"｜"+detail if not old.is_empty() else detail

func recovery(detail:String)->String:
	if step in [5,6,7] and (park.build_end_selected or park.build_mode=="gate") and not park.build_plan.get("valid",false) and not park.build_plan.is_empty():
		if step==6 and park.build_plan.get("items",[]).is_empty():return "這一段沒接起來。先點 1，再點 2。"
		return "位置不合：保護區／地形／重疊；取消後依亮點重選。"
	if step==8 and park.facility_mode and tutorial.in_home(park.habitat_target):
		var k:String="food" if tutorial.facility("food")==null else "water" if tutorial.facility("water")==null else "rest"
		if not park.facility_valid(k) and not park.welfare.facilities.has(park.habitat_target):
			return "空格或資金不足：選另一亮起空格，檢查剩餘現金。"
	if step==10 and not park.habitat_art.pending.is_empty():
		if tutorial.in_home(park.habitat_art.target) and not park.habitat_art.free_cell(park.habitat_art.target):return "位置衝突：選亮起空格或取消重選。"
		if park.cash<park.habitat_art.ITEMS[park.habitat_art.pending][1]:return "資金不足，等待收入後再確認。"
	if step==11 and park.market.active and not park.market.picking and not park.market.status.is_empty():return park.market.status
	if step>=13 and step<=16 and tutorial.target_valid() and not tutorial.healthy():return tutorial.remaining_stable()
	return ""

func instruction()->String:
	match step:
		0:
			for pair in [[1,"拖曳園區"],[2,"雙指縮放"],[4,"點旋轉"],[8,"點全園"]]:
				if (tutorial.camera_bits & pair[0])==0:return pair[1]
		1:return "選近側食槽。" if park.preview<0 else "確認建造食槽（60 元）。"
		2:return "補料（12 元）。" if park.stock<=0 else "等待水豚實際進食；可用 3x。"
		3:return "點水豚查看七項福利。"
		4:return "點詳情，再開啟赤狐百科。"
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
			var kind:String="food" if tutorial.facility("food")==null else "water" if tutorial.facility("water")==null else "rest"
			if not park.facility_valid(kind):return "點亮起的空格，換一個可建位置。"
			return "點建造"+{"food":"大食槽","water":"水槽","rest":"休息區"}[kind]+"。"
		9:
			if not park.habitat_mode:return "開啟棲地。"
			var food:Variant=tutorial.facility("food")
			var water:Variant=tutorial.facility("water")
			if food!=null and park.habitat_meat.get(food,0)<=0:
				if park.facility_mode:return "返回棲地。"
				if not tutorial.in_home(park.habitat_target):return "點選新棲地。"
				return "補肉（18 元）。"
			if water!=null:
				if not park.facility_mode:return "點設施，選取水槽。"
				if park.habitat_target!=water:return "點亮起的水槽。"
				return "補水。"
			return "先建水槽。"
		10:
			if not park.habitat_art.active:return "返回後點造景。"
			var needed:String="tree" if not tutorial.deco("tree") else "shelter" if not tutorial.deco("shelter") else "log"
			var category:=2 if needed!="log" else 1
			if not park.habitat_art.pending.is_empty():
				if park.habitat_art.pending!=needed:return "先取消目前預覽，再選需要的造景。"
				if not tutorial.in_home(park.habitat_art.target) or not park.habitat_art.free_cell(park.habitat_art.target):return "點亮起的空格。"
				return "確認放置"+park.habitat_art.ITEMS[needed][0]+"。"
			if park.habitat_art.category!=category:return "切換分類至"+park.habitat_art.LABELS[category]+"。"
			return "選擇"+park.habitat_art.ITEMS[needed][0]+"。"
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
		13:
			if not tutorial.evidence.has("food"):return "等待赤狐實際進食；檢查肉類庫存。"
			if not tutorial.evidence.has("water"):return "等待赤狐飲水；保持水槽可用。"
			if not tutorial.evidence.has("rest"):return "等待赤狐進入休息區。"
			return "等待飼養員完成一項照護；可用 3x。"
		14:return "等遊客親眼看見赤狐；保持道路及視線暢通。"
		15:return "保持福利 70% 及安全健康，持續 30 秒。" if tutorial.healthy() else tutorial.remaining_stable()
		16:
			if not tutorial.ledger_viewed:return "點報表，查看營運收支。" if park.account else "開啟帳本。"
			if not tutorial.management_viewed:return "返回園區，再開啟管理。" if park.account else "管理→棲地或遊客，確認經營成果。"
			return tutorial.remaining_stable()
	return ""

func yes(key:String)->String:
	return "✓" if tutorial.evidence.has(key) else "−"

func locate():
	if step<5 or not tutorial.planned:return
	# Focus the exact next real target in the exposed scene, not underneath
	# the HUD. The camera itself remains the same freely movable camera.
	park.selected=-1
	park.camera_control.center=park.construction.cell_world(tutorial.origin+Vector2i.ONE)
	park.camera_control.overview_size=12.0
	park.set_view(false)
	park.refresh()
	fit_guidance_points()
	fit_guidance_points.call_deferred()

func fit_guidance_points():
	if step<5 or not tutorial.planned or not modal.is_empty() or park.watching:return
	var points:Array=expected_points()
	# Fit all four sides, so the next pair stays reachable after confirming an edge.
	if step in [6,7,8,9,10,11,12]:
		for corner:Vector2i in tutorial.corners_at(tutorial.origin).slice(0,4):
			points.append(park.construction.vertex_world(corner))
	if points.is_empty():points=[park.construction.cell_world(tutorial.origin+Vector2i.ONE)]
	var center:=Vector3.ZERO
	for pt:Vector3 in points:center+=pt
	center/=float(points.size())
	var extent:Vector2=park.get_viewport().get_visible_rect().size
	var top:Control=park.ui.get_child(0)
	var bottom:Control=park.ux.bottom
	var min_y:float=top.get_global_rect().end.y+25
	var max_y:float=bottom.get_global_rect().position.y-23
	if max_y<=min_y:return
	var camera_control:RefCounted=park.camera_control
	camera_control.center=center
	camera_control.overview_size=12.0
	for i in 3:
		camera_control.apply_overview()
		var lo:=Vector2(INF,INF)
		var hi:=Vector2(-INF,-INF)
		for pt:Vector3 in points:
			var screen:Vector2=park.camera.unproject_position(pt+Vector3.UP*.3)
			lo=lo.min(screen);hi=hi.max(screen)
		var span:=hi-lo
		var factor:=maxf(1.0,maxf(span.x/maxf(1.0,extent.x-92),span.y/maxf(1.0,max_y-min_y)))
		if factor<=1.01:
			camera_control.pan(Vector2(extent.x*.5,(min_y+max_y)*.5)-(lo+hi)*.5)
			break
		camera_control.overview_size=minf(60.0,camera_control.overview_size*factor*1.05)

func expected_points()->Array:
	if first.active() and step in [3,12]:return []
	if step==3 and not park.animals.is_empty():
		for i in park.animals.size():
			if park.population.records[i].species=="capybara":return [park.animals[i].global_position+Vector3.UP*.6]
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
		9:
			var food:Variant=tutorial.facility("food")
			var water:Variant=tutorial.facility("water")
			if food!=null and park.habitat_meat.get(food,0)<=0:return [m.cell_world(food)]
			if water!=null:return [m.cell_world(water)]
			return []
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
		if not park.habitats.regions[id].entries.has(c) and not park.welfare.facilities.has(c) and not park.habitat_art.items.has(c) and not park.habitat_food.has(c) and not park.habitat_meat.has(c) and not park.wetland.props.has(c) and not park.aviary.props.has(c) and not park.aquarium.occupied(c) and not park.habitat_eucalyptus.has(c) and not park.specialist_food.values().any(func(supply):return supply.has(c)) and park.construction.flat_cell(c):return c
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
		var group:="tree" if not tutorial.deco("tree") else "shelter" if not tutorial.deco("shelter") else "log"
		if not park.habitat_art.pending.is_empty():
			if park.habitat_art.pending!=group:return "取消"
			return "確認" if tutorial.in_home(park.habitat_art.target) and park.habitat_art.free_cell(park.habitat_art.target) else ""
		var category:=2 if group!="log" else 1
		return ("樹木" if group=="tree" else "遮蔭棚" if group=="shelter" else "氣味木") if park.habitat_art.category==category else park.habitat_art.LABELS[park.habitat_art.category]
	if park.habitat_mode:
		if step==8:
			if not tutorial.in_home(park.habitat_target):return ""
			if not park.facility_mode:return "設施"
			return "大食槽" if tutorial.facility("food")==null else "水槽" if tutorial.facility("water")==null else "休息區"
		if step==9:
			var food:Variant=tutorial.facility("food")
			if food!=null and park.habitat_meat.get(food,0)<=0:return "返回棲地" if park.facility_mode else "補肉" if tutorial.in_home(park.habitat_target) else ""
			return "補水" if park.facility_mode and park.habitat_target==tutorial.facility("water") else "設施" if not park.facility_mode else ""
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
		2:return "補料" if park.stock<=0 else "3x" if park.clock.speed<3 else ""
		3:return "查看個體"
		4:return "詳情"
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

# A tap on a floating flag targets its base on the ground.
func marker_tap(pos:Vector2)->Vector2:
	if step<5 or step>12 or not is_instance_valid(world_markers) or not world_markers.visible:return pos
	if step<=7 and park.build_mode!=["path","fence","gate"][step-5]:return pos
	if step in [8,9] and not park.habitat_mode:return pos
	if step==10 and not park.habitat_art.active:return pos
	if step==11 and not park.market.picking:return pos
	if step==12 and not park.staff_mode:return pos
	var best:=20.
	var ground:=pos
	for flag in world_markers.get_children():
		var dist:float=park.camera.unproject_position(flag.position).distance_to(pos)
		if dist<best:
			ground=park.camera.unproject_position(flag.position-Vector3.UP*.3)
			best=dist
	return ground

func update_guidance():
	if not first:return
	var course:String=academy.primary() if is_instance_valid(academy) else ""
	if first.active() or care.showing:course=""
	var active:bool=not care.showing and step>=0 and modal.is_empty() and course.is_empty() and mentor.alert.is_empty() and main_relevant()
	var bank:bool=first.active() and modal=="finance" and park.cash<first.cost() and park.economy.eligible(0)
	var modal_target:bool=bank or not first.active() and course.is_empty() and (step==4 and modal in ["help","gallery"] or step==16 and modal=="management")
	var course_target:bool=not course.is_empty() and modal not in ["academy","help"]
	update_modal_course(course)
	locate_button.hide()
	for b in park.speed_buttons:b.custom_minimum_size.x=48
	world_markers.visible=active
	if not active and not modal_target and not course_target:
		last_highlight=""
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
			mark.modulate=Color("ffdf81")
			mark.outline_size=14
			mark.outline_modulate=Color("184237")
			mark.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			mark.no_depth_test=true
			world_markers.add_child(mark)
			mark.position=points[j]+Vector3.UP*.3
	var caption:String="" if first.active() else academy.caption(course) if course_target else target_caption() if active else "赤狐百科" if modal=="help" else "返回園區" if modal=="gallery" else "返回" if tutorial.management_viewed else "棲地"
	if (active or (course_target and modal.is_empty())) and not first.active() and not caption.is_empty():park.ux.reveal(caption)
	var scope:Node=park.ui if modal.is_empty() else modal_panel()
	var b:Button=find_button(scope,caption) if scope!=null and not caption.is_empty() else null
	if bank:b=park.finance.tabs.get_child(4) if park.finance.tab!=4 else find_button(park.finance.listing,"申請")
	if active and first.active():
		var a:Array=mentor.lesson()
		var target:Variant=a[2] if a.size()>2 else null
		caption=""
		b=null
		if target is Button:b=target
		elif target is String and target!="":
			for item in park.buttons.get_children():
				if item is Button and item.is_visible_in_tree() and not item.disabled and str(item.get_meta("base_title",item.text)).begins_with(target):
					b=item
					break
	if b==null and scope==park.ui and not caption.is_empty():
		# Point at the tool entrance without opening a drawer over an unrelated task.
		if caption=="3x":b=park.ux.pace_key
		elif caption in ["旋轉","全園"]:
			for tool in park.ux.tools_row.get_children():
				if tool is Button and tool.tooltip_text==caption:b=tool
		elif caption=="自由建造" and park.ux.cat_scroll.is_visible_in_tree():b=park.ux.category_buttons.build
		else:
			for tool in park.ux.drawer.get_children():
				if tool is Button and tool.text.begins_with(caption):
					b=park.ux.sections.get_child(park.ux.tool_section(tool)) if park.ux.settings_open else park.ux.setting_button
					break
	if b==null:
		outline.hide()
		arrow.hide()
		last_highlight=""
		return
	var scroll:Node=b.get_parent()
	while scroll!=null and not scroll is ScrollContainer:scroll=scroll.get_parent()
	var token:=str(b.get_instance_id())
	if last_highlight!=token:layout_frames=2
	last_highlight=token
	highlighted=b
	highlight_scroll=scroll
	align_highlight()

# A parent container can move the target without resizing the button.
func _process(_delta:float):
	# Wait for layout inside this node's lifetime. No coroutine survives a park change.
	if not is_instance_valid(outline):return
	if layout_frames>0 and last_highlight!="" and is_instance_valid(highlighted):
		layout_frames-=1
		if is_instance_valid(highlight_scroll) and highlight_scroll.is_ancestor_of(highlighted):
			highlight_scroll.ensure_control_visible(highlighted)
		align_highlight()
	elif outline.visible:align_highlight()

func align_highlight():
	if not is_instance_valid(highlighted) or not highlighted.is_visible_in_tree():
		outline.hide()
		arrow.hide()
		return
	var rect:=highlighted.get_global_rect()
	if is_instance_valid(highlight_scroll):rect=rect.intersection(highlight_scroll.get_global_rect())
	if rect.size.x<12 or rect.size.y<10:
		outline.hide()
		arrow.hide()
		return
	outline.position=rect.position
	outline.size=rect.size
	outline.show()
	var bounds:=park.get_viewport().get_visible_rect()
	arrow.position=Vector2(clampf(rect.get_center().x-10,0,bounds.size.x-22),maxf(0,rect.position.y-23))
	arrow.show()

func modal_panel()->Control:
	match modal:
		"help": return help_panel
		"gallery": return gallery
		"management": return park.management.panel
		"finance":return park.finance.panel
		"build_tools":return park.builder.panel
	return null

func update_modal_course(key:String):
	if not is_instance_valid(course_modal_note):return
	var panel:Control=modal_panel()
	var host:Node=panel.get_child(0) if panel!=null and modal not in ["help"] else null
	if not key.is_empty() and host is VBoxContainer:
		if course_note_parent!=host:
			if course_modal_note.get_parent()!=null:course_modal_note.get_parent().remove_child(course_modal_note)
			host.add_child(course_modal_note)
			# Keep fixed navigation under the player's finger as hints appear.
			var slot:=1
			if modal=="management":slot=park.management.scroll.get_index()
			elif modal=="finance":slot=park.finance.scroll.get_index()
			host.move_child(course_modal_note,mini(slot,host.get_child_count()-1))
			course_note_parent=host
		course_modal_note.text="林伯 · "+academy.COURSES[key][4]
		course_modal_note.show()
	else:course_modal_note.hide()

func set_catalog_mode(value: bool):
	encyclopedia_mode=value
	card_scroll.visible=not value and not gallery_row.vertical
	encyclopedia_selector.visible=true
	catalog_filter.select(0)
	catalog_search.text=""
	refresh_catalog_filter()
	encyclopedia_scroll.visible=value
	gallery_title.text="物種百科" if value else "動物觀察室"

func catalog_unlocked(key:String)->bool:
	return key not in preload("res://ParkResearch.gd").LOCKED if park.preview_session else park.research.unlocked(key)

func refresh_catalog_filter():
	encyclopedia_selector.clear()
	for k in SPECIES:
		if CATALOG.matches(k,catalog_filter.selected,catalog_search.text,catalog_unlocked(k)):
			encyclopedia_selector.add_icon_item(CATALOG.thumbnail(k),SPECIES[k].name)
			encyclopedia_selector.set_item_metadata(encyclopedia_selector.item_count-1,k)
	for i in encyclopedia_selector.item_count:
		if encyclopedia_selector.get_item_metadata(i)==species:
			encyclopedia_selector.select(i)
			return
	encyclopedia_selector.select(-1)
	encyclopedia_selector.text="請選物種" if encyclopedia_selector.item_count else "無結果"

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
	var climate_profile:Dictionary=preload("res://ParkClimateProfiles.gd").profile(key) if park.preview_session else park.climate.profiles[key]
	text+="氣候適應（遊戲值） %.0f–%.0f°C｜濕度偏好 %.0f%%｜遮蔭需求 %.0f%%\n"%[climate_profile.low,climate_profile.high,climate_profile.humidity,climate_profile.shade*100]
	if key in CATALOG.PHASE242:
		text+="偏好溫度（遊戲值） %d°C｜冷暖區可調整局部適合度\n"%CATALOG.preferred_temperature(key)
		text+="保育重點（遊戲化）："+CATALOG.CONSERVATION_FOCUS[key]+"\n"
	if key in CATALOG.PHASE243+["great_white_pelican","white_stork"]:
		var water:Array=preload("res://ParkWetland.gd").PROFILES[key]
		text+="水域深度 %.1f–%.1f m｜理想水格 %d（遊戲值）\n"%[water[0],water[1],water[4]]
	if key in CATALOG.PHASE244:
		var f:Array=CATALOG.FLIGHT[key]
		text+="翼展 %.1f m｜屋頂 %.1f m｜飛行體積 %.0f m³（遊戲值）\n"%[f[0],f[1],f[2]] if f[0]>0 else "不具飛行能力｜夜行地面覓食\n"
		if key in CATALOG.PTEROSAURS:text+="翼膜、骨架及化石為已知證據；飛行、社交、繁殖數值是遊戲化推測。\n"
	if CATALOG.EXHIBIT.has(key):
		var ex:Dictionary=CATALOG.EXHIBIT[key]
		text+="%s｜%.0f°C / %.0f%% RH（遊戲值）｜%s｜%s\n"%[preload("res://ParkRainforest.gd").TYPES[ex.box][0],ex.temperature,ex.humidity,"日行" if ex.activity=="day" else "夜行",{"climb":"攀爬","crawl":"爬行","slither":"蜿蜒","hop":"跳躍"}[ex.motion]]
	if CATALOG.MARINE.has(key):
		var marine:Dictionary=CATALOG.MARINE[key]
		text+="海水 %.0f‰｜水溫 %.0f°C｜水深 %.1f m｜游泳體積 %.0f m³（遊戲值）\n"%[marine.salinity,marine.temperature,marine.depth,marine.volume]
		text+=("需定期換氣｜" if marine.air else "全水域活動｜")+("需休息／產卵岸" if marine.shore else "不應移動到陸地")+"\n"
		if key in CATALOG.MARINE_REPTILES:text+="化石支持其類群水中胎生；此物種繁殖、游泳及社交細節為遊戲化推測。\n"
		if key=="moon_jelly":text+="水母以水中幼體與水螅期簡化為遊戲繁殖週期。\n"
	var meta:Dictionary=CATALOG.META.get(key,{})
	if not meta.is_empty():text=meta.english+"｜"+meta.scientific+"\n"+meta.region+"\n"+text
	text+="價格 %d｜面積 %d｜建議空間 %d｜%s\n"%[SPECIES[key].price,SPECIES[key].area,SPECIES[key].space,"已解鎖" if catalog_unlocked(key) else "未解鎖"]
	var index: int=-1 if park.preview_session else park.population.index_of(encyclopedia_uid)
	if index>=0 and park.population.records[index].species==key:
		text+="\n目前個體｜"+park.population.description(index)+"・"+park.brains[index].personality+"\n"
		var log:Array=park.animals[index].get_meta("behavior_log",[])
		var recent:PackedStringArray=[]
		for event in log.slice(maxi(0,log.size()-3)):
			var label:String=preload("res://ParkAnimalExpression.gd").LABELS.get(str(event.clip).trim_prefix("p31_"),"")
			recent.append(str(event.label) if label.is_empty() else label)
		if not recent.is_empty():text+=" → ".join(recent)+"\n"
		text+=park.ecology.advice(index)+"\n"+park.population.genetic_text(index)+"\n"
		var family: Dictionary=park.population.family(encyclopedia_uid)
		text+="父母："+("血統未知" if family.parents.is_empty() else "、".join(family.parents.map(func(uid):return str(uid))))+"｜動物→繁殖 查看完整血統\n"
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

var model_cache:Dictionary={}
var request_id:=0

func request_model(key:String):
	request_id+=1
	var token:=request_id
	if not model_cache.has(key) and key!=species and DisplayServer.get_name()!="headless":
		gallery_label.text="載入中 · "+SPECIES[key].name
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
	if token==request_id and modal=="gallery":select_dino(key)

func reset_view():
	angle=.85
	elevation=.35
	if CATALOG.MARINE.has(species):
		var view:=preload("res://ParkCatalogWater.gd").angle(species)
		angle=view.x
		elevation=view.y
	gallery_gesture.reset()
	magnification=1.
	frame_model()

func select_dino(key: String):
	if modal!="gallery" or not SPECIES.has(key): return
	request_id+=1
	if is_instance_valid(gallery_model):
		gallery_model.hide()
		gallery_model.process_mode=Node.PROCESS_MODE_DISABLED
		model_cache[species]=gallery_model
	species=key
	if encyclopedia_mode and key=="fox" and tutorial!=null and tutorial.status=="active": tutorial.encyclopedia=true
	if encyclopedia_mode and key in CATALOG.PREHISTORIC:learning_event("dinosaur","百科："+SPECIES[key].name)
	for i in encyclopedia_selector.item_count:
		if encyclopedia_selector.get_item_metadata(i)==key:encyclopedia_selector.select(i)
	if encyclopedia_mode:update_catalog(key)
	if model_cache.has(key):
		gallery_model=model_cache[key]
		model_cache.erase(key)
		gallery_model.process_mode=Node.PROCESS_MODE_INHERIT
		gallery_model.show()
	else:
		gallery_model=park.create_animal_visual(gallery_root,1.0,key)
	while model_cache.size()>2:
		var oldest:String=model_cache.keys()[0]
		model_cache[oldest].free()
		model_cache.erase(oldest)
	clip="idle"
	gallery_water.visible=CATALOG.MARINE.has(key)
	reset_view()
	for k in gallery_cards:
		gallery_cards[k].disabled=k==key
	frame_model()
	for b in water_buttons:b.visible=species in CATALOG.PHASE243 or species in ["capybara","hippo","tapir","great_white_pelican","white_stork"]
	for b in flight_buttons:b.visible=gallery_model.get_meta("animation_player").has_animation(b.get_meta("clip"))
	gesture_selector.clear()
	gesture_selector.add_item("專屬動作")
	gesture_selector.set_item_metadata(0,"")
	for action in preload("res://ParkAnimalExpression.gd").LABELS:
		var name:String="p31_"+action
		if gallery_model.get_meta("animation_player").has_animation(name):
			gesture_selector.add_item(preload("res://ParkAnimalExpression.gd").LABELS[action])
			gesture_selector.set_item_metadata(gesture_selector.item_count-1,name)
	var popup:=motion_menu.get_popup()
	popup.clear()
	var player:AnimationPlayer=gallery_model.get_meta("animation_player")
	for action in MOTION_LABELS:
		if player.has_animation(action):
			popup.add_item(MOTION_LABELS[action])
			popup.set_item_metadata(popup.item_count-1,action)
	gesture_selector.select(0)
	gesture_selector.visible=gesture_selector.item_count>1
	play_clip("idle")

func frame_model():
	if not is_instance_valid(gallery_model) or not gallery_camera.is_inside_tree():return
	var direction:=Vector3(cos(angle)*cos(elevation),sin(elevation),sin(angle)*cos(elevation))
	preload("res://ParkCatalogCamera.gd").frame(gallery_camera,species,clip,direction,magnification)

func _input(e:InputEvent):
	if modal!="gallery" or not (e is InputEventScreenTouch or e is InputEventScreenDrag):return
	if gallery_gesture.touches.has(e.index) or (e is InputEventScreenTouch and e.pressed and (not gallery_gesture.touches.is_empty() or gallery_holder.get_global_rect().has_point(e.position))):
		gallery_input(e)
		get_viewport().set_input_as_handled()

func _notification(what:int):
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED] and gallery_gesture:gallery_gesture.reset()

func gallery_input(e: InputEvent):
	if modal!="gallery": return
	gallery_gesture.handle(e,func(_at):pass,orbit_drag,func(factor):zoom(1.0/factor),gallery_pair)

func gallery_pair(factor:float,turn:float):
	angle=wrapf(angle-turn,-PI,PI)
	zoom(1.0/factor)

func orbit_drag(delta: Vector2):
	angle-=delta.x*.012
	elevation=clampf(elevation+delta.y*.008,.045,1.43)
	frame_model()

func turn(direction: int):
	angle+=float(direction)*PI/4
	frame_model()

func zoom(factor: float):
	magnification=clampf(magnification*factor,.65,1.27)
	frame_model()

const MOTION_LABELS={"idle":"待機","walk":"行走","eat":"進食","run":"奔跑","drink":"飲水","rest":"休息","alert":"警戒","social":"社交","forage":"覓食","swim":"游泳","dive":"潛水","wade":"涉水","bask":"曬背","water_forage":"水中覓食","bottom_walk":"水底推進","takeoff":"起飛","flap":"拍翅","glide":"滑翔","land":"降落","perch":"停棲","court":"求偶","nest":"築巢","climb":"攀爬","hop":"跳躍","slither":"蜿蜒","hide":"隱藏"}

func play_clip(name: String):
	if not is_instance_valid(gallery_model): return
	var player: AnimationPlayer=gallery_model.get_meta("animation_player")
	if not player.has_animation(name): return
	clip=name
	gallery_floor.visible=not CATALOG.MARINE.has(species) and not name in ["flap","glide","takeoff","land"]
	frame_model()
	player.play(name,.15)
	player.speed_scale=preload("res://ParkAnimalMotion.gd").playback_rate(name)
	var source: String=gallery_model.get_meta("motion_sources").get(name,"derived")
	var source_label: String={"native":"原生動作","procedural":"自製動作","derived":"補製動作","walk_variant":"延伸動作","authored":"原創骨架動作","authored_gesture":"原創骨架動作"}.get(source,"")
	gallery_label.text="%s｜%s｜%s｜%s"%[SPECIES[species].name,CATALOG.diet_label(species),MOTION_LABELS.get(name,preload("res://ParkAnimalExpression.gd").LABELS.get(name.trim_prefix("p31_"),name)),source_label]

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
	request_id+=1
	for model in model_cache.values():model.free()
	model_cache.clear()
	gallery_gesture.reset()
	modal=""
	resume_from_modal()
	park.refresh()

func adapt(extent:Vector2):
	if is_instance_valid(academy):academy.adapt()
	if gallery_row==null:return
	var narrow:=extent.x<650 and extent.y>extent.x
	gallery_header.vertical=narrow
	gallery_row.vertical=narrow
	gallery_title.visible=extent.x>=730 or narrow
	gallery_title.custom_minimum_size.x=150 if not narrow and gallery_title.visible else 0
	gallery_stage.size_flags_vertical=Control.SIZE_EXPAND_FILL
	gallery_stage.size_flags_stretch_ratio=1.14
	gallery_holder.custom_minimum_size=Vector2(160,110 if narrow or extent.y<380 else 150)
	card_box.custom_minimum_size.x=0 if narrow else 140
	card_scroll.visible=not encyclopedia_mode and not narrow
	encyclopedia_scroll.custom_minimum_size.x=0 if narrow else 260
	encyclopedia_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL
