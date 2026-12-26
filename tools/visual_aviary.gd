extends SceneTree
## Native compatibility-rendered acceptance. Purchases, flight, eggs and guest routes
## use the same simulation methods as the interactive game.
const S=preload("res://ParkSpecies.gd")
var p:Node
var out:String
var failures:=0
func _initialize():call_deferred("run")
func follow(a:Node3D):
 var center:Vector3=p.construction.cell_world(Vector2i(12,8))
 var toward:=center-a.position
 p.camera_control.orbit=atan2(toward.z,toward.x)+.35
 p.track_subject()
func capture(label:String,size:Vector2i):
 root.size=size
 await process_frame
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty() or img.save_png(out.path_join(label+".png"))!=OK:failures+=1
 print("AVIARY FRAME ",JSON.stringify({"name":label,"width":img.get_width(),"height":img.get_height(),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"fps":Engine.get_frames_per_second()}))
func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 out=OS.get_environment("POND_VISUAL_DIR")
 if out.is_empty():out="/tmp/pond244-visual"
 DirAccess.make_dir_recursive_absolute(out)
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase244-visual.cfg";DirAccess.remove_absolute(p.save_path)
 root.add_child(p);p.set_process(false);p.set_speed(1);p.cash=1000000;p.sandbox=true;p.guide.dismiss()
 var data:RefCounted=p.construction
 if not data.commit(data.path_preview(Vector2i(6,1),Vector2i(17,1)),p.cash):quit(1);return
 var corners:=[Vector2i(6,2),Vector2i(18,2),Vector2i(18,14),Vector2i(6,14)]
 for j in 4:
  if not data.commit(data.fence_preview(corners[j],corners[(j+1)%4]),p.cash):quit(1);return
 if not data.commit(data.gate_preview(data.edge_center(Vector3i(6,2,0))),p.cash):quit(1);return
 p.habitats.rebuild();p.reconcile_habitats();p.guests.reconcile();p.construction_view.rebuild()
 var target:=Vector2i(6,2)
 if not p.aviary.build_wall(target,"reinforced") or not p.aviary.build_roof(target,"dome") or not p.aviary.build_door(target,"double"):quit(1);return
 for pair in [[Vector2i(7,4),"small_perch"],[Vector2i(10,4),"high_roost"],[Vector2i(13,9),"large_perch"],[Vector2i(15,11),"ptero_platform"],[Vector2i(8,8),"nest_box"],[Vector2i(10,9),"high_nest"],[Vector2i(7,9),"ground_nest"],[Vector2i(11,4),"fruit_rack"],[Vector2i(16,1),"high_walk"],[Vector2i(16,7),"raptor_feed"]]:
  if not p.aviary.place(pair[0],pair[1]):failures+=1
 for pair in [[Vector2i(7,6),"palm"],[Vector2i(8,6),"tree"],[Vector2i(15,4),"boulder"],[Vector2i(15,6),"bush"]]:
  p.habitat_art.place(pair[1],pair[0])
 p.camera_control.center=data.cell_world(Vector2i(12,7));p.camera_control.overview_size=38;p.set_view(false);p.ui.visible=false
 await capture("01-aviary-overview",Vector2i(900,506))
 p.ui.visible=true;p.ux.open_category("habitat");p.habitat_art.category=10;p.habitat_art.target=target;p.habitat_art.update()
 await capture("02-portrait-tool",Vector2i(390,844));await capture("03-landscape-tool",Vector2i(844,390))
 p.exit_habitat();p.ui.visible=false
 for prop in p.aviary.root.get_children():
  if not prop.has_meta("aviary_cell"):continue
  var cell:Vector2i=prop.get_meta("aviary_cell")
  var top:float=p.construction.grounded(data.cell_world(cell)).y+p.aviary.PROPS[p.aviary.props[cell]][2]
  var bounds:AABB=prop.transform*prop.get_aabb()
  if absf(bounds.end.y-top)>.001:
   push_error("Landing height mismatch "+str(cell))
   failures+=1
 var selected:String=OS.get_environment("POND_SPECIES_FILTER")
 for k in S.PHASE244:
  if not selected.is_empty() and not selected.split(",").has(k):continue
  p.market.select_species(k);p.market.target=target
  if not p.market.buy():failures+=1;continue
  p.market.close()
  var i:int=p.animals.size()-1;var uid:int=p.population.records[i].id
  var a:Node3D=p.animals[i];p.selected=i;p.set_view(true)
  if k not in S.PTEROSAURS:p.camera_control.eye_distance=maxf(2.1,float(S.FLIGHT[k][0])*1.3)
  follow(a)
  p.players[i].play("idle");p.players[i].advance(.25)
  await capture(k+"-ground",Vector2i(720,420))
  if S.FLIGHT[k][0]>0:
   p.hunger[i]=100.;p.welfare.individuals[i].energy=100.;p.welfare.individuals[i].water=100.
   if not p.aviary.start(i):failures+=1
   var phases:Dictionary={}
   for j in 2600:
    if not p.aviary.states.has(uid):break
    p.aviary.step_animal(i,.085);p.players[i].advance(.085)
    var s:Dictionary=p.aviary.states.get(uid,{})
    var phase:String=s.get("phase","")
    if phase in ["takeoff","cruise","land","perch"] and not phases.has(phase) and (a.position.y>.75 or phase=="perch"):
     # A phase transition happens after animation selection on the arrival tick.
     if phase=="perch" and s.time<.51:continue
     if phase in ["land","cruise"] and s.time<.17:continue
     phases[phase]=true;follow(a)
     await capture(k+"-"+phase,Vector2i(720,420))
   if not phases.has("cruise"):failures+=1
   p.aviary.release(uid)
  if k=="blue_yellow_macaw":
   var parent:Dictionary=p.population.records[i]
   var mate:Dictionary=p.population.founder(9000,"mate","M",6.0,.5,k)
   parent.pregnancy={"remaining":.1,"child":p.population.offspring(parent,mate),"nest":Vector2i(8,8)}
   p.population.finish_pregnancy(i)
   p.set_view(false);p.camera_control.center=data.cell_world(Vector2i(8,8))+Vector3.UP;p.camera_control.overview_size=4.8;p.camera_control.apply_overview()
   await capture("04-nesting-egg",Vector2i(720,420))
   p.population.step(100)
   p.guests.refresh_views()
   var guest:Dictionary=p.guests.spawn(false)
   var dest:=Vector2i(16,1)
   var view:Dictionary={}
   for v in p.guests.views:
    if v.cell==dest:view=v;break
   if not view.is_empty() and p.guests.goal(guest,dest,"view"):
    guest.view_key=view.key
    for j in 700:
     p.guests.step(.1)
     if guest.path.is_empty():break
    p.camera_control.center=data.cell_world(dest)+Vector3.UP;p.camera_control.overview_size=8;p.camera_control.apply_overview()
    await capture("05-high-guest-walk",Vector2i(720,420))
   else:failures+=1
   # Remove the hatchling to keep subsequent habitats compatible and uncluttered.
   if p.animals.size()>i+1:
    p.population.records[-1].age=S.DATA[k].adult+1.0
    p.market.sale_id=p.population.records[-1].id
    if not p.market.sell():failures+=1
  p.market.sale_id=uid
  if not p.market.sell():failures+=1
  await process_frame
 print("AVIARY VISUAL FAILURES ",failures)
 p.queue_free();await process_frame;quit(failures)
