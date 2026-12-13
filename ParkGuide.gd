extends Node
## Optional hands-on onboarding and a read-only dinosaur model viewer.
const SPECIES=preload("res://ParkSpecies.gd").DATA
const DINOS=["triceratops","apatosaurus","brachiosaurus","stegosaurus","trex","raptor","parasaurolophus","spinosaurus"]
const STEPS=[
	["操作鏡頭","拖曳畫面移動園區；雙指縮放，或使用旋轉按鈕。試試近看動物。"],
	["建造食槽","返回園區，點選近側食槽，再按確認。花費 60 元。"],
	["補充飼料","點選補料，花費 12 元取得 3 份飼料；讓水豚自行前往進食。"],
	["查看動物","點選水豚或下方動物按鈕，查看福利、健康、年齡及行為。"],
	["擴建園區","開啟市場。選物種後可用快建建立封閉棲地，或自由建造步道及圍欄。"],
	["研究恐龍","開啟研究。建造研究室及孵化中心，探勘化石、解析 DNA，再孵化恐龍。"],
	["管理收入","開啟帳本查看收入及支出；票價、餐飲、員工和動物照護都會影響經營。"]
]
var park: Node
var step:=-1 # -1 completed or intentionally dismissed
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

func make_button(parent: Control,caption: String,action: Callable,min_width:=64) -> Button:
	var btn:=Button.new()
	btn.text=caption
	btn.custom_minimum_size=Vector2(min_width,34)
	btn.pressed.connect(action)
	parent.add_child(btn)
	return btn

func build_ui(header: HBoxContainer):
	help_button=make_button(header,"教學",open_help)
	dino_button=make_button(header,"恐龍測試",open_gallery,86)
	park.ui.add_child(help_panel)
	help_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	help_panel.offset_left=8
	help_panel.offset_top=8
	help_panel.offset_right=-8
	help_panel.offset_bottom=-8
	var center:=CenterContainer.new()
	help_panel.add_child(center)
	var col:=VBoxContainer.new()
	col.custom_minimum_size=Vector2(470,0)
	col.add_theme_constant_override("separation",14)
	center.add_child(col)
	lesson_title.add_theme_font_size_override("font_size",24)
	lesson_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(lesson_title)
	lesson_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	lesson_text.custom_minimum_size=Vector2(470,84)
	lesson_text.add_theme_font_size_override("font_size",19)
	col.add_child(lesson_text)
	var row:=HBoxContainer.new()
	row.alignment=BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	previous_button=make_button(row,"上一步",manual_step.bind(-1))
	next_button=make_button(row,"下一步",manual_step.bind(1))
	practice_button=make_button(row,"開始操作",practice,104)
	make_button(row,"略過教學",dismiss,104)
	make_button(col,"重新開始",restart)
	help_panel.hide()
	build_gallery()
	refresh_button()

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
	col.add_child(header)
	var title:=gallery_title
	title.text="恐龍測試｜自由觀察，不影響園區"
	title.add_theme_font_size_override("font_size",20)
	title.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(encyclopedia_selector)
	encyclopedia_selector.custom_minimum_size.x=140
	for key in SPECIES: encyclopedia_selector.add_item(SPECIES[key].name)
	encyclopedia_selector.item_selected.connect(func(i): select_dino(SPECIES.keys()[i]))
	encyclopedia_selector.hide()
	make_button(header,"返回園區",close_gallery,96)
	var row:=HBoxContainer.new()
	row.size_flags_vertical=Control.SIZE_EXPAND_FILL
	col.add_child(row)
	var cards:=card_box
	cards.custom_minimum_size.x=140
	row.add_child(cards)
	for key in DINOS:
		var b:=make_button(cards,SPECIES[key].name,select_dino.bind(key),130)
		b.custom_minimum_size.y=29
		b.size_flags_vertical=Control.SIZE_EXPAND_FILL
		gallery_cards[key]=b
	var stage:=VBoxContainer.new()
	stage.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	row.add_child(stage)
	var holder:=SubViewportContainer.new()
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
	col.add_child(tools)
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
	gallery.hide()

func refresh_button():
	if is_instance_valid(help_button):
		help_button.text="教學 %d/%d"%[step+1,STEPS.size()] if step>=0 else "教學"

func pause_for_modal():
	saved_speed=park.clock.speed
	old_market_update=park.market.preview_view.render_target_update_mode
	park.market.preview_view.render_target_update_mode=SubViewport.UPDATE_DISABLED

func resume_from_modal():
	park.market.preview_view.render_target_update_mode=old_market_update
	park.set_speed(saved_speed)

func open_help():
	if not modal.is_empty(): return
	if step<0: step=0
	pause_for_modal()
	modal="help"
	park.set_speed(0)
	help_panel.show()
	update_lesson()

func update_lesson():
	if step<0:
		lesson_title.text="新手教學"
		lesson_text.text="教學已結束。可重新開始了解操作、建造、動物照護、研究及財務。"
		previous_button.disabled=true
		next_button.disabled=true
		practice_button.text="返回園區"
	else:
		lesson_title.text="%d / %d  %s"%[step+1,STEPS.size(),STEPS[step][0]]
		lesson_text.text=STEPS[step][1]
		previous_button.disabled=step==0
		next_button.disabled=false
		next_button.text="完成教學" if step==STEPS.size()-1 else "下一步"
		practice_button.text="開始操作"
	refresh_button()

func manual_step(direction: int):
	if modal!="help" or step<0: return
	step=maxi(0,step+direction)
	if step>=STEPS.size(): step=-1
	update_lesson()
	park.persist()

func restart():
	step=0
	update_lesson()
	park.persist()

func practice():
	if modal!="help": return
	help_panel.hide()
	modal=""
	resume_from_modal()
	park.refresh()

func dismiss():
	step=-1
	refresh_button()
	practice()
	park.persist()

func camera_action():
	if step==0 and modal.is_empty():
		advance()

func observe():
	if step<0 or not modal.is_empty(): return
	var done:=false
	match step:
		1: done=park.site>=0
		2: done=park.stock>0 or park.ledger[3]>0
		3: done=park.selected>=0
		4: done=park.market.active
		5: done=park.research.active
		6: done=park.account
	if done: advance()

func advance():
	step+=1
	if step>=STEPS.size(): step=-1
	refresh_button()
	park.persist()

func hint() -> String:
	if step<0 or not modal.is_empty(): return ""
	match step:
		0: return "教學：拖曳或旋轉鏡頭"
		1: return "教學：近側食槽 → 確認"
		2: return "教學：補料"
		3: return "教學：點選動物"
		4: return "教學：開啟市場"
		5: return "教學：開啟研究"
		6: return "教學：開啟帳本"
	return ""

func set_catalog_mode(value: bool):
	encyclopedia_mode=value
	card_box.visible=not value
	encyclopedia_selector.visible=value
	encyclopedia_scroll.visible=value
	gallery_title.text="物種百科｜遊戲生態" if value else "恐龍測試｜自由觀察，不影響園區"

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

func update_catalog(key: String):
	var p: Dictionary=preload("res://ParkSpecies.gd").ecology(key)
	var dinos: bool=key in DINOS
	var labels={"grass":"草地","jungle":"雨林","desert":"乾旱","alpine":"高地","ball":"球","log":"木樁","feeder":"覓食器"}
	var text: String="%s｜%s｜%s\n%s｜理想 %d／上限 %d\n領域 %d%%｜活動 %d%%\n攻擊傾向 %d%%｜遊客敏感 %d%%\n地表 %s｜地形 %s\n植被 %d｜水景 %d｜遮蔽 %d\n豐容 %s\n"%[SPECIES[key].name,"史前生物（遊戲推測）" if dinos else "現生動物","草食" if SPECIES[key].diet=="plant" else "肉食","群居" if p.group else "獨居",p.ideal,p.max_group,roundi(p.territory*100),roundi(p.activity*100),roundi(p.aggression*100),roundi(p.sensitivity*100),"／".join(p.biomes.map(func(k):return labels[k])),"平坦" if p.slope=="flat" else "起伏",p.trees,p.ponds,p.shelter,"／".join(p.enrich.map(func(k):return labels[k]))]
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
	if modal!="gallery" or not SPECIES.has(key) or (not encyclopedia_mode and key not in DINOS): return
	if is_instance_valid(gallery_model): gallery_model.free()
	species=key
	if encyclopedia_mode:
		encyclopedia_selector.select(SPECIES.keys().find(key))
		update_catalog(key)
	angle=.85
	elevation=.35
	gallery_gesture.reset()
	magnification=1.0
	gallery_model=park.create_animal_visual(gallery_root,1.0,key)
	var h: float=maxf(.45,float(gallery_model.get_meta("focus_height",.45)))
	focus=Vector3(0,h,0)
	base_size=maxf(h*2.9,float(SPECIES[key].length)*.86)
	for k in gallery_cards:
		gallery_cards[k].disabled=k==key
	frame_model()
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
	if not is_instance_valid(gallery_model) or name not in ["idle","walk","eat","run","drink","rest","alert"]: return
	var player: AnimationPlayer=gallery_model.get_meta("animation_player")
	if not player.has_animation(name): return
	clip=name
	player.play(name,.15)
	player.speed_scale=preload("res://ParkAnimalMotion.gd").playback_rate(name)
	var source: String=gallery_model.get_meta("motion_sources").get(name,"derived")
	var source_label: String={"native":"原生動作","procedural":"自製動作","derived":"補製動作","walk_variant":"延伸動作"}.get(source,"")
	gallery_label.text="%s｜%s｜%s｜%s"%[SPECIES[species].name,"草食" if SPECIES[species].diet=="plant" else "肉食",{"idle":"待機","walk":"行走","eat":"進食","run":"奔跑","drink":"飲水","rest":"休息","alert":"警戒"}[name],source_label]

func close_gallery():
	if modal!="gallery": return
	gallery_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	gallery.hide()
	if is_instance_valid(gallery_model):
		gallery_model.free()
	gallery_model=null
	gallery_gesture.reset()
	modal=""
	resume_from_modal()
	park.refresh()
