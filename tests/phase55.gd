extends SceneTree
const S=preload("res://ParkSpecies.gd")
const M=preload("res://ParkAnimalMotion.gd")
const E=preload("res://ParkAnimalExpression.gd")
var p:Node
var fails:=0
func check(ok:bool,label:String):
 print("PASS " if ok else "FAIL ",label)
 if not ok:fails+=1
func _initialize():call_deferred("run")
func run():
 p=load("res://Park.tscn").instantiate()
 p.save_path="user://phase55.cfg"
 root.add_child(p);p.set_process(false);await process_frame
 check(S.DATA.size()==115,"115 species retained")
 var native:=0
 var derived:=0
 var original:=0
 var authored:=0
 var other:=0
 for species in S.DATA:
  var body:Node3D=p.create_animal_visual(p,1.0,species)
  var pl:AnimationPlayer=body.get_meta("animation_player")
  var rig:Node3D=body.get_meta("motion_model")
  var skin:Array=rig.find_children("*","Skeleton3D",true,false)
  var valid:bool=not skin.is_empty()
  for clip in M.CLIPS:
   valid=valid and pl.has_animation(clip)
   if pl.has_animation(clip):valid=valid and pl.get_animation(clip).length>0 and pl.get_animation(clip).get_track_count()>0
  check(valid,species+" actual rig and canonical clips")
  var src:Dictionary=body.get_meta("motion_sources")
  for value in src.values():
   if value=="native":native+=1
   elif value=="authored_gesture":authored+=1
   elif value in ["authored","procedural"]:original+=1
   elif value.begins_with("derived") or value.ends_with("variant"):derived+=1
   else:other+=1
  if E.DATA.has(species):
   var sk:Skeleton3D=skin[0]
   pl.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
   for name in E.DATA[species]:
    var clip:String="p31_"+name
    var available:bool=pl.has_animation(clip) and src.get(clip,"")=="authored_gesture"
    check(available,species+" "+clip+" registered")
    if not available:continue
    var a:Animation=pl.get_animation(clip)
    var bones:Dictionary=E.DATA[species][name].tracks
    var changed:=false
    var distinct:=false
    var before:Dictionary={}
    var base:String=E.BASE[name]
    pl.play(base,0);pl.seek(pl.get_animation(base).length*.4,true)
    for bone in bones:
     var bi:int=sk.find_bone(bone)
     if bi>=0:before[bone]=sk.get_bone_pose_rotation(bi)
    pl.play(clip,0);pl.seek(a.length*.4,true)
    for bone in bones:
     var bi:int=sk.find_bone(bone)
     if bi<0:continue
     var q:Quaternion=sk.get_bone_pose_rotation(bi)
     if before.has(bone) and absf(q.dot(before[bone]))<.99995:distinct=true
     pl.seek(a.length*.73,true)
     if absf(q.dot(sk.get_bone_pose_rotation(bi)))<.99995:changed=true
     pl.seek(a.length*.4,true)
    check(distinct and changed,species+" "+clip+" actual skeleton differs from original and moves")
  body.free()
 print("MOTION SOURCE COUNTS ",JSON.stringify({"native":native,"derived_or_variants":derived,"previous_authored":original,"new_authored":authored,"other":other}))
 check(authored==48 and E.shared.size()==48,"48 authored actions on 15 distinct representative rigs, bounded shared cache")
 # Basic action priority, actual companion proximity, and transient observation history.
 p.hunger[0]=95;p.hunger[1]=95
 p.welfare.individuals[0].water=95;p.welfare.individuals[0].energy=95
 p.animals[0].position=Vector3(-1,0,0);p.animals[1].position=Vector3(0,0,0)
 p.population.records[0].mate=p.population.records[1].id
 p.population.records[0].court=2.0
 p.plan_goal(0,"herd",p.animals[0].position,1)
 p.brains[0].activity="parent_care"
 p.brains[0].remaining=4
 p.population.records[0].court=0.0
 p.animate(0,"social")
 check(p.players[0].current_animation=="p31_groom","parental social gesture with physically present companion")
 p.hunger[0]=22;p.animate(0,"social")
 check(p.players[0].current_animation=="social","critical need suppresses optional gesture")
 p.hunger[0]=90;p.animate(0,"walk",.25)
 check(float(p.animals[0].get_meta("motion_rate"))<.8,"measured slow travel has slower gait")
 p.animate(0,"walk",1.2)
 check(float(p.animals[0].get_meta("motion_rate"))>.25,"gait rate responds to actual travelled speed")
 p.animate(0,"eat")
 check(p.players[0].current_animation=="eat","feeding never overridden")
 var history:Array=p.animals[0].get_meta("behavior_log",[])
 check(history.size()>1 and history.size()<=8,"bounded actual behavior record")
 p.set_speed(0)
 check(p.players[0].speed_scale==0,"pause preserves motion freeze")
 p.guide.open_gallery();p.guide.select_dino("lion")
 var selector:OptionButton=p.guide.gesture_selector
 var display_index:=-1
 for idx in selector.item_count:
  if selector.get_item_metadata(idx)=="p31_display":display_index=idx
 check(selector.visible and selector.item_count==5 and display_index>0,"representative gestures are available at start of touch toolbar")
 if display_index>0:selector.select(display_index);selector.item_selected.emit(display_index)
 check(p.guide.gallery_model.get_meta("animation_player").current_animation=="p31_display","real observation room selector previews original action")
 p.guide.select_dino("deer")
 check(not selector.visible,"species without authored gestures has no empty selector")
 p.guide.close_gallery();p.persist()
 check(FileAccess.file_exists(p.save_path),"save remains available")
 print("RESULT failures=",fails)
 p.queue_free();await process_frame;quit(1 if fails else 0)
