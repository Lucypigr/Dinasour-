extends Node3D
## Validated, grid-compatible construction transactions. The high road network
## is separate from the animal/ground graph; the only connections are explicit ramps.
const PART=preload("res://ParkBuildParts.gd")
const C=preload("res://ParkBuildCatalog.gd")
const ART=preload("res://ParkFormalArt.gd")
const MAX_PARTS=256
const PRESETS={
 "entrance":["動物園入口",[[0,0,"column"],[1,0,"arch"],[2,0,"column"],[1,0,"gable"],[0,1,"flowers"],[2,1,"sign"]]],
 "savanna":["草原棲地",[[0,0,"rail"],[1,0,"boulder"],[2,0,"rail"],[0,1,"bush"],[2,1,"pond"],[1,2,"canopy"]]],
 "forest":["森林棲地",[[0,0,"oak"],[1,0,"lattice"],[2,0,"oak"],[0,1,"fern"],[2,1,"boulder"],[1,2,"canopy"]]],
 "platform":["觀景平台",[[0,0,"floor"],[1,0,"floor"],[0,0,"rail"],[1,0,"rail"],[0,1,"post"],[1,1,"beam"]]],
 "service":["遊客服務街",[[0,0,"window"],[1,0,"door"],[2,0,"window"],[0,0,"gable"],[1,0,"gable"],[2,0,"gable"],[0,1,"planter"],[2,1,"lamp"]]],
 "tropical":["熱帶展館",[[0,0,"glass"],[1,0,"door"],[2,0,"glass"],[0,0,"roof"],[1,0,"roof"],[2,0,"roof"],[0,1,"palm"],[2,1,"fern"]]]
}
var park:Node
var geometry:=Node3D.new()
var ghost:=Node3D.new()
var panel:=PanelContainer.new()
var status:=Label.new()
var mode:=OptionButton.new()
var catalogue:=OptionButton.new()
var style:=OptionButton.new()
var width:=OptionButton.new()
var radius:=OptionButton.new()
var name_input:=LineEdit.new()
var ok_button:Button
var anchor:Variant=null
var target:Variant=null
var destination:Variant=null
var turn:=0
var scale_factor:=1.0
var lift:=0
var active:=false
var user_blueprints:Dictionary={}
var pending:Dictionary={}
var undo:Dictionary={}
var previous_speed:=0
var selection_name:=""
var hidden_controls:Array=[]
var material_cache:Dictionary={}
var road_materials:Dictionary={}
func _init(p:Node):park=p
func _ready():
 add_child(geometry);add_child(ghost)
func data()->RefCounted:return park.construction
func row(kind:String,rot:=0,sc:=1.0,y:=0)->Dictionary:
 return {"kind":kind,"turn":rot,"scale":sc,"lift":y}
func occupied(c:Vector2i)->bool:
 return park.habitat_art.items.has(c) or park.guests.facilities.has(c) or park.guests.platforms.has(c) or park.staff.logistics.sites.has(c) or park.welfare.facilities.has(c) or park.wetland.props.has(c) or park.aviary.props.has(c) or park.aquarium.occupied(c) or park.rainforest.occupied(c) or park.habitat_food.get(c,0)>0 or park.habitat_meat.get(c,0)>0 or park.habitat_eucalyptus.get(c,0)>0 or park.specialist_food.values().any(func(s):return s.get(c,0)>0)
func fenced(c:Vector2i)->bool:
 for e in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
  if data().fences.has(e):return true
 return false
func empty_ground(c:Vector2i)->bool:
 return data().within_cell(c) and not data().protected_path(c) and data().flat_cell(c) and not park.staff.road(c) and not data().wet_cells.has(c) and not occupied(c) and park.habitats.region_at(c)<0 and not fenced(c)
func line(a:Vector2i,b:Vector2i,kind:String)->Array[Vector2i]:
 var out:Array[Vector2i]=[a]
 if (b-a).abs().x+(b-a).abs().y>data().MAX_STROKE:return []
 var p:=a
 if kind=="corner":return data().route(a,b)
 while p!=b:
  var d:=b-p
  if kind=="curve" and d.x!=0 and d.y!=0:
   # Rounded grid polyline: first/last tangents, diagonal through the bend.
   if out.size()==1 and absi(d.x)>1:p.x+=signi(d.x)
   elif absi(d.y)>absi(d.x)*2:p.y+=signi(d.y)
   elif absi(d.x)>absi(d.y)*2:p.x+=signi(d.x)
   else:p+=Vector2i(signi(d.x),signi(d.y))
  else:p+=Vector2i(signi(d.x),signi(d.y))
  out.append(p)
 return out
func bad(message:String)->Dictionary:return {"valid":false,"message":message,"price":0}
func new_plan()->Dictionary:return {"valid":true,"message":"","price":0,"paths":{},"decks":{},"links":[],"parts":{},"paint":{},"fences":{},"gates":[],"props":{},"services":{},"platforms":[],"hall":null,"remove_parts":[],"base":data().snapshot()}
func road_plan(a:Vector2i,b:Vector2i,kind:String,material:String,w:float)->Dictionary:
 var m:=data()
 if not C.ROADS.has(material) or w not in [1.0,1.5,1.8]:return bad("道路規格無效")
 var p:=new_plan()
 var high:=kind in ["bridge","stairs"]
 if high and (a.x!=b.x and a.y!=b.y):return bad("高架請選同一列的兩個地格")
 var cells:=line(a,b,"corner" if high else kind)
 if cells.size()<2 or (high and cells.size()<7):return bad("高架至少七格，含上下坡；其他道路至少兩格")
 if high and m.decks.size()+cells.size()-2>256:return bad("高架容量已滿")
 for i in cells.size():
  var c:=cells[i]
  if not m.within_cell(c):return bad("超出園區")
  var h:=minf(4.5,minf(i,cells.size()-1-i)*1.5) if high else 0.0
  if h>0:
   var n:Vector2i=m.upper_node(c)
   if (m.transport_cells.has(c) and (not is_instance_valid(park.transport) or not park.transport.bridge_clear(c,h))) or m.decks.has(n) or park.aviary.roofs.has(c) or occupied(c) or m.modules.has(c) or m.protected_path(c) or h<4.5 and not m.flat_cell(c):return bad("上方有建築、地形或高架")
   if h<4.5 and (not empty_ground(c) or park.habitats.region_at(c)>=0):return bad("上下坡需在無障礙的園外乾地")
   p.decks[n]=[h,w,material,"stairs" if kind=="stairs" else "ramp"]
   p.price+=int(C.ROADS[material][1])+12+roundi(w*2.0)
  else:
   if not park.staff.road(c):
    if not empty_ground(c) or m.reserved(c):return bad("道路需在無障礙的園外乾地")
    p.paths[c]=[material,w,kind=="curve"]
    p.price+=int(C.ROADS[material][1])+roundi(w*2.0)-2
   elif not park.guests.road(c) and material!="staff":return bad("公共路線不能接到非公共道路")
  if i>0:
   var old:=cells[i-1]
   var old_h:=minf(4.5,minf(i-1,cells.size()-i)*1.5) if high else 0.0
   if h>0 or old_h>0:
    p.links.append([m.upper_node(old) if old_h>0 else old,m.upper_node(c) if h>0 else c])
   elif old.x!=c.x and old.y!=c.y:
    if not m.diagonal_clear(old,c):return bad("斜向轉角與圍欄或地形衝突")
    for corner in [Vector2i(old.x,c.y),Vector2i(c.x,old.y)]:
     if occupied(corner) or park.habitats.region_at(corner)>=0 or m.reserved(corner):return bad("斜向路面需清空轉角")
    p.links.append([old,c])
 if p.price<=0:return bad("沒有新施工項目")
 if m.paths.size()+p.paths.size()>m.object_limit():return bad("道路容量已滿")
 return p
func part_plan(c:Vector2i,records:Array)->Dictionary:
 var p:=new_plan()
 if records.size()>64:return bad("一次最多64個元件")
 for record in records:
  var at:Vector2i=c+record[0]
  var r:Dictionary=record[1]
  if not PART.valid_row(r) or not empty_ground(at) or data().decks.has(data().upper_node(at)):return bad("元件需在無障礙的園外平地")
  if not p.parts.has(at):p.parts[at]=[]
  if p.parts[at].size()+data().modules.get(at,[]).size()>=6:return bad("每格最多六個組件")
  if data().modules.get(at,[]).has(r) or p.parts[at].has(r):return bad("已有相同元件")
  p.parts[at].append(r);p.price+=int(PART.PARTS[r.kind][1])
 var count:=0
 for v in data().modules.values():count+=v.size()
 if count+records.size()>MAX_PARTS:return bad("已達模組容量")
 return p
func rotated(c:Vector2i,rotation:int)->Vector2i:
 var p:=c
 for i in posmod(rotation,4):p=Vector2i(-p.y,p.x)
 return p
func records(key:String)->Array:
 if user_blueprints.has(key):return user_blueprints[key].duplicate(true)
 var out:Array=[]
 if PRESETS.has(key):
  for v in PRESETS[key][1]:out.append([Vector2i(v[0],v[1]),row(v[2])])
 return out
func blueprint_plan(c:Vector2i,key:String,rotation:int)->Dictionary:
 if user_blueprints.has(key):
  var out:Array=[]
  for v in records(key):
   var r:Dictionary=v[1].duplicate();r.turn=posmod(r.turn+rotation*6,24)
   out.append([rotated(v[0],rotation),r])
  return part_plan(c,out) if not out.is_empty() else bad("未選藍圖")
 if not PRESETS.has(key):return bad("未選藍圖")
 # The anchor is the connection to a real ground road. Rotation applies to every
 # component, including the gate, functional sites and fence perimeter.
 var p:=new_plan()
 var point:=func(x:int,y:int):return c+rotated(Vector2i(x,y),rotation)
 var land:=key in ["savanna","forest","tropical"]
 var length:=6 if land else 4 if key=="service" else 3
 for x in length:
  var at:Vector2i=point.call(x,0)
  if park.staff.road(at):
   if not park.guests.road(at):return bad("藍圖必須接公共道路")
  elif not empty_ground(at) or data().reserved(at):return bad("藍圖道路位置被占用")
  else:p.paths[at]=["pavers",1.8];p.price+=int(C.ROADS.pavers[1])+2
 if land:
  var inner:Dictionary={}
  for x in range(1,6):
   for z in range(1,6):
    var at:Vector2i=point.call(x,z)
    if not empty_ground(at) or data().reserved(at) or data().decks.has(data().upper_node(at)):return bad("棲地藍圖需要5×5空地與入口")
    inner[at]=true
  for at in inner:
   for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
    if inner.has(at+d):continue
    var e:Vector3i=park.habitats.edge(at,at+d)
    if data().fences.has(e) or not data().valid_edge(e):return bad("圍欄位置不合法")
    p.fences[e]="steel" if key=="tropical" else "wood"
    p.price+=int(C.FENCES[p.fences[e]][1])
  var gate:Vector3i=park.habitats.edge(point.call(2,1),point.call(2,0))
  p.gates.append(gate);p.price+=data().GATE_PRICE
  var props:Array=["oak","fern","shelter"] if key=="forest" else ["palm","fern","shelter"] if key=="tropical" else ["boulder","grass_tuft","shelter"]
  for i in 3:
   var at:Vector2i=point.call(i+1,5)
   p.props[at]=props[i];p.price+=int(C.PROPS[props[i]][1])
  if key=="tropical":p.hall=point.call(2,2);p.price+=park.rainforest.cost(inner.size(),"hall")
 elif key=="service":
  for pair in [[1,1,"food"],[2,1,"drink"],[3,1,"bench"]]:
   var at:Vector2i=point.call(pair[0],pair[1])
   if not empty_ground(at) or data().reserved(at):return bad("營運設施位置不合法")
   p.services[at]=pair[2];p.price+=int(park.guests.COST[pair[2]])
 elif key=="platform":
  var at:Vector2i=point.call(1,0)
  if park.guests.platforms.has(at):return bad("已有觀景台")
  var adjacent:=false
  for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   if park.habitats.usable(park.habitats.region_at(at+d)) and data().fences.has(park.habitats.edge(at,at+d)) and not data().gates.has(park.habitats.edge(at,at+d)):adjacent=true
  if not adjacent:return bad("觀景台須放在既有棲地圍欄旁")
  p.platforms.append(at);p.price+=park.guests.PLATFORM_COST
 else:
  var parts:Array=[]
  for v in PRESETS[key][1]:
   # The arch and signs flank the real access road, never obstruct it.
   parts.append([rotated(Vector2i(v[0],v[1]+2),rotation),row(v[2],posmod(rotation*6,24))])
  var pp:=part_plan(c,parts)
  if not pp.valid:return pp
  p.parts=pp.parts;p.price+=pp.price
 if data().paths.size()+p.paths.size()>data().object_limit() or data().fences.size()+p.fences.size()>data().object_limit():return bad("施工超過園區上限")
 if p.price<=0:return bad("沒有新增施工")
 return p
func move_plan(a:Vector2i,b:Vector2i,dest:Vector2i,rotation:int)->Dictionary:
 var area:=Rect2i(a.min(b),(a-b).abs()+Vector2i.ONE)
 if area.size.x>12 or area.size.y>12:return bad("群組最多12×12格")
 var selected:Array=[]
 var out:Array=[]
 for at in data().modules:
  if not area.has_point(at):continue
  selected.append(at)
  for r in data().modules[at]:
   var rec:Dictionary=r.duplicate();rec.turn=posmod(rec.turn+rotation*6,24)
   out.append([rotated(at-area.position,rotation),rec])
 if out.is_empty():return bad("選區內沒有建築元件")
 var p:=part_plan(dest,out)
 if not p.valid:return p
 if p.parts.keys().any(func(at):return selected.has(at)):return bad("請選擇不重疊的移動位置")
 p.price=0;p.remove_parts=selected;return p
func save_group(a:Vector2i,b:Vector2i,key:String)->bool:
 key=key.strip_edges().left(32)
 if key.is_empty() or PRESETS.has(key) or user_blueprints.size()>=24 and not user_blueprints.has(key):return false
 var region:=Rect2i(a.min(b),(a-b).abs()+Vector2i.ONE)
 if region.size.x>12 or region.size.y>12:return false
 var out:Array=[]
 for c in data().modules:
  if region.has_point(c):
   for r in data().modules[c]:out.append([c-region.position,r.duplicate()])
 if out.is_empty() or out.size()>64:return false
 user_blueprints[key]=out
 var cfg:=ConfigFile.new();cfg.set_value("blueprints","items",user_blueprints);return cfg.save("user://pond-blueprints.cfg")==OK
func load_blueprints():
 var cfg:=ConfigFile.new()
 if cfg.load("user://pond-blueprints.cfg")!=OK:return
 var values:Variant=cfg.get_value("blueprints","items",{})
 if not values is Dictionary:return
 for key in values:
  if user_blueprints.size()>=24:break
  if not key is String or PRESETS.has(key) or key.length()>32 or not values[key] is Array or values[key].size()>64:continue
  var out:Array=[]
  for rec in values[key]:
   if rec is Array and rec.size()==2 and rec[0] is Vector2i and rec[0].abs().x<12 and rec[0].abs().y<12 and PART.valid_row(rec[1]):out.append(rec)
  if not out.is_empty():user_blueprints[key]=out
func paint_plan(c:Vector2i,kind:String,r:int)->Dictionary:
 if kind not in ["grass","mud","jungle","desert","alpine","snow","leaf"]:return bad("未知材質")
 var p:=new_plan()
 for x in range(-r,r+1):
  for z in range(-r,r+1):
   var at:=c+Vector2i(x,z)
   if not data().within_cell(at) or data().protected_path(at) or park.staff.road(at) or data().wet_cells.has(at) or occupied(at) or data().modules.has(at) or not data().flat_cell(at):return bad("筆刷不得覆蓋道路、設施或真實水域")
   if data().painted.get(at,park.habitat_art.terrain.get(at,"grass"))!=kind:p.paint[at]=kind;p.price+=1
 if p.paint.is_empty():return bad("無需修改")
 if data().painted.size()+p.paint.size()>1024:return bad("局部地面容量已滿")
 return p
func topology_ok()->bool:
 park.habitats.rebuild()
 for i in park.animals.size():
  if park.relocated[i] and not park.habitats.usable(park.habitats.region_at(data().cell(park.animals[i].position))):return false
 return park.population.eggs_safe() and park.staff.can_rebuild() and park.guests.can_rebuild()
func refresh_world():
 park.habitats.rebuild();park.staff.route_cache.clear()
 park.guests.rebuild_network();park.staff.reconcile();park.guests.reconcile();park.guests.draw_facilities();park.rainforest.reconcile()
 park.construction_view.rebuild();park.terrain_editor.rebuild();park.habitat_art.draw_terrain();rebuild()
 park.ecology.invalidate();park.persist();park.refresh()
func apply(p:Dictionary)->bool:
 if park.crisis.closed() or park.clock.speed!=0 or not p.get("valid",false) or (p.price<=0 and p.get("remove_parts",[]).is_empty()) or park.cash<p.price or not park.economy.allows("build",p.price):return false
 # All plans are recomputed by callers from the selected geometry just before confirmation.
 var m:=data()
 var before:Dictionary=m.snapshot()
 if p.get("base")!=before:return false
 for c in p.paths:
  if not empty_ground(c) or m.reserved(c):m.restore(before);return false
  m.paths[c]=true;m.path_styles[c]=p.paths[c][0];m.path_themes[c]="forest";m.shaped_paths[c]=p.paths[c][1]
  if p.paths[c].size()>2 and p.paths[c][2]:m.curves[c]=true
 for c in p.decks:
  if m.decks.has(c):m.restore(before);return false
  m.decks[c]=p.decks[c].duplicate()
 for pair in p.links:m.link(pair[0],pair[1])
 for e in p.fences:
  if m.fences.has(e) or not m.valid_edge(e):m.restore(before);return false
  var adjacent:Array=m.adjacent_cells(e)
  if m.paths.has(adjacent[0]) and m.paths.has(adjacent[1]):m.restore(before);return false
  m.fences[e]=true;m.fence_styles[e]=p.fences[e];m.fence_themes[e]="forest"
 for e in p.gates:
  if not m.fences.has(e):m.restore(before);return false
  m.gates[e]=true
 for c in p.remove_parts:
  if not m.modules.has(c):m.restore(before);return false
  m.modules.erase(c)
 for c in p.parts:
  if not empty_ground(c) or m.decks.has(m.upper_node(c)) or m.modules.get(c,[]).size()+p.parts[c].size()>6 or p.parts[c].any(func(r):return not PART.valid_row(r) or m.modules.get(c,[]).has(r)):m.restore(before);return false
  if not m.modules.has(c):m.modules[c]=[]
  m.modules[c].append_array(p.parts[c])
 for c in p.paint:m.painted[c]=p.paint[c]
 for pair in p.links:
  if not m.valid_special(pair[0],pair[1]):m.restore(before);return false
 if not topology_ok():
  m.restore(before);park.habitats.rebuild();park.staff.route_cache.clear();park.guests.rebuild_network();return false
 if not validate_functional(p):
  m.restore(before);park.habitats.rebuild();park.staff.route_cache.clear();park.guests.rebuild_network();return false
 # A new connected road must really be traversable from the park.
 for c in p.paths.keys()+p.decks.keys():
  if park.staff.route(park.staff.SPAWN,c).is_empty() or (m.path_styles.get(c,m.decks.get(c,[0,0,"legacy"])[2])!="staff" and not park.guests.reachable.has(c)):
   m.restore(before);park.habitats.rebuild();park.staff.route_cache.clear();park.guests.rebuild_network();return false
 # Validation above is complete; now register actual gameplay objects once.
 for c in p.props:
  park.habitat_art.items[c]=p.props[c];park.habitat_art.paid[c]=C.PROPS[p.props[c]][1];park.habitat_art.themes[c]="forest";park.habitat_art.rotations[c]=0;park.habitat_art.draw_item(c)
 for c in p.services:park.guests.facilities[c]=p.services[c];park.guests.themes[c]="forest"
 for c in p.platforms:park.guests.platforms[c]=true
 if p.hall!=null:
  if not park.rainforest.register_box(p.hall,"hall",true):
   for c in p.props:remove_prop(c)
   m.restore(before);park.habitats.rebuild();park.staff.route_cache.clear();park.guests.rebuild_network();return false
 park.cash-=p.price;park.ledger[2]+=p.price
 undo={"before":before,"after":m.snapshot(),"elapsed":park.elapsed,"cash":park.cash,"ledger":park.ledger.duplicate(),"price":p.price,"props":p.props.duplicate(),"services":p.services.duplicate(),"platforms":p.platforms.duplicate(),"hall":p.hall}
 refresh_world();return true
func validate_functional(p:Dictionary)->bool:
 if park.habitat_art.items.size()+p.props.size()>park.capacity.scaled_limit(park.habitat_art.ITEM_LIMIT):return false
 for c in p.props:
  if not park.habitat_art.free_cell(c,true):return false
 for c in p.services:
  if park.guests.facilities.has(c) or not park.guests.valid_site(c):return false
 if park.guests.platforms.size()+p.platforms.size()>park.capacity.scaled_limit(park.guests.PLATFORM_LIMIT):return false
 for c in p.platforms:
  if park.guests.platforms.has(c) or not park.guests.valid_platform(c):return false
 if p.hall!=null:
  var id:int=park.habitats.region_at(p.hall)
  if not park.rainforest.valid_room(id,"hall") or park.rainforest.room_for(id)!=null or park.rainforest.total_cells()+park.habitats.regions[id].cells.size()>park.rainforest.MAX_CELLS:return false
 return true
func remove_prop(c:Vector2i):
 park.habitat_art.items.erase(c);park.habitat_art.paid.erase(c);park.habitat_art.themes.erase(c);park.habitat_art.rotations.erase(c);park.habitat_art.drop_node(c)
func undo_last()->bool:
 if undo.is_empty() or park.clock.speed!=0 or park.elapsed!=undo.elapsed or park.cash!=undo.cash or park.ledger!=undo.ledger or data().snapshot()!=undo.after:return false
 for c in undo.props:
  if park.habitat_art.items.get(c)!=undo.props[c]:return false
 for c in undo.services:
  if park.guests.facilities.get(c)!=undo.services[c]:return false
 for c in undo.platforms:
  if not park.guests.platforms.has(c):return false
 var after:Dictionary=data().snapshot()
 for c in undo.services:park.guests.facilities.erase(c)
 for c in undo.platforms:park.guests.platforms.erase(c)
 data().restore(undo.before)
 if not topology_ok():
  data().restore(after)
  for c in undo.services:park.guests.facilities[c]=undo.services[c]
  for c in undo.platforms:park.guests.platforms[c]=true
  park.habitats.rebuild();park.staff.route_cache.clear();park.guests.rebuild_network();return false
 for c in undo.props:remove_prop(c)
 for c in undo.services:park.guests.themes.erase(c)
 if undo.hall!=null:park.rainforest.rooms.erase(undo.hall);park.rainforest.reconcile()
 park.cash+=undo.price;park.ledger[2]-=undo.price;undo.clear()
 for animal in park.animals:
  animal.position=data().grounded(animal.position)
  preload("res://ParkAnimalMotion.gd").align_shadow(animal,data())
 for worker in park.staff.workers:
  if not data().is_upper(data().walk_cell(worker.node.position)):worker.node.position=data().grounded(worker.node.position)
 refresh_world();return true
func clear(n:Node):
 for ch in n.get_children():ch.free()
func colored(n:Node3D,p:Vector3,size:Vector3,color:String,yaw:=0.0):
 var q:=Node3D.new();n.add_child(q);q.position=p;q.rotation.y=yaw;PART.box(q,Vector3.ZERO,size,color)
func render_part(n:Node3D,c:Vector2i,r:Dictionary):
 var q:=Node3D.new();n.add_child(q);q.position=data().grounded(data().cell_world(c))+Vector3.UP*float(r.lift)*.5
 q.rotation.y=float(r.turn)*PI/12;q.scale=Vector3.ONE*float(r.scale);PART.build(q,r.kind)
func road_texture(n:Node3D,style_key:String):
 var key:String={"legacy":"pavers","gravel":"gravel","boardwalk":"boardwalk","pavers":"pavers","concrete":"concrete","staff":"concrete"}.get(style_key,"pavers")
 if not road_materials.has(key):road_materials[key]=ART.terrain_material(key)
 var last:Node=n.get_child(n.get_child_count()-1)
 if last is MeshInstance3D:last.material_override=road_materials[key]
 elif last.get_child_count()>0 and last.get_child(0) is MeshInstance3D:last.get_child(0).material_override=road_materials[key]
func detail(n:Node3D,key:String,at:Vector3,size:Vector3,yaw:=0.):
 var piece:=MeshInstance3D.new()
 piece.mesh=preload("res://ParkEnclosure.gd").mesh(key)
 piece.transform=Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),at)
 n.add_child(piece)

func slab(n:Node3D,a:Vector3,b:Vector3,w:float,color:String,rail:bool,steps:=false,texture_key:="") :
 var diff:=b-a
 var horizontal:=Vector3(diff.x,0,diff.z)
 var axis:=diff.normalized()
 var side:=Vector3.UP.cross(horizontal.normalized())
 var up:=axis.cross(side)
 var q:=Node3D.new();n.add_child(q);q.transform=Transform3D(Basis(side,up,axis).orthonormalized(),(a+b)*.5)
 PART.box(q,Vector3(0,-.045,0),Vector3(w,.12,diff.length()+.10),color)
 if not texture_key.is_empty():road_texture(q,texture_key)
 if steps and absf(diff.y)>.5:
  for i in range(8):
   var f:float=(i+.5)/8
   var at:Vector3=a.lerp(b,f)
   colored(n,at+Vector3.UP*.05,Vector3(w,.15,horizontal.length()/8+.03),color,atan2(horizontal.x,horizontal.z))
   if not texture_key.is_empty():road_texture(n,texture_key)
 if rail:
  # Keep posts plumb on slopes. The walking surface and routing stay unchanged.
  var yaw:=atan2(-axis.z,axis.x)
  for x in [-w*.48,w*.48]:
   var center:Vector3=(a+b)*.5+side*x
   if texture_key.is_empty():
    PART.box(q,Vector3(x,.93,0),Vector3(.08,.10,diff.length()+.10),color)
   else:
    var rail_node:=MeshInstance3D.new()
    rail_node.mesh=preload("res://ParkEnclosure.gd").mesh("bridge")
    rail_node.transform=Transform3D(Basis(axis,Vector3.UP,-side).scaled_local(Vector3(diff.length()*.5,1,1)),center)
    n.add_child(rail_node)
    for f in [-.478,.478]:detail(n,"stanchion",center+diff*f,Vector3.ONE,yaw)
func draw_network(n:Node3D,paths:Dictionary,decks:Dictionary,links:Array,preview:=false):
 for c in paths:
  var r:Array=paths[c];var pos:Vector3=data().cell_world(c)
  colored(n,pos+Vector3.UP*.015,Vector3(r[1],.13,r[1]),"94d8a4" if preview else C.ROADS[r[0]][2])
  if not preview:road_texture(n,r[0])
 var alignments:Dictionary={}
 for pair in links:
  var delta:Vector2i=data().physical_cell(pair[1])-data().physical_cell(pair[0])
  for at in pair:
   if decks.has(at):
    var axis:=1 if delta.x!=0 else 2
    alignments[at]=alignments.get(at,0)|axis
 for c in decks:
  var r:Array=decks[c];var pos:Vector3=data().cell_world(data().physical_cell(c));pos.y=float(r[0])
  var along:=int(alignments.get(c,0))
  # The sloped panels already span the node. Flat square pads used to protrude.
  if along in [0,3]:
   colored(n,pos+Vector3.UP*.015,Vector3(r[1],.15,r[1]),"94d8a4" if preview else C.ROADS[r[2]][2])
   if not preview:road_texture(n,r[2])
  # Do not put bridge supports inside an animal enclosure or on another road.
  var cell:Vector2i=data().physical_cell(c)
  if park.habitats.region_at(cell)<0 and not park.staff.road(cell) and not data().wet_cells.has(cell):
   if preview:colored(n,Vector3(pos.x,pos.y*.5,pos.z),Vector3(.18,pos.y,.18),"94d8a4")
   else:detail(n,"pier",Vector3(pos.x,0,pos.z),Vector3(r[1]*.69,pos.y,1),PI/2 if along==1 else 0.)
 var all_links:Array=links.duplicate()
 for c in paths:
  for d in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
   var next:Vector2i=c+d
   if (paths.has(next) or park.staff.road(next)) and not data().fences.has(park.habitats.edge(c,next)) and not all_links.has([c,next]) and not all_links.has([next,c]):all_links.append([c,next])
 for pair in all_links:
  var a:Vector2i=pair[0];var b:Vector2i=pair[1]
  var p:Vector3=data().walk_world(a);var q:Vector3=data().walk_world(b)
  if decks.has(a):p=data().cell_world(data().physical_cell(a));p.y=float(decks[a][0])
  if decks.has(b):q=data().cell_world(data().physical_cell(b));q.y=float(decks[b][0])
  var r:Array=decks.get(a,decks.get(b,[0,paths.get(a,paths.get(b,["legacy",1.5]))[1],"legacy"]))
  var material:String=r[2] if decks.has(a) or decks.has(b) else paths.get(a,paths.get(b,["legacy",1.5]))[0]
  slab(n,p+Vector3.UP*.06,q+Vector3.UP*.06,float(r[1]),"94d8a4" if preview else C.ROADS[material][2],data().is_upper(a) or data().is_upper(b),r.size()>3 and r[3]=="stairs","" if preview else material)
func rebuild():
 if is_instance_valid(park.landscape):park.landscape.woodland.schedule()
 clear(geometry)
 var paths:Dictionary={}
 for c in data().shaped_paths:paths[c]=[data().path_styles.get(c,"legacy"),data().shaped_paths[c],data().curves.has(c)]
 var links:Array=[]
 for a in data().special_edges:
  for b in data().special_edges[a]:
   if a.x<b.x or a.x==b.x and a.y<b.y:links.append([a,b])
 draw_network(geometry,paths,data().decks,links)
 for c in data().modules:
  for r in data().modules[c]:render_part(geometry,c,r)
 # Existing shared terrain material, not a second ecological water layer.
 for c in data().painted:
  if not data().flat_cell(c):continue
  var m:=MeshInstance3D.new();var kind:String=data().painted[c]
  if not material_cache.has(kind):
   var tile:=PlaneMesh.new();tile.size=Vector2(1.99,1.99);tile.material=ART.terrain_material(kind);material_cache[kind]=tile
  m.mesh=material_cache[kind];geometry.add_child(m);m.position=data().grounded(data().cell_world(c))+Vector3.UP*.021
 batch_geometry()
func batch_geometry():
 var groups:Dictionary={}
 for mesh in geometry.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null:continue
  var key:=[mesh.mesh,mesh.material_override]
  if not groups.has(key):groups[key]=[]
  groups[key].append(geometry.global_transform.affine_inverse()*mesh.global_transform)
 clear(geometry)
 for key in groups:
  var multi:=MultiMesh.new();multi.transform_format=MultiMesh.TRANSFORM_3D;multi.mesh=key[0]
  var transforms:Array=groups[key];multi.instance_count=transforms.size()
  for i in transforms.size():multi.set_instance_transform(i,transforms[i])
  var view:=MultiMeshInstance3D.new();view.multimesh=multi;view.material_override=key[1];geometry.add_child(view)
func ui_button(parent:Control,caption:String,action:Callable)->Button:
 var b:=Button.new();b.text=caption;b.custom_minimum_size=Vector2(44,44);parent.add_child(b);b.pressed.connect(action);return b
func option(parent:Control,o:OptionButton,labels:Array):
 parent.add_child(o);o.custom_minimum_size.y=44
 for label in labels:o.add_item(label)
 o.item_selected.connect(func(_i):update_preview())
func setup():
 load_blueprints();rebuild()
 park.ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);panel.offset_left=8;panel.offset_right=-8;panel.offset_top=8
 var col:=VBoxContainer.new();panel.add_child(col)
 var controls:=HFlowContainer.new();col.add_child(controls)
 option(controls,mode,["轉角道路","斜向道路","曲線折線","高架坡道","高架樓梯","建築元件","藍圖放置","群組選取","局部地表","升高","降低","平整","平滑","植栽批次","移動群組","拆除元件"])
 mode.item_selected.connect(func(_i):anchor=null;target=null;destination=null;turn=0;fill_catalogue();update_preview())
 option(controls,catalogue,[]);option(controls,style,["碎石","木板","石磚","混凝土","員工"])
 option(controls,width,["1.0 m","1.5 m","1.8 m"]);width.select(1)
 option(controls,radius,["1×1","3×3","5×5"])
 ui_button(controls,"旋轉",func():turn=(turn+(6 if mode.selected in [6,14] else 1))%24;update_preview())
 ui_button(controls,"縮放",func():scale_factor=1.0 if scale_factor==.75 else 1.25 if scale_factor==1.0 else .75;update_preview())
 ui_button(controls,"高度+",func():lift=(lift+1)%9;update_preview())
 ui_button(controls,"取消選取",func():anchor=null;target=null;destination=null;update_preview())
 ok_button=ui_button(controls,"確認施工",confirm)
 ui_button(controls,"撤銷",func():var success:=undo_last();update_preview();status.text="已撤銷" if success else "僅能撤銷尚未經過營運或其他交易的施工")
 ui_button(controls,"返回",close)
 name_input.placeholder_text="自訂藍圖名稱（群組選取）";name_input.custom_minimum_size.y=44;col.add_child(name_input)
 name_input.hide();status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;col.add_child(status)
 panel.hide();fill_catalogue()
 ui_button(park.ux.settings_row,"自由建造",open)
func fill_catalogue():
 catalogue.clear();name_input.visible=mode.selected==7
 if mode.selected in [5,13]:
  for k in PART.PARTS:
   if mode.selected==5 or k in ["oak","palm","bush","fern","flowers"]:catalogue.add_item(PART.PARTS[k][0]);catalogue.set_item_metadata(catalogue.item_count-1,k)
 elif mode.selected==6:
  for k in PRESETS:catalogue.add_item(PRESETS[k][0]);catalogue.set_item_metadata(catalogue.item_count-1,k)
  for k in user_blueprints:catalogue.add_item(k);catalogue.set_item_metadata(catalogue.item_count-1,k)
 elif mode.selected==8:
  for k in ["grass","mud","jungle","desert","alpine","snow","leaf"]:catalogue.add_item(park.habitat_art.BIOMES[k]);catalogue.set_item_metadata(catalogue.item_count-1,k)
 catalogue.visible=catalogue.item_count>0
 if catalogue.item_count>0:catalogue.select(0)
func open():
 if not park.guide.modal.is_empty() or active:return
 park.ux.open_category("build");park.exit_construction()
 previous_speed=park.clock.speed;park.set_speed(0);park.set_view(false)
 park.guide.modal="advanced_build"
 hidden_controls.clear()
 for child in park.ui.get_children():
  if child is Control and child!=panel and child.visible:hidden_controls.append(child);child.hide()
 active=true;panel.show();park.construction_view.show_grid(true);update_preview()
func close():
 active=false;panel.hide();anchor=null;target=null;clear(ghost);park.terrain_editor.select(null);park.construction_view.show_grid(false);park.construction_view.highlight_habitat([])
 park.guide.modal=""
 for child in hidden_controls:
  if is_instance_valid(child):child.show()
 hidden_controls.clear();park.set_speed(previous_speed);park.refresh()
func tap(p:Vector3):
 var c:Vector2i=data().cell(p)
 if mode.selected==14:
  if anchor==null or destination!=null:anchor=c;target=null;destination=null
  elif target==null:target=c
  else:destination=c
 elif mode.selected in [0,1,2,3,4,7]:
  if anchor==null or target!=null:anchor=c;target=null
  else:target=c
 else:target=c
 update_preview()
func make_preview()->Dictionary:
 if mode.selected in [0,1,2,3,4]:
  if anchor==null or target==null:return bad("點選起點及終點")
  return road_plan(anchor,target,["corner","diagonal","curve","bridge","stairs"][mode.selected],["gravel","boardwalk","pavers","concrete","staff"][style.selected],[1.0,1.5,1.8][width.selected])
 if mode.selected==14:
  if anchor==null or target==null or destination==null:return bad("依序選擇群組兩角，再點選移動目的地")
  return move_plan(anchor,target,destination,int(turn/6)%4)
 if target==null:return bad("請點選園區地格")
 if mode.selected==15:
  if not data().modules.has(target):return bad("此格沒有裝飾元件")
  var p:=new_plan();p.remove_parts=[target];return p
 if mode.selected==5:return part_plan(target,[[Vector2i.ZERO,row(catalogue.get_selected_metadata(),turn,scale_factor,lift)]])
 if mode.selected==6:return blueprint_plan(target,catalogue.get_selected_metadata(),int(turn/6)%4)
 if mode.selected==8:return paint_plan(target,catalogue.get_selected_metadata(),radius.selected)
 if mode.selected==13:
  var out:Array=[]
  for x in range(-radius.selected,radius.selected+1):
   for z in range(-radius.selected,radius.selected+1):out.append([Vector2i(x,z),row(catalogue.get_selected_metadata(),posmod(x+z,8))])
  return part_plan(target,out)
 return bad("選取範圍")
func update_preview():
 if not active:return
 clear(ghost);park.terrain_editor.select(null)
 park.construction_view.preview_edges({},Color.WHITE)
 pending=make_preview()
 var caption:String=pending.get("message","")
 if mode.selected==7:
  if anchor!=null and target!=null:
   var area:=Rect2i(anchor.min(target),(anchor-target).abs()+Vector2i.ONE)
   var cells:Array=[]
   if area.size.x<=12 and area.size.y<=12:
    for x in range(area.position.x,area.end.x):
     for z in range(area.position.y,area.end.y):cells.append(Vector2i(x,z))
   park.construction_view.highlight_habitat(cells)
   caption="輸入名稱後將選區內的裝飾元件儲存為本機藍圖"
  ok_button.disabled=anchor==null or target==null;ok_button.text="儲存群組"
 elif mode.selected in [9,10,11,12]:
  var changes:Dictionary=park.terrain_editor.plan(target,["raise","lower","flat","smooth"][mode.selected-9],radius.selected)
  park.terrain_editor.select(target,radius.selected)
  var cost:int=park.terrain_editor.PRICE*(radius.selected*2+1)
  park.terrain_editor.preview_heights(changes)
  caption="地形預覽：%d 個頂點｜支出 %d"%[changes.size(),cost];ok_button.disabled=changes.is_empty() or park.cash<cost
  ok_button.text="確認地形"
 else:
  park.construction_view.highlight_habitat([anchor] if anchor is Vector2i and target==null else [target] if target is Vector2i else [])
  if pending.valid:
   park.guide.learning_event("free_build","實際預覽 "+str(mode.selected))
   draw_network(ghost,pending.paths,pending.decks,pending.links,true)
   for c in pending.parts:
    for r in pending.parts[c]:render_part(ghost,c,r)
   if not pending.fences.is_empty():
    var plan:={"items":pending.fences.keys(),"styles":pending.fences,"gates":pending.gates}
    park.construction_view.preview_edges(plan,Color("94d8a4") if park.cash>=pending.price else Color("e67062"))
   for c in pending.props:colored(ghost,data().cell_world(c)+Vector3.UP*.35,Vector3(.8,.7,.8),"94d8a4")
   for c in pending.services:colored(ghost,data().cell_world(c)+Vector3.UP*.7,Vector3(1.6,1.4,1.6),"94d8a4")
   for c in pending.platforms:colored(ghost,data().cell_world(c)+Vector3.UP*.2,Vector3(1.7,.4,1.7),"94d8a4")
   for c in pending.paint:colored(ghost,data().grounded(data().cell_world(c))+Vector3.UP*.03,Vector3(1.95,.06,1.95),"94d8a4")
   caption="預覽支出 %d｜旋轉 %d°｜縮放 %.2f｜高度 %.1fm"%[pending.price,turn*15,scale_factor,lift*.5]
  ok_button.text="確認施工";ok_button.disabled=not pending.valid or park.cash<pending.price
 status.text=caption
func confirm():
 if not active:return
 if mode.selected==7:
  if anchor!=null and target!=null and save_group(anchor,target,name_input.text):status.text="已儲存本機藍圖";anchor=null;target=null
  else:status.text="群組無效或無可複製的元件"
  return
 if mode.selected in [9,10,11,12]:
  var before:Dictionary=data().snapshot();var cash_before:int=park.cash
  if park.terrain_editor.sculpt(target,["raise","lower","flat","smooth"][mode.selected-9],radius.selected):
   undo={"before":before,"after":data().snapshot(),"elapsed":park.elapsed,"cash":park.cash,"ledger":park.ledger.duplicate(),"price":cash_before-park.cash,"props":{},"services":{},"platforms":[],"hall":null}
   update_preview()
  return
 var p:=make_preview()
 if apply(p):
  anchor=null;target=null;destination=null;update_preview();status.text="施工完成，已扣除 %d 元"%p.price
 else:status.text="施工未完成：位置、資金或路網不可達"
