extends SceneTree
## Real Compatibility renderer wetland acceptance using purchased animals.
const S=preload("res://ParkSpecies.gd")
var p:Node
var out:String
var failures:=0
func _initialize():call_deferred("run")
func capture(label:String,size:Vector2i):
 root.size=size
 await process_frame
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var image:=root.get_texture().get_image()
 if image.is_empty() or image.save_png(out.path_join(label+".png"))!=OK:failures+=1
 print("WETLAND FRAME ",JSON.stringify({"name":label,"width":image.get_width(),"height":image.get_height(),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"fps":Engine.get_frames_per_second()}))
func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 out=OS.get_environment("POND_VISUAL_DIR")
 if out.is_empty():out="/tmp/pond243-visual-wet"
 DirAccess.make_dir_recursive_absolute(out)
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase243-visual.cfg"
 DirAccess.remove_absolute(p.save_path)
 root.add_child(p)
 p.set_process(false)
 p.set_speed(1)
 p.cash=1000000
 p.sandbox=true
 p.guide.dismiss()
 var data:RefCounted=p.construction
 if not data.commit(data.path_preview(Vector2i(6,1),Vector2i(13,1)),p.cash):quit(1);return
 var corners:=[Vector2i(6,2),Vector2i(14,2),Vector2i(14,10),Vector2i(6,10)]
 for j in 4:
  if not data.commit(data.fence_preview(corners[j],corners[(j+1)%4]),p.cash):quit(1);return
 if not data.commit(data.gate_preview(data.edge_center(Vector3i(6,2,0))),p.cash):quit(1);return
 p.habitats.rebuild()
 p.reconcile_habitats()
 p.guests.reconcile()
 p.construction_view.rebuild()
 var center:=Vector2i(9,5)
 for kind in ["shallow","deep","deep"]:
  if not p.wetland.edit(center,kind,kind=="shallow"):quit(1);return
 for row in [[Vector2i(8,5),"water_reeds"],[Vector2i(10,5),"underwater_rock"],[Vector2i(8,3),"fish_feeder"],[Vector2i(9,3),"filter"],[Vector2i(10,3),"penguin_deck"],[Vector2i(7,5),"beaver_lodge"],[Vector2i(11,5),"croc_bask"],[Vector2i(9,7),"turtle_bask"],[Vector2i(9,1),"glass_view"],[Vector2i(10,1),"wet_boardwalk"],[Vector2i(8,4),"float_log"],[Vector2i(10,6),"water_toy"]]:
  if not p.wetland.place(row[0],row[1]):quit(1);return
 p.camera_control.center=data.cell_world(center)
 p.camera_control.overview_size=23
 p.set_view(false)
 p.ui.visible=false
 await capture("01-wetland-overview",Vector2i(900,506))
 p.ui.visible=true
 p.ux.open_category("habitat")
 p.habitat_art.category=9
 p.habitat_art.target=center
 p.habitat_art.update()
 await capture("02-portrait-water-tool",Vector2i(390,844))
 await capture("03-landscape-water-tool",Vector2i(844,390))
 p.exit_habitat()
 p.ui.visible=false
 var selected:String=OS.get_environment("POND_SPECIES_FILTER")
 for k in S.PHASE243:
  if not selected.is_empty() and not selected.split(",").has(k):continue
  p.market.select_species(k)
  p.market.target=Vector2i(6,2)
  if not p.market.buy():
   push_error("Market "+k+" "+p.market.status);failures+=1;continue
  p.market.close()
  var i:int=p.animals.size()-1
  var uid:int=p.population.records[i].id
  p.camera_control.center=p.animals[i].position
  p.camera_control.overview_size=maxf(2.2,float(S.DATA[k].length)*1.7)
  p.set_view(false)
  await capture(k+"-land",Vector2i(640,360))
  if not p.wetland.start(i):
   push_error("Water route "+k);failures+=1;continue
  var sample_route:bool=OS.get_environment("POND_ROUTE")==k
  if sample_route:
   p.players[i].callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   p.camera_control.center=p.construction.cell_world(p.wetland.states[uid].goal).lerp(p.animals[i].position,.42)
   p.camera_control.overview_size=maxf(12.,float(S.DATA[k].length)*3.15)
   p.set_view(false)
   root.size=Vector2i(640,360)
   await process_frame
   await RenderingServer.frame_post_draw
  var frame:=0
  var phases:Dictionary={}
  for j in 500:
   p.wetland.step_animal(i,.1)
   p.players[i].advance(.1)
   if sample_route:
    if not p.wetland.states.has(uid):break
    phases[p.wetland.states[uid].phase]=true
    if j%2==0:
     await RenderingServer.frame_post_draw
     var image:=root.get_texture().get_image()
     if image.is_empty() or image.save_png(out.path_join("%s-%04d.png"%[k,frame]))!=OK:failures+=1
     frame+=1
   elif p.wetland.states.has(uid) and p.wetland.states[uid].phase=="water" and p.wetland.states[uid].time>3.4:break
  if sample_route:
   print("ROUTE ",k," ",frame," ",phases)
   if p.wetland.states.has(uid) or not phases.has("water") or p.wetland.wet_cells.has(p.construction.cell(p.animals[i].position)):failures+=1
  p.camera_control.center=p.animals[i].position
  p.camera_control.overview_size=maxf(2.6,float(S.DATA[k].length)*1.8)
  p.set_view(false)
  await capture(k+("-return" if sample_route else "-water"),Vector2i(640,360))
  if k=="rockhopper":
   p.wetland.observe(Vector2i(9,1))
   await capture("04-underwater-glass",Vector2i(640,360))
   p.wetland.observe(Vector2i(9,1))
  p.wetland.release(uid)
  p.market.sale_id=uid
  if not p.market.sell():failures+=1
  await process_frame
 print("WETLAND VISUAL FAILURES ",failures)
 p.queue_free()
 await process_frame
 quit(failures)
