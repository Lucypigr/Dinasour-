extends "res://tests/marine_suite.gd"
var out:String
func capture(label:String,extent:Vector2i):
 root.size=extent
 await process_frame
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty() or img.save_jpg(out.path_join(label+".jpg"),.88)!=OK:fails+=1
 print("V11_FRAME ",JSON.stringify({"name":label,"width":extent.x,"height":extent.y,"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"video_mem":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED)}))
func run():
 var headless:bool=DisplayServer.get_name()=="headless"
 out=OS.get_environment("POND_VISUAL_DIR")
 DirAccess.make_dir_recursive_absolute(out)
 await fresh("user://v11-visual-hall.cfg")
 p.sandbox=true
 var d:RefCounted=p.construction
 var corners:=[Vector2i(6,2),Vector2i(12,2),Vector2i(12,8),Vector2i(6,8)]
 check(d.commit(d.path_preview(Vector2i(6,1),Vector2i(18,1)),p.cash),"road")
 for j in 4:check(d.commit(d.fence_preview(corners[j],corners[(j+1)%4]),p.cash),"fence")
 check(d.commit(d.gate_preview(d.edge_center(Vector3i(6,2,0))),p.cash),"gate")
 p.habitats.rebuild();p.reconcile_habitats();p.guests.reconcile();p.construction_view.rebuild()
 var c:=Vector2i(6,2)
 check(p.rainforest.edit(c,"hall"),"glass greenhouse")
 for x in range(6,12):check(p.rainforest.edit(Vector2i(x,1),"canopy"),"walkway")
 for pair in [["palm",Vector2i(8,3)],["fern",Vector2i(7,4)],["bamboo",Vector2i(10,4)],["rockery",Vector2i(9,5)],["spring",Vector2i(8,6)],["palm",Vector2i(10,6)],["bush",Vector2i(11,3)],["fern",Vector2i(7,7)]]:
  check(p.habitat_art.place(pair[0],pair[1]),"paid scenery "+pair[0])
 p.market.select_species("capybara");p.market.target=c;check(p.market.buy(),"hall animal")
 p.market.close()
 for key in ["green_iguana","amazon_milk_frog","ball_python"]:
  p.market.select_species(key);check(p.market.quick_build(),key+" box");check(p.market.buy(),key+" purchase");p.market.close()
 for n in 6:
  var g:Dictionary=p.guests.spawn(true)
  if not g.is_empty():p.guests.goal(g,Vector2i(6+n,1),"roam")
 for n in 300:p.guests.step(.1)
 p.habitat_art.close()
 if headless:
  p.persist()
  var cfg:=ConfigFile.new()
  if cfg.load(p.save_path)!=OK:quit(1);return
  preload("res://ParkSaveSlots.gd").stamp(cfg,"sandbox","V1.1 熱帶雨林驗收")
  var body:=cfg.encode_to_text()
  var file:=FileAccess.open(out.path_join("rainforest-fixture.pond"),FileAccess.WRITE)
  file.store_string(JSON.stringify({"format":"pond-journal-save-1","body":body,"sha256":body.sha256_text()}))
  print("FIXTURE FAILURES ",fails);p.queue_free();await process_frame;quit(1 if fails else 0);return
 p.ui.visible=false;p.set_view(false)
 p.camera_control.center=d.cell_world(Vector2i(10,4));p.camera_control.overview_size=29;p.camera_control.heading=3.5;p.camera_control.apply_overview()
 p.rainforest.roof_mode=2
 await capture("01-rainforest-glass",Vector2i(932,430))
 p.rainforest.roof_mode=1
 await capture("02-rainforest-roof-hidden",Vector2i(932,430))
 p.ui.visible=true;p.open_rainforest();p.habitat_art.target=c;p.habitat_art.update()
 await capture("03-mobile-build",Vector2i(932,430))
 p.habitat_art.close();p.ui.visible=false
 for i in range(3,p.animals.size()):
  var key:String=p.population.records[i].species
  p.selected=i;p.set_view(true)
  p.camera_control.orbit=.7;p.camera_control.eye_height=.46;p.track_subject()
  await capture("04-"+key,Vector2i(932,430))
 p.ui.visible=true
 p.guide.open_encyclopedia("amazon_milk_frog",4)
 await capture("05-encyclopedia-frog",Vector2i(932,430))
 p.guide.close_gallery()
 print("VISUAL FAILURES ",fails)
 p.queue_free();await process_frame;quit(1 if fails else 0)
