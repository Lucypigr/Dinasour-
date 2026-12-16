extends Node
## A single searchable shortcut catalogue routes to existing, validated building systems.
const CATALOG=preload("res://ParkBuildCatalog.gd")
const SAFE_UNDO=["flag","statue","urn","lantern","lamp","seat"]
var park:Node
var panel:=PanelContainer.new()
var list:=VBoxContainer.new()
var search:=LineEdit.new()
var tabs:=HFlowContainer.new()
var entries:Dictionary={}
var favorites:Array=[]
var recent:Array=[]
var filter:="all"
var continuous:=false
var undo:Dictionary={}
var selected_id:=""
var hint:=Label.new()

func _init(p:Node):park=p

func setup():
 for style in CATALOG.ROADS:entries["path:"+style]=["path",style,CATALOG.ROADS[style][0],CATALOG.ROADS[style][1],"公共／員工通行"]
 for style in CATALOG.FENCES:entries["fence:"+style]=["fence",style,CATALOG.FENCES[style][0],CATALOG.FENCES[style][1],"棲地邊界"]
 for kind in CATALOG.PROPS:entries["prop:"+kind]=["prop",kind,CATALOG.PROPS[kind][0],CATALOG.PROPS[kind][1],"園區造景／豐容"]
 for kind in park.guests.COST:entries["guest:"+kind]=["guest",kind,park.guests.LABEL.get(kind,kind),park.guests.COST[kind],"遊客服務"]
 for kind in park.wetland.PROPS:entries["wetland:"+kind]=["wetland",kind,park.wetland.PROPS[kind][0],park.wetland.PROPS[kind][1],"濕地設施"]
 for kind in park.aviary.PROPS:entries["aviary:"+kind]=["aviary",kind,park.aviary.PROPS[kind][0],park.aviary.PROPS[kind][1],"鳥園設施"]
 for kind in park.aquarium.PROPS:entries["aquarium:"+kind]=["aquarium",kind,park.aquarium.PROPS[kind][0],park.aquarium.PROPS[kind][1],"水族館設施"]
 var cfg:=ConfigFile.new()
 if cfg.load("user://pond-build-tools.cfg")==OK:
  for key in ["favorites","recent"]:
   var values:Variant=cfg.get_value("build",key,[])
   if values is Array:set(key,values.filter(func(v):return v is String and entries.has(v)).slice(0,64))
 park.ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.offset_left=8;panel.offset_top=8;panel.offset_right=-8;panel.offset_bottom=-8
 var box:=VBoxContainer.new();panel.add_child(box)
 var header:=HBoxContainer.new();box.add_child(header)
 var title:=Label.new();title.text="建造工具箱";title.size_flags_horizontal=Control.SIZE_EXPAND_FILL;header.add_child(title)
 button(header,"返回",close)
 search.placeholder_text="搜尋名稱或用途";search.custom_minimum_size.y=44;box.add_child(search);search.text_changed.connect(search_changed)
 box.add_child(tabs)
 for pair in [["all","全部"],["path","道路"],["fence","圍欄"],["prop","造景"],["guest","服務"],["ecology","生態"],["favorites","收藏"],["recent","最近"]]:
  button(tabs,pair[1],func():filter=pair[0];rebuild())
 hint.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;box.add_child(hint)
 var row:=HBoxContainer.new();box.add_child(row)
 var undo_btn:=button(row,"撤銷近期施工",func():var ok:=undo_last();rebuild();hint.text="已撤銷並退回原價" if ok else "僅可在暫停時撤銷最近未使用的裝飾物")
 var toggle:=button(row,"連續放置 關",func():continuous=not continuous;rebuild());toggle.name="Continuous"
 var sc:=ScrollContainer.new();sc.size_flags_vertical=Control.SIZE_EXPAND_FILL;sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;sc.scroll_deadzone=10;box.add_child(sc);sc.add_child(list);list.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 panel.hide()
 var b:=button(park.ux.settings_row,"建造工具箱",open)
 b.icon=park.ux.icon("build")

func button(parent:Control,text:String,action:Callable)->Button:
 var b:=Button.new();b.text=text;b.custom_minimum_size.y=44;b.pressed.connect(action);parent.add_child(b);return b

func persist_prefs():
 var cfg:=ConfigFile.new();cfg.set_value("build","favorites",favorites);cfg.set_value("build","recent",recent);cfg.save("user://pond-build-tools.cfg")

func toggle_favorite(id:String):
 if not entries.has(id):return
 if favorites.has(id):favorites.erase(id)
 elif favorites.size()<64:favorites.append(id)
 persist_prefs();rebuild()

func used(id:String):
 if not entries.has(id):return
 recent.erase(id);recent.push_front(id)
 if recent.size()>20:recent.pop_back()
 persist_prefs()

func open():
 if not park.guide.modal.is_empty():return
 park.guide.pause_for_modal();park.guide.modal="build_tools";park.set_speed(0)
 panel.show();rebuild()
 park.guide.context("advanced","建造工具箱：搜尋名稱或用途。")
 park.guide.update_guidance()

func close():
 if park.guide.modal!="build_tools":return
 panel.hide();park.guide.modal="";park.guide.resume_from_modal()

func rebuild():
 if not is_instance_valid(list) or not panel.visible:return
 for child in list.get_children():list.remove_child(child);child.queue_free()
 var input:=search.text.to_lower().strip_edges()
 var ids:Array=favorites if filter=="favorites" else recent if filter=="recent" else entries.keys()
 for id in ids:
  if not entries.has(id):continue
  var v:Array=entries[id]
  if filter=="ecology" and v[0] not in ["wetland","aviary","aquarium"]:continue
  if filter not in ["all","favorites","recent","ecology"] and v[0]!=filter:continue
  if not input.is_empty() and not (str(v[2])+str(v[4])+id).to_lower().contains(input):continue
  var row:=HBoxContainer.new();list.add_child(row)
  var choice:=button(row,"%s  −%d\n%s"%[v[2],v[3],v[4]],activate.bind(id));choice.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  if v[0] in ["path","fence"]:choice.icon=park.ux.icon("build")
  elif v[0]=="prop":choice.icon=park.ux.icon("prop:"+v[1])
  elif v[0]=="guest":choice.icon=park.ux.icon("service:"+v[1])
  else:choice.icon=park.ux.icon("build")
  choice.add_theme_constant_override("icon_max_width",34)
  choice.disabled=park.cash<v[3] or park.crisis.closed()
  if choice.disabled:choice.text+="｜資金不足" if park.cash<v[3] else "｜緊急閉園"
  button(row,"★" if favorites.has(id) else "☆",toggle_favorite.bind(id))
 if list.get_child_count()==0:
  var empty:=Label.new();empty.text="沒有相符項目";list.add_child(empty)
 hint.text="選項將開啟既有施工工具。"+("連續放置已開啟" if continuous else "連續放置已關閉")
 var toggle:=panel.find_child("Continuous",true,false)
 if toggle!=null:toggle.text="連續放置 開" if continuous else "連續放置 關"

func search_changed(_value:String):
 rebuild()
 var query:=search.text.to_lower().strip_edges()
 if panel.visible and not query.is_empty() and entries.keys().any(func(id):return (str(entries[id][2])+str(entries[id][4])+id).to_lower().contains(query)):
  park.guide.learning_event("advanced","工具箱搜尋："+query.left(40))
  park.guide.update_guidance()

func activate(id:String):
 if not entries.has(id):return
 var item:Array=entries[id]
 close()
 if item[0] in ["path","fence"]:
  park.ux.open_category("build");park.select_build_mode(item[0]);park.choose_build_style(item[1])
 elif item[0]=="prop":
  park.ux.open_category("scenery")
  for i in CATALOG.PAGES.size():
   if item[1] in CATALOG.PAGES[i]:
    park.habitat_art.category=i;park.habitat_art.page=int(CATALOG.PAGES[i].find(item[1])/4);break
  park.habitat_art.select_prop(item[1])
 elif item[0] in ["wetland","aviary","aquarium"]:
  park.ux.open_category("scenery")
  var data:Dictionary=park.wetland.PROPS if item[0]=="wetland" else park.aviary.PROPS if item[0]=="aviary" else park.aquarium.PROPS
  park.habitat_art.category={"wetland":9,"aviary":10,"aquarium":11}[item[0]]
  park.habitat_art.page=int(data.keys().find(item[1])/4)+{"wetland":0,"aviary":1,"aquarium":3}[item[0]]
  park.habitat_art.cancel_prop()
  park.habitat_art.status="請先點選合法地格，再選擇 "+item[2]
  park.habitat_art.update()
 else:
  park.ux.open_category("guest");park.select_guest_tool(item[1])
 selected_id=id
 used(id)

func note_prop(c:Vector2i,kind:String,cost:int):
 used("prop:"+kind)
 undo.clear()
 if park.clock.speed==0 and kind in SAFE_UNDO and park.habitats.region_at(c)<0:
  undo={"cell":c,"kind":kind,"cost":cost,"elapsed":park.elapsed,"rotation":park.habitat_art.rotations.get(c,0),"theme":park.habitat_art.themes.get(c,"forest")}

func undo_last()->bool:
 if undo.is_empty() or park.clock.speed!=0 or park.elapsed!=undo.elapsed:return false
 var c:Vector2i=undo.cell;var art:Node=park.habitat_art
 if art.items.get(c)!=undo.kind or art.paid.get(c)!=undo.cost or art.rotations.get(c,0)!=undo.rotation or art.themes.get(c,"forest")!=undo.theme or park.habitats.region_at(c)>=0 or park.guests.directions.has(c):return false
 # No action that can consume a resource or affect topology enters this narrow undo path.
 art.items.erase(c);art.themes.erase(c);art.rotations.erase(c);art.paid.erase(c);art.drop_node(c)
 park.cash+=undo.cost;park.ledger[2]-=undo.cost
 undo.clear();park.ecology.invalidate();park.persist();park.refresh()
 return true
