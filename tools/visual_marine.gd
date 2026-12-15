extends "res://tests/marine_suite.gd"
var out:String
func capture(label:String,size:Vector2i):
 root.size=size
 await process_frame
 await RenderingServer.frame_post_draw
 await RenderingServer.frame_post_draw
 var img:=root.get_texture().get_image()
 if img.is_empty() or img.save_png(out.path_join(label+".png"))!=OK:fails+=1
 print("MARINE FRAME ",JSON.stringify({"name":label,"width":img.get_width(),"height":img.get_height(),"draw_calls":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),"video_mem":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),"static_mem":OS.get_static_memory_usage(),"fps":Engine.get_frames_per_second()}))
func focus(i:int):
 var a:Node3D=p.animals[i]
 var k:String=p.population.records[i].species
 var length:float=S.DATA[k].length
 var r:float=maxf(.85,length*.75)
 var pos:Vector3=a.position+Vector3.UP*minf(length*.16,.65)
 p.camera.projection=Camera3D.PROJECTION_PERSPECTIVE;p.camera.fov=58
 p.camera.position=pos+a.global_basis.x.normalized()*r*1.65+Vector3.UP*r*.42-a.global_basis.z.normalized()*r*.55
 p.camera.look_at(pos)
func run():
 if DisplayServer.get_name()=="headless":quit(1);return
 out=OS.get_environment("POND_VISUAL_DIR")
 DirAccess.make_dir_recursive_absolute(out)
 await fresh("user://marine-visual.cfg")
 p.sandbox=true;p.set_speed(1)
 var c:=build_enclosure()
 var id:int=p.habitats.region_at(c)
 check(p.aquarium.preset(c,"reef"),"reef preset")
 var top:=Vector2i(8,2)
 p.aquarium.edit(top,"deepen")
 for n in [Vector2i(10,4),Vector2i(12,6),Vector2i(14,8),Vector2i(16,6)]:p.aquarium.place(n,"coral")
 for n in [Vector2i(10,7),Vector2i(12,9),Vector2i(14,5)]:p.aquarium.place(n,"seagrass")
 p.aquarium.tunnel_edit(top,"entrance")
 for z in range(3,13):p.aquarium.tunnel_edit(Vector2i(8,z),"straight")
 p.aquarium.tunnel_edit(Vector2i(8,13),"entrance")
 p.construction_view.rebuild();p.aquarium.draw()
 p.camera_control.center=p.construction.cell_world(Vector2i(12,7));p.camera_control.overview_size=38;p.set_view(false)
 p.ui.visible=false
 await capture("01-reef-overview",Vector2i(900,506))
 p.ui.visible=true;p.open_aquarium();p.habitat_art.target=c;p.habitat_art.update()
 await capture("02-portrait-tool",Vector2i(390,844));await capture("03-landscape-tool",Vector2i(844,390))
 p.habitat_art.close();p.ui.visible=false
 for k in ["blue_tang","ocellaris_clownfish","threadfin_butterflyfish"]:
  p.market.select_species(k);p.market.target=c
  if p.market.buy():
   p.animals[-1].position=p.construction.cell_world(Vector2i(8,7+(p.animals.size()%3)))+Vector3.UP*2.25
   p.market.close()
 var g:Dictionary=p.guests.spawn(false)
 g.node.position=p.construction.cell_world(Vector2i(8,1))
 if p.aquarium.choose_guest(g):
  for n in 320:
   p.guests.step(.1)
   if p.construction.cell(g.node.position).y==7:break
  p.aquarium.observe(Vector2i(8,6));await capture("04-underwater-guest",Vector2i(900,506));p.aquarium.observe(Vector2i(8,6))
 var selected:String=OS.get_environment("POND_SPECIES_FILTER")
 # One independent, correctly-sized tank per species; actual purchase and motion.
 for k in S.PHASE245:
  if not selected.is_empty() and not selected.split(",").has(k):continue
  await fresh("user://marine-visual-"+k+".cfg")
  p.sandbox=true;p.set_speed(1);c=build_enclosure();setup_tank(k,c)
  p.construction_view.rebuild();p.market.select_species(k);p.market.target=c
  if not p.market.buy():fails+=1;continue
  p.market.close();p.ui.visible=false
  var i:int=p.animals.size()-1
  for n in 50:p.step_animal(i,.1);p.players[i].advance(.1)
  focus(i);await capture(k+"-swim",Vector2i(720,420))
  for n in 20:p.step_animal(i,.1);p.players[i].advance(.1)
  focus(i);await capture(k+"-motion",Vector2i(720,420))
 print("MARINE VISUAL FAILURES ",fails)
 p.queue_free();await process_frame;quit(1 if fails else 0)
