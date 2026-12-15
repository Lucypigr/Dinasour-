extends Node
var park:Node
var panel:=PanelContainer.new()
var body:=VBoxContainer.new()
var preview:MeshInstance3D
var target:=1
func _init(p:Node):park=p
func build_ui():
 var b:=Button.new();b.text="土地／園區";b.custom_minimum_size.y=44
 park.ux.settings_row.add_child(b);b.pressed.connect(open)
 park.ui.add_child(panel);panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 panel.offset_left=8;panel.offset_right=-8;panel.offset_top=8;panel.offset_bottom=-8
 var sc:=ScrollContainer.new();panel.add_child(sc);sc.add_child(body);body.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 panel.hide()
 preview=MeshInstance3D.new();park.add_child(preview);preview.hide()
func label(t:String):
 var l:=Label.new();l.text=t;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body.add_child(l)
func button(t:String,action:Callable)->Button:
 var b:=Button.new();b.text=t;b.custom_minimum_size.y=44;body.add_child(b);b.pressed.connect(action);return b
func open():
 if not park.guide.modal.is_empty():return
 park.guide.pause_for_modal();park.guide.modal="expansion";park.set_speed(0)
 panel.show();rebuild()
func close():
 panel.hide();preview.hide();park.guide.modal="";park.guide.resume_from_modal()
func show_boundary(index:int):
 var d:RefCounted=park.construction
 var end:int=d.MIN+d.SIZES[index]
 var mesh:=ImmediateMesh.new();var mat:=StandardMaterial3D.new();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.albedo_color=Color("ffda7c")
 mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
 var corners:=[Vector2i(d.MIN,d.MIN),Vector2i(end,d.MIN),Vector2i(end,end),Vector2i(d.MIN,end)]
 for i in 4:
  for j in [i,(i+1)%4]:mesh.surface_add_vertex(d.vertex_world(corners[j])+Vector3.UP*.15)
 mesh.surface_end();preview.mesh=mesh;preview.show()
 park.camera_control.center=d.vertex_world(Vector2i(end,end))*0.5+d.vertex_world(Vector2i(d.MIN,d.MIN))*0.5
 park.camera_control.overview_size=d.SIZES[index]*d.CELL*1.1;park.set_view(false)
 # Preview the actual map unobstructed, then reopen for purchase.
 close();preview.show();park.info="金色為擴建後邊界；再次開啟土地／園區確認購地。";park.refresh()
func buy(index:int):
 if park.expand_park(index):preview.hide()
 rebuild()
func rebuild():
 for n in body.get_children():body.remove_child(n);n.queue_free()
 label("園區土地與容量")
 label("%d × %d 格｜每格 2 公尺｜西側入口不變"%[park.construction.SIZES[park.construction.size_index],park.construction.SIZES[park.construction.size_index]])
 label("動物及預留 %d/%d｜員工 %d/%d｜遊客 %d/%d"%[park.population.pending_count(),park.capacity.animal_limit(),park.staff.workers.size(),park.capacity.staff_limit(),park.visitors.size(),park.capacity.guest_limit()])
 button("返回",close)
 for i in [1,2]:
  if not park.capacity.can_expand(i):continue
  var n:int=park.construction.SIZES[i]
  button("預覽 %d × %d 邊界"%[n,n],show_boundary.bind(i))
  button("購買 %d × %d｜$%d"%[n,n,park.capacity.land_price(i)],buy.bind(i)).disabled=not park.sandbox and park.cash<park.capacity.land_price(i)
 if park.challenge.id.is_empty() and park.construction.size_index>0:
  var tier:Array=park.capacity.TIERS[park.construction.size_index]
  label("實驗性容量（未經 iPhone 高容量效能驗證）：%d 動物／%d 員工／%d 遊客"%tier)
  button("實驗容量："+("開啟" if park.capacity.experimental else "關閉"),func():
   park.capacity.set_experimental(not park.capacity.experimental);park.persist();rebuild()
  )
 label("園區區域（26 × 26 格）")
 var max_zone:=ceili(park.construction.SIZES[park.construction.size_index]/26.0)
 for x in max_zone:
  for z in max_zone:
   var id:=Vector2i(x,z)
   var stats:=zone_stats(id)
   var suggested:=ceili((stats[0]+stats[4]*2+stats[5]*.25+stats[6]*2)/12.0)
   label("%s｜動物 %d｜員工 %d（忙碌 %d）｜遊客 %d｜缺料 %d｜垃圾／廢物 %d｜維修 %d｜建議人力缺額 %d（遊戲估算）"%[park.capacity.zone_name(id),stats[0],stats[1],stats[2],stats[3],stats[4],stats[5],stats[6],maxi(0,suggested-stats[1])])
   var line:=LineEdit.new();line.text=park.capacity.zone_name(id);line.max_length=24;body.add_child(line)
   button("儲存區域名稱",func():park.capacity.rename(id,line.text);park.persist();rebuild())
   if not park.staff.workers.is_empty():
    button("將目前選取員工派至此區",func():park.assign_staff(Vector3i(id.x,id.y,1));rebuild())
   button("定位區域",func():
    park.camera_control.center=park.construction.cell_world(Vector2i(park.construction.MIN,park.construction.MIN)+id*26+Vector2i(13,13));park.camera_control.overview_size=54;park.set_view(false);close()
   )
func zone_stats(id:Vector2i)->Array:
 var result:=[0,0,0,0,0,0,0]
 for a in park.animals:
  if park.capacity.zone(park.construction.cell(a.position))==id:result[0]+=1
 for w in park.staff.workers:
  if park.capacity.zone(park.construction.cell(w.node.position))==id:
   result[1]+=1
   if w.state not in ["idle","rest"]:result[2]+=1
 for g in park.visitors:
  if park.capacity.zone(park.construction.cell(g.node.position))==id:result[3]+=1
 for supply in [park.habitat_food,park.habitat_meat]+park.specialist_food.values():
  for c in supply:
   if park.capacity.zone(c)==id and supply[c]<=1:result[4]+=1
 for supply in [park.staff.waste,park.staff.litter]:
  for c in supply:
   if park.capacity.zone(c)==id:result[5]+=int(supply[c])
 for c in park.staff.condition:
  if park.capacity.zone(c)==id and park.staff.condition[c]<60:result[6]+=1
 return result
