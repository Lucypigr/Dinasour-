extends SceneTree
const PARK=preload("res://Park.gd")
var p:Node
func _initialize():call_deferred("run")
func capture(name:String,size:Vector2i):
 root.size=size
 await process_frame;await process_frame
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 var path:=OS.get_environment("P30_VISUAL").path_join(name+".jpg")
 if img.is_empty() or img.save_jpg(path,.88)!=OK:push_error("capture failed "+name)
 print("FRAME ",name," ",img.get_size()," draws=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," particles=",p.climate.flecks.multimesh.instance_count if is_instance_valid(p.climate.flecks) and p.climate.flecks.visible else 0)
func button(n:Node,v:String)->Button:
 if n is Button and n.text==v and n.is_visible_in_tree():return n
 for child in n.get_children():
  var found:=button(child,v)
  if found!=null:return found
 return null
func tap(b:Button):
 var sc:=b.get_parent()
 while sc!=null and not sc is ScrollContainer:sc=sc.get_parent()
 if sc is ScrollContainer:sc.ensure_control_visible(b)
 await process_frame;await process_frame
 var down:=InputEventScreenTouch.new();down.index=0;down.position=b.get_global_rect().get_center();down.pressed=true
 Input.parse_input_event(down);await process_frame
 var up:=InputEventScreenTouch.new();up.index=0;up.position=down.position;up.pressed=false
 Input.parse_input_event(up);await process_frame;await process_frame
func run():
 root.size=Vector2i(932,430)
 PARK.session_slot={"mode":"career","name":"季節測試","path":"user://phase30-render.cfg"}
 p=load("res://Park.tscn").instantiate();root.add_child(p);p.set_process(false)
 await process_frame
 print("DEFAULT ",p.climate.enabled," tutorial protected ",not p.climate.active())
 p.guide.dismiss();p.cash=2200 # explicit fixture start; construction remains paid
 p.market.select_species("deer");p.market.quick_build(5);p.market.close()
 var n:=0
 for r in p.habitats.regions:
  for cell in r.cells:
   if p.habitat_art.free_cell(cell) and n<4:
    if p.habitat_art.place(["climate_heater","climate_rest","climate_cooler","rain_shelter"][n],cell):n+=1
 p.camera_control.center=Vector3(6,0,0)
 if not p.habitats.regions.is_empty():
  var region:Dictionary=p.habitats.regions[0]
  var center:=Vector3.ZERO
  for cell in region.cells:center+=p.construction.cell_world(cell)
  p.camera_control.center=center/region.cells.size()
 p.camera_control.overview_size=19;p.camera_control.apply_overview();p.ui.hide()
 var c:Node=p.climate
 c.set_enabled(false);await capture("baseline",Vector2i(932,430));c.set_enabled(true)
 for i in 4:
  c.day=i*7+1;c.schedule.clear();c.fill();c.kind=["rain","heat","cloud","snow"][i];c.temp=[15,34,16,-3][i];c.wetness=float(i==0);c.snow=float(i==3)
  c.light_factor=.50 if i==3 else .85
  c.visuals(.2);p.refresh();await capture(["spring-rain","summer-heat","autumn-leaves","winter-snow"][i],Vector2i(932,430))
 c.effects=false;c.visuals(.2);p.refresh();await capture("winter-effects-off",Vector2i(932,430));c.effects=true
 p.ui.show()
 var errors:=0
 for size in [Vector2i(932,430),Vector2i(390,844)]:
  root.size=size;await process_frame;await process_frame
  var b:=button(p.ui,"管理")
  if b==null:print("FAIL no management");errors+=1;continue
  await tap(b)
  b=button(p.management.panel,"氣候")
  if b==null:print("FAIL climate tab");errors+=1;continue
  await tap(b)
  if p.management.tab!=8:print("FAIL touch climate ",size);errors+=1
  else:print("PASS touch climate ",size)
  await capture("climate-%dx%d"%[size.x,size.y],size)
  p.management.close()
 p.queue_free();await process_frame
 quit(1 if errors>0 else 0)
