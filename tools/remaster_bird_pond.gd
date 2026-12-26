extends "res://tests/aviary_suite.gd"
var dest:String

func _initialize():call_deferred("film")

func shot(label:String):
 p.track_subject()
 for j in 3:await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png(dest.path_join(label+".png"))==OK,label)

func film():
 dest=OS.get_environment("POND_VISUAL_DIR")
 if dest.is_empty() or OS.get_environment("XDG_DATA_HOME").is_empty() or DisplayServer.get_name()=="headless":
  quit(2)
  return
 DirAccess.make_dir_recursive_absolute(dest)
 seed(470)
 root.size=Vector2i(680,396)
 for key in ["great_white_pelican","white_stork"]:
  await fresh("user://"+key+".cfg")
  p.sandbox=true
  p.set_speed(1)
  build_enclosure()
  var target:=Vector2i(6,2)
  check(p.aviary.build_wall(target,"reinforced") and p.aviary.build_roof(target,"dome") and p.aviary.build_door(target,"double"),"sealed")
  var pond:=Vector2i(13,8)
  check(p.wetland.edit(pond,"shallow",true),"shallows")
  check(p.wetland.edit(pond,"deep"),"pool")
  var box:=Vector2i(12,6)
  var feed:bool=key=="great_white_pelican"
  if feed:check(p.wetland.place(box,"fish_feeder"),"fish feeder")
  p.market.select_species(key)
  p.market.target=target
  if not p.market.buy():check(false,key+" buy");continue
  p.market.close()
  var i:int=p.animals.size()-1
  var uid:int=p.population.records[i].id
  if feed:
   check(p.staff.build("prep"),"food preparation")
   p.staff.refresh_board()
   for job in p.staff.job_candidates({"zone":null}):
    if job.get("diet")=="fish":
     p.staff.complete_job({"job":job})
     break
   check(p.food_supply("fish").get(box)==3,"stocked")
  p.hunger[i]=80.
  p.welfare.individuals[i].water=100.
  p.welfare.individuals[i].energy=100.
  p.selected=i
  p.set_view(true)
  p.ui.visible=false
  p.camera_control.eye_distance=2.95 if key=="great_white_pelican" else 2.3
  var player:AnimationPlayer=p.players[i]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  if not p.wetland.start(i):check(false,key+" start");continue
  var samples:=0
  var scoops:=0
  var crossed:=false
  for step in 1200:
   if not p.wetland.states.has(uid):break
   p.wetland.step_animal(i,.08)
   player.advance(.08)
   var state:Dictionary=p.wetland.states.get(uid,{})
   if state.is_empty():break
   if not crossed and p.construction.wet_cells.has(p.construction.cell(p.animals[i].position)):
    await shot(key+"-bank")
    crossed=true
   if state.phase=="water" and samples<12 and state.time>=.6+samples*.22:
    await shot(key+"-%02d"%samples)
    samples+=1
   if feed and state.phase=="water" and state.time>4.0+scoops*.24 and scoops<8:
    check(player.current_animation=="water_forage","scoop maintained")
    await shot("scoop-%02d"%scoops)
    var angle:float=p.camera_control.orbit
    p.camera_control.orbit=angle+PI*.5
    await shot("side-%02d"%scoops)
    p.camera_control.orbit=angle
    scoops+=1
  if feed:check(scoops==8 and p.food_supply("fish").get(box)==2 and p.hunger[i]==100.,"one ration consumed")
  check(samples==12 and crossed and not p.wetland.states.has(uid),key+" returned")
  await shot(key+"-return")
 p.queue_free()
 await process_frame
 quit(int(failures>0))
