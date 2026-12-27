extends Node3D
## Lightweight actual 3D pond diorama. Park simulation and saves are never loaded behind the title.
const SLOTS=preload("res://ParkSaveSlots.gd")
const PARK=preload("res://Park.gd")
const VERSION="V1.6.6"
const CAREER=preload("res://ParkCareer.gd")
const Symbols=preload("res://ParkUI.gd")
var diorama:Node3D
var root:=Control.new()
var panel:=PanelContainer.new()
var body:=VBoxContainer.new()
var content:=VBoxContainer.new()
var scroll:=ScrollContainer.new()
var status:=Label.new()
var header:=Label.new()
var selected:=""
var page:="home"
var mode:="career"
var name_edit:LineEdit
var transfer:TextEdit
var safe:=Vector4.ZERO
var file_cb:JavaScriptObject
var changing:=false
var confirm_id:=""
var migration_errors:Array=[]
var native_picker:FileDialog
var home_grid:GridContainer
var challenge_grid:GridContainer
var journey_layout:BoxContainer
var summary_row:BoxContainer
var journey_meta:Label
var journey_grid:GridContainer
var journey_details:VBoxContainer
var selected_story:="story_founder"
var back:=Button.new()

func _ready():
 migration_errors=SLOTS.migrate()
 diorama=preload("res://Habitat.gd").new()
 add_child(diorama)
 diorama.add_child(preload("res://ParkTitleGrove.gd").new())
 diorama.camera.size=13.0
 diorama.camera.position=Vector3(4,6,14)
 diorama.camera.look_at(Vector3(0,0,0))
 for player in diorama.players:player.play("idle")
 var layer:=CanvasLayer.new()
 add_child(layer);layer.add_child(root)
 root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 root.theme=preload("res://ParkTheme.gd").create_theme()
 var dim:=ColorRect.new()
 dim.color=Color(0.04,0.12,0.09,.035)
 root.add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dim.mouse_filter=Control.MOUSE_FILTER_IGNORE
 var card:=StyleBoxFlat.new()
 card.bg_color=Color("102f2aed");card.border_color=Color("54796f");card.set_border_width_all(1);card.set_corner_radius_all(16)
 card.set_content_margin_all(14);card.shadow_color=Color(0,0,0,.24);card.shadow_size=8
 panel.add_theme_stylebox_override("panel",card)
 root.add_child(panel);panel.add_child(body)
 body.add_theme_constant_override("separation",4)
 var brand:=Label.new();brand.text="P O N D    J O U R N A L      ·      "+VERSION;brand.add_theme_color_override("font_color",Color("91d4be"));brand.add_theme_font_size_override("font_size",13);body.add_child(brand)
 header.add_theme_font_size_override("font_size",30);header.add_theme_color_override("font_color",Color("fff6da"));body.add_child(header)
 var title_row:=HBoxContainer.new()
 body.add_child(title_row)
 header.reparent(title_row)
 header.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 back.text="返回"
 back.custom_minimum_size=Vector2(74,45)
 back.pressed.connect(home)
 title_row.add_child(back)
 body.add_child(scroll);scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.scroll_deadzone=12;scroll.add_child(content);content.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 content.add_theme_constant_override("separation",6)
 status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;status.add_theme_color_override("font_color",Color("f1c585"));status.add_theme_font_size_override("font_size",13);body.add_child(status)
 if OS.has_feature("web"):
  var dpr:Variant=JavaScriptBridge.eval("(function(){let c=document.querySelector('canvas');return c && c.getBoundingClientRect().width>0 ? Math.max(1,c.width/c.getBoundingClientRect().width) : 1})()")
  if dpr is float or dpr is int:
   get_window().content_scale_mode=Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
   get_window().content_scale_size=Vector2i.ZERO
   get_window().content_scale_factor=float(dpr)
  var inset:Variant=JavaScriptBridge.eval("(function(){let e=document.createElement('div');e.style.cssText='position:fixed;visibility:hidden;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';document.body.appendChild(e);let s=getComputedStyle(e),a=[s.paddingLeft,s.paddingTop,s.paddingRight,s.paddingBottom].map(parseFloat);e.remove();return JSON.stringify(a)})()")
  var parsed:Variant=JSON.parse_string(str(inset))
  if parsed is Array and parsed.size()==4:safe=Vector4(parsed[0],parsed[1],parsed[2],parsed[3])
 var prefs:=ConfigFile.new()
 if prefs.load("user://park-ui.cfg")==OK:root.theme.default_font_size=[16,18,20][clampi(int(prefs.get_value("ui","scale",0)),0,2)]
 get_viewport().size_changed.connect(adapt)
 adapt()
 home()

func adapt():
 var extent:=get_viewport().get_visible_rect().size
 var wide:=extent.x>=extent.y and extent.x>=650
 var left:=maxf(8.0,safe.x+8.0)
 var top:=maxf(8.0,safe.y+8.0)
 var right:=maxf(8.0,safe.z+8.0)
 var bottom:=maxf(8.0,safe.w+8.0)
 var width:=minf(406.0,extent.x*.46) if wide else extent.x-left-right
 var height:=extent.y-top-bottom if wide else minf(extent.y-top-bottom, maxf(350.0,extent.y*.57))
 var browsing:=page in ["stories","challenge"]
 if browsing:
  width=minf(1050,extent.x-left-right)
  height=extent.y-top-bottom
  left+=(extent.x-left-right-width)*.5
 if is_instance_valid(challenge_grid):challenge_grid.columns=3 if width>=755 else 1
 if is_instance_valid(journey_layout):
  journey_layout.vertical=width<685
  if is_instance_valid(summary_row):
   summary_row.vertical=journey_layout.vertical
   arrange_record()
  journey_grid.columns=3 if journey_layout.vertical and width>=330 else 2
  for tile in journey_grid.get_children():
   tile.custom_minimum_size.y=72 if extent.y<500 else 84
 panel.position=Vector2(left,top if wide else extent.y-bottom-height)
 panel.size=Vector2(width,height)
 if is_instance_valid(home_grid):home_grid.columns=2 if width>=315 else 1
 if is_instance_valid(diorama):
  diorama.camera.position=Vector3(3.8,7,14)
  diorama.camera.size=7.0 if wide else 14.0
  diorama.camera.look_at(Vector3.ZERO)
  # Leave the actual pond and residents in the uncovered part of the title screen.
  if wide:diorama.camera.position-=diorama.camera.global_transform.basis.x*(diorama.camera.size*width/extent.y*.5-.45)
  else:diorama.camera.position-=diorama.camera.global_transform.basis.y*3.95

func clear(title:String):
 home_grid=null
 challenge_grid=null
 journey_layout=null
 journey_meta=null
 summary_row=null
 journey_grid=null
 journey_details=null
 back.visible=page in ["stories","challenge"]
 status.visible=not back.visible or root.theme.default_font_size<=16
 header.tooltip_text=""
 header.text=title
 for node in content.get_children():content.remove_child(node);node.queue_free()
 scroll.scroll_vertical=0
 status.text=""
 confirm_id=""
 adapt()

func label(text:String,parent:Control=null)->Label:
 if parent==null:parent=content
 var l:=Label.new();l.text=text;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(l)
 return l

func button(text:String,action:Callable,parent:Control=null,primary:=false)->Button:
 if parent==null:parent=content
 var b:=Button.new();b.text=text;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;b.custom_minimum_size.y=45;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;parent.add_child(b);b.pressed.connect(action)
 if primary:
  var style:=StyleBoxFlat.new();style.bg_color=Color("f3cd85");style.set_corner_radius_all(8)
  b.add_theme_stylebox_override("normal",style);b.add_theme_color_override("font_color",Color("19392c"));b.add_theme_color_override("font_hover_color",Color.WHITE)
 return b

func home():
 page="home";clear("池畔手記")
 header.tooltip_text="經營你的動物園，照顧 115 種生物。"
 var rows:=SLOTS.list_slots()
 var fresh:=rows.is_empty()
 var primary:=button("新建動物園" if fresh else "繼續經營  ›",create_page.bind("career") if fresh else show_slots,content,true)
 primary.custom_minimum_size.y=54
 primary.add_theme_font_size_override("font_size",20)
 home_grid=GridContainer.new();home_grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 home_grid.columns=2 if panel.size.x>=315 else 1
 content.add_child(home_grid)
 var alternate:=button("繼續經營  ›" if fresh else "新建動物園",show_slots if fresh else create_page.bind("career"),home_grid)
 var tiles:=[alternate,button("園長生涯",career_page,home_grid),button("沙盒模式",create_page.bind("sandbox"),home_grid),button("挑戰模式",challenges,home_grid),button("動物百科",encyclopedia,home_grid),button("遊戲設定",settings,home_grid)]
 var keys:=["book" if fresh else "home_leaf","home_leaf","map","flag","animal","settings"]
 for i in tiles.size():
  var tile:Button=tiles[i]
  tile.icon=Symbols.glyph(Symbols.ICONS[keys[i]])
  tile.add_theme_constant_override("icon_max_width",23)
  tile.add_theme_constant_override("h_separation",9)
  tile.expand_icon=true
  tile.custom_minimum_size.y=49
  tile.add_theme_stylebox_override("normal",preload("res://ParkTheme.gd").surface("285244ae","a1d4aa24",14,11,4))
 var credits_link:=button("製作及素材授權名單",credits)
 credits_link.flat=true
 credits_link.add_theme_color_override("font_color",Color("add3be"))
 credits_link.add_theme_font_size_override("font_size",14)
 if not migration_errors.is_empty():status.text="部分舊存檔無法遷移，原檔仍保留。"
 elif rows.is_empty():status.text="建立第一座動物園，跟林伯完成五個開園任務。"

func challenges():
 page="challenge";clear("挑戰模式")
 challenge_grid=GridContainer.new()
 challenge_grid.add_theme_constant_override("h_separation",8)
 content.add_child(challenge_grid)
 adapt()
 for key in ["care","visitor","finance"]:
  var spec:Dictionary=preload("res://ParkChallenge.gd").SCENARIOS[key]
  var card:=board(challenge_grid)
  caption(card,spec.name,21,"f9e2ad")
  if root.theme.default_font_size>16:card.add_theme_constant_override("separation",3)
  caption(card,"%d 模擬秒 · 起始 %d 元"%[int(spec.limit),spec.cash],15,"a3d8c7")
  for goal in spec.goals:objective(card,goal)
  button("新建 "+spec.name,create_page.bind(key),card,true)
 button("園長生涯（劇情）",career_page)
 button("讀取既有挑戰",show_slots)

func board(parent:Control)->VBoxContainer:
 var frame:=PanelContainer.new()
 var paper:=StyleBoxFlat.new()
 paper.bg_color=Color("173e3e")
 paper.set_corner_radius_all(12)
 paper.set_content_margin_all(12)
 frame.add_theme_stylebox_override("panel",paper)
 frame.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 parent.add_child(frame)
 var inner:=VBoxContainer.new()
 inner.add_theme_constant_override("separation",7)
 frame.add_child(inner)
 return inner

func caption(parent:Control,text:String,points:int,tint:String)->Label:
 var l:=label(text,parent)
 l.add_theme_font_size_override("font_size",points+maxi(0,root.theme.default_font_size-16))
 l.add_theme_color_override("font_color",Color(tint))
 return l

func objective(parent:Control,goal:Array):
 var line:=HBoxContainer.new()
 parent.add_child(line)
 caption(line,goal[1],15,"eff7e7")
 var count:=Label.new()
 count.text=str(goal[2])
 count.add_theme_color_override("font_color",Color("f5ce80"))
 line.add_child(count)

func career_page():
 page="stories";clear("園長生涯")
 journey_layout=BoxContainer.new()
 journey_layout.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 journey_layout.add_theme_constant_override("separation",12)
 content.add_child(journey_layout)
 var index:=VBoxContainer.new()
 index.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 journey_layout.add_child(index)
 caption(index,"六座獨立園區   ·   無限時",15,"9fd6c0")
 journey_grid=GridContainer.new()
 journey_grid.add_theme_constant_override("h_separation",6)
 journey_grid.add_theme_constant_override("v_separation",6)
 index.add_child(journey_grid)
 journey_details=VBoxContainer.new()
 journey_details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 journey_details.size_flags_stretch_ratio=1.35
 journey_layout.add_child(journey_details)
 var short_names={"story_rescue":"失落園區","story_savanna":"非洲草原"}
 for key in CAREER.STORIES:
  var spec:Dictionary=CAREER.STORIES[key]
  var tile:=button(short_names.get(key,spec.name),select_story.bind(key),journey_grid)
  tile.tooltip_text=spec.name
  tile.set_meta("story",key)
  tile.icon=load("res://art/career/"+key+".jpg")
  tile.expand_icon=true
  tile.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
  tile.vertical_icon_alignment=VERTICAL_ALIGNMENT_TOP
  tile.custom_minimum_size=Vector2(46,84)
  tile.add_theme_font_size_override("font_size",14)
  tile.add_theme_constant_override("icon_max_width",96)
 adapt()
 select_story(selected_story)

func arrange_record():
 if not is_instance_valid(journey_meta):return
 var separator:="   ·   " if summary_row.vertical else "\n"
 journey_meta.text=journey_meta.get_meta("terms")+separator+journey_meta.get_meta("record")

func select_story(key:String):
 selected_story=key
 for tile:Button in journey_grid.get_children():
  var chosen:bool=tile.get_meta("story")==key
  var skin:=StyleBoxFlat.new()
  skin.bg_color=Color("f5d395" if chosen else "204644")
  skin.set_content_margin_all(5)
  skin.set_corner_radius_all(9)
  for state in ["normal","hover","pressed"]:tile.add_theme_stylebox_override(state,skin)
  for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
   tile.add_theme_color_override(state,Color("153b37" if chosen else "fff5dc"))
 for child in journey_details.get_children():
  journey_details.remove_child(child)
  child.queue_free()
 var spec:Dictionary=CAREER.STORIES[key]
 var best:Dictionary=CAREER.best(key)
 var card:=board(journey_details)
 summary_row=BoxContainer.new()
 summary_row.vertical=journey_layout.vertical
 summary_row.add_theme_constant_override("separation",9)
 card.add_child(summary_row)
 var photo:=TextureRect.new()
 photo.texture=load("res://art/career/"+key+".jpg")
 photo.expand_mode=TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
 photo.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 photo.size_flags_stretch_ratio=1.0 if root.theme.default_font_size>16 else 1.28
 photo.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 summary_row.add_child(photo)
 var details:=VBoxContainer.new()
 details.alignment=BoxContainer.ALIGNMENT_CENTER
 details.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 summary_row.add_child(details)
 caption(details,spec.name,21,"fff0c8")
 journey_meta=caption(details,"",15,"a6d7bf")
 journey_meta.set_meta("terms","%s   ·   %d 元"%[spec.difficulty,spec.cash])
 journey_meta.set_meta("record",CAREER.MEDALS[clampi(int(best.get("medal",0)),0,3)])
 arrange_record()
 button("建立新劇情園區",create_page.bind(key),card,true)
 for row in SLOTS.list_slots():
  if row.get("valid",false) and row.mode==key:
   var slot_button:=button("繼續 "+row.name+"｜第 %d 日"%row.day,slot_detail.bind(row.id),card)
   slot_button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   slot_button.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
 if best.has("day"):caption(card,"最佳紀錄  第 %d 日／%d 模擬秒"%[best.day,int(best.seconds)],15,"f4c780")
 label(spec.story,card)
 for stage in spec.stages.size():
  card.add_child(HSeparator.new())
  caption(card,CAREER.MEDALS[stage+1],16,["e6b289","c4dedc","ffda84"][stage])
  for goal in spec.stages[stage]:objective(card,goal)
 scroll.scroll_vertical=0

func create_page(kind:String):
 mode=kind;page="create";clear("新建園區")
 label("經營模式" if kind=="career" else "沙盒模式" if kind=="sandbox" else SLOTS.NAMES[kind])
 name_edit=LineEdit.new();name_edit.placeholder_text="輸入園區名稱";name_edit.text="我的動物園" if kind=="career" else "我的沙盒" if kind=="sandbox" else SLOTS.NAMES[kind];name_edit.max_length=32;name_edit.custom_minimum_size.y=50;content.add_child(name_edit)
 label("建立獨立存檔，不會覆蓋其他園區。")
 button("開始遊戲",new_park,content,true)
 button("返回",career_page if CAREER.owns(kind) else challenges if kind in preload("res://ParkChallenge.gd").SCENARIOS else home)

func new_park():
 var title:=name_edit.text.strip_edges()
 if title.is_empty():status.text="請輸入園區名稱。";return
 launch({"path":SLOTS.path(SLOTS.fresh_id()),"mode":mode,"name":title})

func show_slots():
 page="slots";clear("園區存檔")
 var rows:=SLOTS.list_slots()
 if rows.is_empty():label("目前沒有園區存檔。")
 for row in rows:
  var id:String=row.id
  if row.valid:
   var when:=Time.get_datetime_string_from_unix_time(row.updated).replace("T"," ") if row.updated>0 else "－"
   var slot_button:=button("%s  ›\n第 %d 日｜現金 %d｜動物 %d｜評價 %.0f%%"%[row.name,row.day,row.cash,row.animals,row.rating],slot_detail.bind(id),content,id==selected)
   slot_button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   slot_button.text_overrun_behavior=TextServer.OVERRUN_NO_TRIMMING
   var l:=label(when+" UTC｜"+row.mode);l.add_theme_font_size_override("font_size",12);l.modulate=Color("b3c9bb")
  else:button("備份／需恢復的園區  ›",slot_detail.bind(id))
 button("匯入存檔",import_page)
 button("新建動物園",create_page.bind("career"))
 button("返回",home)

func slot_detail(id:String):
 selected=id;page="detail";clear("園區資訊")
 var row:=SLOTS.metadata(id)
 if row.valid:
  label(row.name)
  label("第 %d 日｜現金 %d\n動物 %d｜聲望 %.0f｜遊客評價 %.0f%%"%[row.day,row.cash,row.animals,row.reputation,row.rating])
  button("進入園區",func():launch({"path":SLOTS.path(id),"mode":row.mode,"name":row.name}),content,true)
  button("匯出存檔",export_page.bind(id))
  button("建立備份",func():status.text="備份成功" if SLOTS.manual_backup(id) else "備份失敗；原檔未變更")
  button("移除園區",confirm_archive.bind(id))
 else:label("主存檔無法通過驗證；不會覆蓋原檔。")
 if row.backup:button("從備份建立新園區",func():
  var fresh:=SLOTS.recover(id)
  if fresh.is_empty():status.text="備份無法讀取"
  else:slot_detail(fresh);status.text="已建立獨立復原園區")
 if row.manual:button("從手動備份建立新園區",func():
  var fresh:=SLOTS.recover(id,true)
  if fresh.is_empty():status.text="備份無法讀取"
  else:slot_detail(fresh);status.text="已建立獨立復原園區")
 button("返回存檔",show_slots)

func confirm_archive(id:String):
 clear("確認移除")
 label("此園區會從清單移除，但保留可恢復的備份。新園區及原始舊檔不受影響。")
 button("確認移除",func():
  if SLOTS.archive(id):show_slots();status.text="已封存，可從備份恢復。"
  else:status.text="操作失敗，原檔保留。")
 button("取消",slot_detail.bind(id))

func text_area(value:String,editable:bool):
 transfer=TextEdit.new();transfer.text=value;transfer.editable=editable;transfer.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;transfer.custom_minimum_size.y=130;content.add_child(transfer)

func export_page(id:String):
 clear("匯出存檔")
 var value:=SLOTS.export_slot(id)
 if value.is_empty():status.text="存檔無法匯出。";button("返回",slot_detail.bind(id));return
 label("含完整園區資料與 SHA256 完整性檢查。")
 text_area(value,false)
 button("複製存檔",func():DisplayServer.clipboard_set(value);status.text="已要求複製存檔文字。")
 button("下載存檔",func():
  if OS.has_feature("web"):JavaScriptBridge.download_buffer(value.to_utf8_buffer(),id+".pond","application/json")
  else:
   var f:=FileAccess.open("user://"+id+".pond",FileAccess.WRITE)
   if f!=null:f.store_string(value);status.text="已匯出至 "+ProjectSettings.globalize_path("user://"+id+".pond")
   else:status.text="無法寫入匯出檔")
 button("返回",slot_detail.bind(id))

func import_page():
 clear("匯入存檔")
 label("選擇 .pond 檔或貼上完整匯出文字。驗證成功後建立新園區。")
 text_area("",true)
 button("選擇存檔",choose_file)
 button("貼上",func():transfer.text=DisplayServer.clipboard_get())
 button("驗證並匯入",func():
  var id:=SLOTS.import_slot(transfer.text)
  if id.is_empty():status.text="格式、完整性或資料驗證失敗，沒有修改任何園區。"
  else:slot_detail(id);status.text="匯入成功。")
 button("返回",show_slots)

func choose_file():
 if OS.has_feature("web"):
  file_cb=JavaScriptBridge.create_callback(func(args):
   if is_instance_valid(transfer) and args.size()>0:transfer.text=str(args[0]))
  var window:JavaScriptObject=JavaScriptBridge.get_interface("window")
  JavaScriptBridge.eval("window.pondChooseSave=function(cb){const el=document.createElement('input');el.type='file';el.accept='.pond,.json';el.onchange=()=>{const f=el.files[0];if(f&&f.size<=25165824){f.text().then(t=>cb(t));}else{cb('');}};el.click();};",true)
  window.pondChooseSave(file_cb)
 else:
  native_picker=FileDialog.new();native_picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE;native_picker.access=FileDialog.ACCESS_FILESYSTEM;native_picker.filters=PackedStringArray(["*.pond ; Pond Journal","*.json ; JSON"])
  root.add_child(native_picker)
  native_picker.file_selected.connect(func(p):
   var f:=FileAccess.open(p,FileAccess.READ)
   if f!=null and f.get_length()<=SLOTS.LIMIT*2 and is_instance_valid(transfer):transfer.text=f.get_as_text()
   native_picker.queue_free())
  native_picker.canceled.connect(native_picker.queue_free)
  native_picker.popup_centered_ratio(.9)

func settings():
 page="settings";clear("遊戲設定")
 var prefs:=ConfigFile.new()
 prefs.load("user://park-ui.cfg")
 var quality:=ConfigFile.new()
 quality.load("user://pond-quality.cfg")
 for kind in ["介面","畫質"]:
  caption(content,kind,15,"ebcf96")
  var grid:=GridContainer.new()
  grid.columns=3 if kind=="介面" else 2
  content.add_child(grid)
  var choices:=["標準","大型","特大型"] if kind=="介面" else ["自動畫質","效能優先","平衡畫質","高畫質"]
  var current:int=prefs.get_value("ui","scale",0) if kind=="介面" else quality.get_value("visual","quality",0)
  for i in choices.size():
   var option:=button(choices[i],apply_option.bind(kind,i),grid)
   option.toggle_mode=true
   option.set_pressed_no_signal(i==current)
 button("返回",home)

func apply_option(kind:String,i:int):
 var cfg:=ConfigFile.new()
 var file:="user://park-ui.cfg" if kind=="介面" else "user://pond-quality.cfg"
 cfg.load(file)
 if kind=="介面":
  cfg.set_value("ui","scale",i)
  root.theme.default_font_size=[16,18,20][i]
 else:cfg.set_value("visual","quality",i)
 var saved:=cfg.save(file)
 settings()
 status.text=("已套用介面大小。" if kind=="介面" else "下次進入園區時套用畫質。") if saved==OK else "儲存失敗，請確認瀏覽器空間。"

func credits():
 clear("製作及素材授權")
 button("返回",home)
 label("池畔手記 · Pond Journal\nGodot Engine 4.7.2｜原創動物園經營遊戲")
 var f:=FileAccess.open("res://ASSET_CREDITS.md",FileAccess.READ)
 if f!=null:
  label(f.get_as_text())
 else:label("完整授權資料：GitHub Dinasour-/ASSET_CREDITS.md")
 button("返回",home)

func encyclopedia():
 launch({"path":"user://pond-title-preview.cfg","mode":"career","name":"百科","preview":true})

func launch(data:Dictionary):
 if changing:return
 changing=true
 if DisplayServer.get_name()!="headless":
  var cover:=preload("res://ParkLoading.gd").new()
  add_child(cover)
  diorama.hide()
  root.hide()
  await cover.stage("動物百科" if data.get("preview",false) else "準備園區",8)
 if data.get("preview",false):
  get_tree().change_scene_to_file("res://ParkLibrary.tscn")
  return
 PARK.session_slot=data
 PARK.session_sandbox=false
 PARK.session_challenge=""
 get_tree().change_scene_to_file("res://Park.tscn")
