extends RefCounted
## Original multi-joint keyframe gestures, authored on each existing rig.
## No movement, physiology, feeding, or breeding outcomes are changed.
const DATA=preload("res://ParkAnimalActionData.gd").DATA
const LABELS={"sniff":"嗅聞","groom":"理毛","stretch":"伸展","watch":"警戒觀察","display":"姿態展示","play":"幼獸玩耍","preen":"梳理羽毛","shake":"抖動","bank":"側身巡游","scan":"觀察水域"}
const BASE={"sniff":"idle","groom":"idle","stretch":"idle","watch":"idle","display":"idle","play":"idle","preen":"idle","shake":"idle","bank":"swim","scan":"swim"}
static var shared:Dictionary={}

static func offset_at(keys:Array,phase:float)->Vector3:
 for n in range(1,keys.size()):
  var a:Array=keys[n-1]
  var b:Array=keys[n]
  if phase<=float(b[0]):
   var t:float=smoothstep(0.0,1.0,inverse_lerp(float(a[0]),float(b[0]),phase))
   return Vector3(a[1],a[2],a[3]).lerp(Vector3(b[1],b[2],b[3]),t)
 return Vector3.ZERO

static func install(model:Node3D,player:AnimationPlayer,species:String,sources:Dictionary):
 if not DATA.has(species):return
 var rigs:=model.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 var rig:Skeleton3D=rigs[0]
 var lib:=player.get_animation_library("")
 var root:Node=player.get_node(player.root_node)
 var frame:Basis=rig.global_transform.basis.orthonormalized().inverse()*model.get_parent().global_transform.basis.orthonormalized()
 for name in DATA[species]:
  var clip:String="p31_"+name
  var key:String=species+":"+clip
  if player.has_animation(clip):
   sources[clip]="authored_gesture";continue
  if shared.has(key):
   lib.add_animation(clip,shared[key]);sources[clip]="authored_gesture";continue
  var d:Dictionary=DATA[species][name]
  var base:Animation=player.get_animation(BASE[name])
  var anim:Animation=base.duplicate()
  var duration:float=d.duration
  var old_duration:float=base.length
  # Retain authored base translation and non-gesture rotation tracks; rescale to the new duration.
  # Scale all native track times without modifying index order during removal.
  anim.length=duration
  for t in anim.get_track_count():
   var times:Array=[]
   var values:Array=[]
   for n in anim.track_get_key_count(t):
    times.append(anim.track_get_key_time(t,n)*duration/old_duration)
    values.append(anim.track_get_key_value(t,n))
   for n in range(anim.track_get_key_count(t)-1,-1,-1):anim.track_remove_key(t,n)
   for n in times.size():anim.track_insert_key(t,times[n],values[n])
  var applied:=0
  for bone_name in d.tracks:
   var bi:int=rig.find_bone(bone_name)
   if bi<0:continue
   var path:=NodePath(str(root.get_path_to(rig))+":"+bone_name)
   var base_track:int=base.find_track(path,Animation.TYPE_ROTATION_3D)
   var track:int=anim.find_track(path,Animation.TYPE_ROTATION_3D)
   if track<0:
    track=anim.add_track(Animation.TYPE_ROTATION_3D)
    anim.track_set_path(track,path)
   else:
    for n in range(anim.track_get_key_count(track)-1,-1,-1):anim.track_remove_key(track,n)
   var inv:Basis=rig.get_bone_global_rest(bi).basis.orthonormalized().inverse()
   var roll:Vector3=(inv*frame*Vector3.RIGHT).normalized()
   var yaw:Vector3=(inv*frame*Vector3.UP).normalized()
   var pitch:Vector3=(inv*frame*Vector3.BACK).normalized()
   for n in range(25):
    var phase:float=float(n)/24.0
    var v:Vector3=offset_at(d.tracks[bone_name],phase)*PI/180.0
    var q:Quaternion=base.rotation_track_interpolate(base_track,minf(old_duration-.00001,phase*old_duration)) if base_track>=0 else rig.get_bone_pose_rotation(bi)
    var gesture:Quaternion=Quaternion(roll,v.x)*Quaternion(yaw,v.y)*Quaternion(pitch,v.z)
    anim.rotation_track_insert_key(track,phase*duration,(q*gesture).normalized())
   applied+=1
  if applied==0:continue
  anim.loop_mode=Animation.LOOP_LINEAR
  lib.add_animation(clip,anim)
  # A fixed table of 48 known actions, no per-individual cache entries.
  shared[key]=anim
  sources[clip]="authored_gesture"

static func choose(park:Node,i:int,base:String)->String:
 var r:Dictionary=park.population.records[i]
 var b=park.brains[i]
 if park.ecology.essential(i) or park.crisis.escaped(i):return base
 # Only embellish already-observed actions; never invent a partner or a resource.
 var key:String=""
 if base=="social" and park.near_companion(i,b.companion):
  var j:int=b.companion
  var partner:Dictionary=park.population.records[j]
  if (r.mate==partner.id and r.court>0) or (partner.mate==r.id and partner.court>0):
   key="display"
  elif b.activity=="parent_care":key="groom"
  elif park.population.stage(r)=="幼年":
   key="play"
  elif r.species in ["lion","wolf","fox"] and b.activity!="parent" and park.ecology.profile(i).group:key="groom"
 elif base=="alert" and b.activity=="threat":key="display"
 elif base=="forage" and b.intent=="enrich" and park.valid_goal(i):
  key="sniff"
 elif base=="forage" and b.intent=="idle" and b.activity=="forage" and r.species!="capybara":
  key="sniff"
 elif base=="bask" and r.species=="rockhopper":
  var state:Dictionary=park.wetland.states.get(r.id,{})
  if state.get("phase","")=="bask" and float(state.get("time",0))>1.0:key="preen"
 elif base=="rest" and b.intent=="idle" and b.activity=="relax":
  # Calm leisure only; cold/storm and nighttime retain existing rest pose.
  if park.climate.active():
   if park.climate.daylight()<.25 or park.climate.kind in ["snow","storm"]:return base
   if park.climate.kind=="rain":key="shake"
   elif park.climate.season() in [0,2]:key="stretch"
   else:key="groom"
  else:key="stretch"
 elif base=="alert" and b.state=="active" and b.intent=="idle":
  key="watch"
 elif base=="swim" and r.species=="blacktip_reef_shark" and park.actions[i] in ["水下巡遊","群體巡遊"]:
  key="bank" if posmod(int(park.elapsed/5.0)+int(r.id),2)==0 else "scan"
 var clip:String="p31_"+key
 return clip if not key.is_empty() and park.players[i].has_animation(clip) else base

static func record(body:Node3D,t:float,label:String,clip:String,partner:int=-1):
 var log:Array=body.get_meta("behavior_log",[])
 var entry:Dictionary={"time":snappedf(t,.1),"label":label,"clip":clip,"partner":partner}
 if not log.is_empty() and log.back().label==label and log.back().clip==clip and log.back().partner==partner:return
 log.append(entry)
 if log.size()>8:log.pop_front()
 body.set_meta("behavior_log",log)
