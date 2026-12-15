extends SceneTree
const PARK=preload("res://Park.gd")
const SLOTS=preload("res://ParkSaveSlots.gd")
var fails:=0
var p:Node
var title:Node
func _initialize():call_deferred("run")
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func fresh(path:String,mode:="",name:String="測試園區"):
 if is_instance_valid(p):p.queue_free();await process_frame
 if not mode.is_empty():
  PARK.session_slot={"path":path,"mode":mode,"name":name}
  p=load("res://Park.tscn").instantiate()
 else:
  p=load("res://Park.tscn").instantiate();p.save_path=path
 root.add_child(p);p.set_process(false);p.performance_mode.set_process(false)
 p.guide.dismiss();p.set_speed(0)
 await process_frame
func inside(c:Control,extent:Vector2i)->bool:
 var rect:=c.get_global_rect()
 return c.is_visible_in_tree() and rect.position.x>=-1 and rect.position.y>=-1 and rect.end.x<=extent.x+1 and rect.end.y<=extent.y+1
func layout(c:Control,extent:Vector2i,caption:String):
 await process_frame;await process_frame
 if not inside(c,extent):print("RECT ",caption," ",c.get_global_rect()," ",extent)
 check(inside(c,extent),caption+" "+str(extent))
func run():
 if OS.get_environment("XDG_DATA_HOME").is_empty():quit(1);return
 # Five authentic legacy mode files, including actual challenge state.
 var old_hashes:Dictionary={}
 for kind in SLOTS.MODES:
  PARK.session_sandbox=kind=="sandbox"
  PARK.session_challenge=kind if kind in ["care","visitor","finance"] else ""
  await fresh(PARK.SAVE)
  p.cash=222+SLOTS.MODES.find(kind)
  if kind in ["care","visitor","finance"]:p.challenge.step(12.0)
  p.persist()
  old_hashes[kind]=FileAccess.get_sha256(SLOTS.LEGACY[kind])
 PARK.session_sandbox=false;PARK.session_challenge=""
 p.queue_free();await process_frame;p=null
 check(SLOTS.migrate().is_empty(),"all five legacy modes migrated")
 check(SLOTS.list_slots().size()==5,"five distinct named park slots")
 for kind in SLOTS.MODES:
  var id:String="legacy_"+kind
  var cfg:=SLOTS.read(SLOTS.path(id))
  check(SLOTS.metadata(id).valid and SLOTS.metadata(id).mode==kind and SLOTS.metadata(id).cash==222+SLOTS.MODES.find(kind),"legacy metadata "+kind)
  check(FileAccess.get_sha256(SLOTS.LEGACY[kind])==old_hashes[kind],"legacy original bytes unchanged "+kind)
  check(SLOTS.valid(cfg,true),"complete migrated data "+kind)
  var out:=SLOTS.export_slot(id)
  var imported:=SLOTS.import_slot(out)
  check(not imported.is_empty() and imported!=id and SLOTS.metadata(imported).cash==SLOTS.metadata(id).cash,"independent verified export/import "+kind)
  if not imported.is_empty():
   await fresh(SLOTS.path(imported),kind)
   check(p.cash==222+SLOTS.MODES.find(kind) and p.animals.size()==2 and p.sandbox==(kind=="sandbox"),"import actually restores "+kind)
   if kind in ["care","visitor","finance"]:check(p.challenge.id==kind and p.challenge.seconds==12.0,"challenge timer restored "+kind)
 var before:=SLOTS.list_slots().size()
 check(SLOTS.migrate().is_empty() and SLOTS.list_slots().size()==before,"migration idempotent")
 check(SLOTS.import_slot("{bad json}").is_empty(),"malformed import rejected")
 var export:=SLOTS.export_slot("legacy_career")
 var envelope:Dictionary=JSON.parse_string(export)
 var bad:=envelope.duplicate();bad.body+="x"
 check(SLOTS.import_slot(JSON.stringify(bad)).is_empty(),"corrupt digest rejected")
 bad=envelope.duplicate();bad.body="["+ "park"+"]\ncash=\"bad\"\n";bad.sha256=bad.body.sha256_text()
 check(SLOTS.import_slot(JSON.stringify(bad)).is_empty(),"schema rejected despite digest")
 var cfg:=SLOTS.read(SLOTS.path("legacy_career"))
 var pop:Dictionary=cfg.get_value("park","population")
 pop.records[0].species="not_a_species";cfg.set_value("park","population",pop)
 bad=envelope.duplicate();bad.body=cfg.encode_to_text();bad.sha256=bad.body.sha256_text()
 check(SLOTS.import_slot(JSON.stringify(bad)).is_empty() and SLOTS.list_slots().size()==before,"bad species rejected without any write")
 # Verify named career creation and atomic backup generation.
 var named:=SLOTS.path("new_career")
 await fresh(named,"career","新園區")
 check(p.guide.tutorial.status!="not_started" and FileAccess.file_exists(named),"new career starts original tutorial and saves")
 p.cash=432;p.persist();check(not p.save_error and SLOTS.metadata("new_career").cash==432,"atomic named autosave")
 p.cash=567;p.persist();check(SLOTS.metadata("new_career").cash==567 and SLOTS.metadata("new_career").backup,"previous generation retained")
 var recovered:=SLOTS.recover("new_career")
 check(not recovered.is_empty() and SLOTS.metadata(recovered).cash==432 and SLOTS.metadata("new_career").cash==567,"backup restore creates new slot, current untouched")
 check(SLOTS.archive(recovered) and not FileAccess.file_exists(SLOTS.path(recovered)) and FileAccess.file_exists(SLOTS.path(recovered)+".bak"),"archive recoverable")
 check(SLOTS.manual_backup("new_career"),"explicit manual backup")
 p.cash=601;p.persist()
 var manual_recovered:=SLOTS.recover("new_career",true)
 check(SLOTS.metadata(manual_recovered).cash==567 and SLOTS.metadata("new_career").cash==601,"manual backup remains unchanged across autosave")
 # Build tool search, favorites and genuine construction routes.
 p.cash=600;p.builder.entries.has("prop:flag")
 p.builder.open();p.builder.search.text="旗幟";p.builder.rebuild()
 check(p.builder.list.get_child_count()==1,"search actual prop catalogue")
 p.builder.toggle_favorite("prop:flag");check(p.builder.favorites.has("prop:flag"),"favorite stored")
 p.builder.activate("prop:flag");check(p.habitat_art.active and p.habitat_art.pending=="flag" and p.builder.recent.has("prop:flag"),"shortcut enters existing legal tool")
 var spot:=Vector2i(13,13)
 p.habitat_art.target=spot
 var money:int=p.cash
 check(p.habitat_art.place("flag",spot) and p.cash==money-10,"actual prop paid placement")
 check(p.builder.undo_last() and p.cash==money and not p.habitat_art.items.has(spot),"safe paused decoration undo refunds exactly once")
 check(not p.builder.undo_last(),"no repeat refund")
 check(p.habitat_art.place("flag",spot),"second decoration placement")
 p.simulate(.1)
 check(not p.builder.undo_last(),"simulation prevents stale refund")
 var r:int=p.habitat_art.rotations[spot]
 check(p.habitat_art.rotate_existing(spot) and p.habitat_art.rotations[spot]==(r+1)%4,"rotate existing decorative prop without new purchase")
 check(p.habitat_art.move_prop(spot,Vector2i(14,13)) and not p.habitat_art.items.has(spot) and p.habitat_art.items.has(Vector2i(14,13)),"validated move")
 p.habitat_art.close()
 p.builder.open();p.builder.filter="favorites";p.builder.search.text="";p.builder.rebuild()
 check(p.builder.list.get_child_count()==1,"favorite filter")
 p.builder.close()
 for pair in [["wetland:fish_feeder",9],["aviary:small_perch",10],["aquarium:oxygen",11]]:
  p.builder.open()
  check(p.builder.entries.has(pair[0]),"specialized catalogue "+pair[0])
  var amount:int=p.cash
  p.builder.activate(pair[0])
  check(p.habitat_art.active and p.habitat_art.category==pair[1] and p.cash==amount,"specialized shortcut routes to existing safe tool "+pair[0])
  p.habitat_art.close()
 p.toggle_photo();check(p.photo_mode and not p.ui.visible and p.photo_exit.visible,"photography hides only HUD")
 p.toggle_photo();check(not p.photo_mode and p.ui.visible,"photo exit restores HUD")
 var count:int=p.animals.size()
 p.camera_control.center=Vector3(80,0,80);p.selected=-1
 p.animation_budgeter.update(p,.12)
 check(p.animation_budgeter.far_count==count and p.players[0].callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,"far skeleton uses manual pose updates")
 p.camera_control.center=Vector3.ZERO;p.camera.size=12;p.animation_budgeter.update(p,.1)
 check(p.animation_budgeter.far_count==0 and p.players[0].callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE,"near skeleton returns full rate")
 p.progress.observe_journey(1)
 check(p.progress.journey_values(p.progress.metrics()).expansion==p.construction.size_index,"journey uses real expansion")
 var cash:int=p.cash
 p.progress.observe_journey(1)
 check(p.cash==cash,"no achievement currency duplication")
 p.progress.achievements["birth"]=true;p.progress.healthy_species["capybara"]=true;p.progress.welfare_streak=28.0;p.persist()
 await fresh(named,"career")
 check(p.progress.achievements.has("birth") and p.progress.healthy_species.has("capybara") and p.progress.welfare_streak==28.0,"achievement history actually persists on reload")

 # Explicitly open every existing modal and all management / finance / progress tabs at mobile widths.
 for extent in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=extent
  await process_frame;await process_frame
  for item in [[p.management,p.management.panel,"management"],[p.finance,p.finance.panel,"finance"],[p.progress,p.progress.panel,"progress"],[p.challenge,p.challenge.panel,"challenge"],[p.expansion,p.expansion.panel,"expansion"],[p.performance_mode,p.performance_mode.panel,"performance"],[p.builder,p.builder.panel,"builder"],[p.market,p.market.panel,"market"],[p.research,p.research.panel,"research"]]:
   item[0].open()
   await layout(item[1],extent,item[2])
   if item[2]=="management":
    for i in 8:item[0].choose_tab(i);await layout(item[1],extent,"management tab "+str(i))
   if item[2]=="finance":
    for i in 6:item[0].choose_tab(i);await layout(item[1],extent,"finance tab "+str(i))
   if item[2]=="progress":
    for i in 6:item[0].select_page(i);await layout(item[1],extent,"progress tab "+str(i))
   item[0].close()
   await process_frame
  p.guide.open_encyclopedia();await layout(p.guide.gallery,extent,"encyclopedia");p.guide.close_gallery()
  p.guide.open_help();await layout(p.guide.help_panel,extent,"tutorial");p.guide.dismiss()
  for scale in 3:
   p.ux.set_scale(scale);await process_frame;await process_frame
   check(p.ux.bottom.get_global_rect().end.y<=extent.y+1,"HUD scale "+str(scale)+" "+str(extent))
 p.queue_free();await process_frame;p=null
 title=load("res://ParkTitle.tscn").instantiate();root.add_child(title)
 for extent in [Vector2i(390,844),Vector2i(844,390)]:
  root.size=extent;title.home();await layout(title.panel,extent,"title home")
  title.show_slots();await layout(title.panel,extent,"title slots")
  title.create_page("sandbox");await layout(title.panel,extent,"title create")
  title.import_page();await layout(title.panel,extent,"title import")
  title.credits();await layout(title.panel,extent,"title credits")
  title.settings();await layout(title.panel,extent,"title settings")
  title.challenges();await layout(title.panel,extent,"title challenges")
 title.queue_free();await process_frame
 # Exercise the real scene transition instead of only invoking in-place panels.
 change_scene_to_file("res://ParkTitle.tscn")
 for n in 3:await process_frame
 title=current_scene
 check(is_instance_valid(title) and title.has_method("new_park"),"actual project title scene")
 title.create_page("career");title.name_edit.text="入口測試";title.new_park()
 for n in 4:await process_frame
 p=current_scene
 check(is_instance_valid(p) and p.slot_name=="入口測試" and p.guide.tutorial.status!="not_started" and FileAccess.file_exists(p.save_path),"actual new park entry starts tutorial and isolated save")
 check(p.return_home(),"save and return home from actual scene")
 for n in 4:await process_frame
 title=current_scene
 check(is_instance_valid(title) and title.has_method("show_slots") and SLOTS.list_slots().any(func(r):return r.get("name","")=="入口測試"),"actual title lists newly created park")
 title.encyclopedia()
 for n in 4:await process_frame
 p=current_scene
 check(is_instance_valid(p) and p.preview_session and p.guide.gallery.visible and not FileAccess.file_exists(p.save_path),"encyclopedia preview uses no real save")
 p.guide.close_gallery()
 for n in 4:await process_frame
 check(is_instance_valid(current_scene) and current_scene.has_method("show_slots"),"encyclopedia returns to title")
 quit(1 if fails else 0)
