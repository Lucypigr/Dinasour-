extends RefCounted
## Only the animation player's visual pose update frequency changes; simulation still ticks at 30Hz.
var tracked:Dictionary={}
var accum:Dictionary={}
var elapsed:=0.0
var far_count:=0
var crowd=preload("res://ParkCrowdLOD.gd").new()
var crowd_timer:=0.0

func update(park:Node,delta:float):
 if not is_instance_valid(park.camera_control):return
 elapsed+=delta
 crowd_timer+=delta
 if crowd_timer>=.15:
  crowd_timer=0.0
  crowd.update(park)
 var active:Dictionary={}
 far_count=0
 for i in park.players.size():
  var player:AnimationPlayer=park.players[i]
  if not is_instance_valid(player):continue
  var id:=player.get_instance_id()
  active[id]=true
  # Use projected body size and camera focus, not visibility alone; near observations remain smooth.
  var target:Vector3=park.animal_focus_point(i)
  var distance:float=Vector2(target.x-park.camera_control.center.x,target.z-park.camera_control.center.z).length()
  var far:bool=not (park.watching and park.subject==i) and not park.selected==i and (park.camera.is_position_behind(target) or distance>28.0 or (park.camera.size>58.0 and distance>12.0))
  if not far:
   if tracked.has(id):
    player.advance(float(accum.get(id,0)))
    player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
    tracked.erase(id);accum.erase(id)
   continue
  far_count+=1
  if not tracked.has(id):
   tracked[id]=true
   accum[id]=0.0
   player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  accum[id]=float(accum.get(id,0))+delta
  # Stagger the first update by animal id. At most 10 pose updates/s.
  if accum[id]>=0.1+(id%4)*0.006:
   player.advance(accum[id]);accum[id]=0.0
 for id in tracked.keys():
  if not active.has(id):tracked.erase(id);accum.erase(id)
