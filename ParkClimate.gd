extends Node3D
## Single deterministic weather authority. A forecast is committed before it
## becomes current; presentation has a separate, stateless visual sequence.
const PROFILES=preload("res://ParkClimateProfiles.gd")
const SEASONS=["春","夏","秋","冬"]
const NAMES={"clear":"晴天","cloud":"陰天","rain":"雨天","storm":"暴雨","snow":"降雪","heat":"熱浪"}
const WEIGHTS=[[34,30,29,7,0,0],[32,20,20,12,0,16],[35,34,24,7,0,0],[28,39,14,4,15,0]]
const TYPES=["clear","cloud","rain","storm","snow","heat"]
const BASE=[19.0,28.0,19.0,7.0]
const TEMP_OFF={"clear":1.0,"cloud":0.0,"rain":-2.0,"storm":-3.0,"snow":-7.0,"heat":7.0}
const HUMIDITY={"clear":48.0,"cloud":60.0,"rain":85.0,"storm":90.0,"snow":68.0,"heat":37.0}
const GEAR={"climate_heater":[3,12.0],"climate_cooler":[3,-12.0],"rain_shelter":[1,0.0],"climate_rest":[2,7.0],"climate_lamp":[1,0.0]}
const SHADE=["tree","oak","pine","palm","bamboo","shelter","canopy","indoor","cave","rain_shelter","climate_rest","warm_zone","cool_zone"]
var park:Node
var enabled:=false
var started:=false
var days_per_season:=7
var origin_day:=1
var day:=1
var rng:=RandomNumberGenerator.new()
var schedule:Array=[]
var kind:="clear"
var temp:=21.0
var humidity:=52.0
var wetness:=0.0
var snow:=0.0
var storm_serial:=0
var storm_episode:=-1
var conditions:Dictionary={}
var influence:Dictionary={}
var profiles:Dictionary={}
var sample_clock:=0.0
var visual_clock:=0.0
var light_factor:=1.0
var effects:=true
var flecks:MultiMeshInstance3D
var particle_mat:ShaderMaterial
var lamp_mat:StandardMaterial3D
func lamp_material()->StandardMaterial3D:
 if lamp_mat==null:
  lamp_mat=StandardMaterial3D.new();lamp_mat.albedo_color=Color("e8ce86");lamp_mat.emission=Color("f0ce85")
 return lamp_mat
var leaf_mats:Dictionary={}
var last_visual_season:=-1
var original_sun:=Vector3.ZERO
var old_env:Environment
var original_ambient:=.47
var original_background:=Color("b2c8bb")
var visual_enabled:=false
func _init(p:Node):
 park=p
 rng.seed=302617
 for k in PROFILES.S.DATA:profiles[k]=PROFILES.profile(k)
func _ready():
 original_sun=park.sun.rotation_degrees
 for n in park.get_children():
  if n is WorldEnvironment:old_env=n.environment
 if old_env!=null:
  original_ambient=old_env.ambient_light_energy
  original_background=old_env.background_color
func active()->bool:
 return enabled and park.challenge.id.is_empty() and park.guide.tutorial.status not in ["active","paused"]
func season(d:int=-1)->int:
 return posmod(floori(float(maxi(1,(day if d<0 else d))-1)/days_per_season),4)
func readonly()->bool:return not park.challenge.id.is_empty()
func set_enabled(value:bool)->bool:
 if readonly():return false
 if value and not enabled and schedule.is_empty():
  origin_day=park.economy.day
  day=1
  rng.seed=302617+int(park.population.next_id)*31+origin_day*109
  fill()
 if value and not enabled and started:origin_day=park.economy.day-day+1
 enabled=value
 if not enabled:
  reset_visual()
  park.crisis.storm_left=0
  park.crisis.storm_time=0
 else:
  park.crisis.storm_left=0
  park.crisis.storm_time=0
  rebuild_influence()
 park.ecology.invalidate()
 return true
func set_season_length(value:int)->bool:
 if readonly() or enabled or not schedule.is_empty():return false
 days_per_season=clampi(value,3,21)
 return true
func generate(d:int)->Dictionary:
 var s:=season(d)
 var n:=rng.randi_range(1,100)
 var k:="clear"
 for j in TYPES.size():
  n-=WEIGHTS[s][j]
  if n<=0:k=TYPES[j];break
 var length:=rng.randf_range(.55,.90) if k in ["storm","rain","snow"] else rng.randf_range(.78,1.0)
 return {"day":d,"kind":k,"duration":float(roundi(length*10000))/10000.0,"offset":float(roundi(rng.randf_range(-1.8,1.8)*1000))/1000.0}
func fill():
 while schedule.size()<4:
  schedule.append(generate(day if schedule.is_empty() else int(schedule.back().day)+1))
func forecast()->Array:
 return schedule.slice(1,4).duplicate(true)
func daylight()->float:
 return clampf(sin((park.economy.day_time/park.economy.DAY_SECONDS-.08)*TAU)*.85+.40,0.0,1.0)
func storm_now()->bool:return kind=="storm" and active()
func step(dt:float):
 if not active():
  if visual_enabled:reset_visual()
  return
 if not started:
  started=true
  origin_day=park.economy.day
 if schedule.is_empty():fill()
 var desired:=maxi(1,park.economy.day-origin_day+1)
 while desired>day:
  day+=1
  schedule.pop_front()
  fill()
 var row:Dictionary=schedule[0]
 var phase:float=park.economy.day_time/park.economy.DAY_SECONDS
 kind=row.kind if phase<=float(row.duration) else "cloud"
 if kind=="storm" and storm_episode!=day:
  storm_episode=day
  storm_serial+=1
  # The original crisis system owns gate damage and repairs.
  park.crisis.climate_storm()
 var target:float=BASE[season()]+float(TEMP_OFF[kind])+float(row.offset)+lerpf(-3.0,3.0,daylight())
 temp=move_toward(temp,target,dt*.48)
 humidity=move_toward(humidity,HUMIDITY[kind],dt*1.8)
 wetness=move_toward(wetness,1.0 if kind in ["rain","storm"] else 0.0,dt*(.05 if kind in ["rain","storm"] else .008))
 snow=move_toward(snow,1.0 if kind=="snow" else 0.0,dt*(.025 if kind=="snow" else .005))
 light_factor=move_toward(light_factor,lerpf(.28,1.0,daylight())*(.66 if kind in ["rain","storm","snow"] else .84 if kind=="cloud" else 1.0),dt*.16)
 sample_clock+=dt
 if sample_clock>=1.0:
  var span:=sample_clock;sample_clock=0
  for c in park.habitat_art.items:
   var k:String=park.habitat_art.items[c]
   if GEAR.has(k):conditions[c]=maxf(0.0,float(conditions.get(c,100.0))-span*(.026 if k in ["climate_heater","climate_cooler"] else .010)*(1.65 if storm_now() else 1.0))
  rebuild_influence()
func rebuild_influence():
 influence.clear()
 for c in conditions.keys():
  if not GEAR.has(park.habitat_art.items.get(c,"")):conditions.erase(c)
 for c:Vector2i in park.habitat_art.items:
  var k:String=park.habitat_art.items[c]
  if not GEAR.has(k) and k not in SHADE:continue
  var quality:=clampf(float(conditions.get(c,100.0))/100.0,0,1) if GEAR.has(k) else 1.0
  if quality<.2:continue
  var home:int=park.habitats.region_at(c)
  for x in range(-2,3):
   for z in range(-2,3):
    var n:=c+Vector2i(x,z)
    var dist:=c.distance_squared_to(n)
    if dist>4 or park.habitats.region_at(n)!=home:continue
    var a:Dictionary=influence.get(n,{"heat":0.0,"cool":0.0,"shade":0.0,"light":0.0})
    var strength:=quality*(1.0 if dist<=1 else .7)
    var delta:float=float(GEAR.get(k,[0,0.0])[1])
    if k=="warm_zone":delta=10.0
    if k=="cool_zone":delta=-10.0
    a.heat=maxf(a.heat,maxf(0,delta)*strength)
    a.cool=maxf(a.cool,maxf(0,-delta)*strength)
    if k in SHADE:a.shade=maxf(a.shade,strength)
    if k=="climate_lamp":a.light=maxf(a.light,strength)
    influence[n]=a
func local(c:Vector2i)->Dictionary:
 if park.aquarium.tanks.has(c):
  return {"temperature":float(park.aquarium.tanks[c].temp),"humidity":100.0,"shade":1.0,"light":1.0,"indoor":true}
 var a:Variant=park.rainforest.cell_rooms.get(c)
 if a!=null and park.rainforest.rooms.has(a):
  var r:Dictionary=park.rainforest.rooms[a]
  return {"temperature":r.temperature,"humidity":r.humidity,"shade":1.0,"light":float(r.light),"indoor":true}
 var m:Dictionary=influence.get(c,{})
 var shade:float=m.get("shade",0.0)
 var offset:float={"grass":0.0,"jungle":1.0,"desert":3.0,"alpine":-3.0,"snow":-4.0,"leaf":-1.0,"mud":0.0}.get(park.habitat_art.terrain.get(c,"grass"),0.0)
 var t:=temp+offset
 # Thermostatic equipment never makes opposing equipment additively extreme.
 t+=minf(float(m.get("heat",0.0)),maxf(0,22.0-t))
 t-=minf(float(m.get("cool",0.0)),maxf(0,t-22.0))
 t-=maxf(0,t-26.0)*shade*.38
 return {"temperature":t,"humidity":humidity,"shade":shade,"light":m.get("light",0.0),"indoor":false}
func animal(i:int)->Dictionary:
 var c:Vector2i=park.construction.cell(park.animals[i].position)
 var env:=local(c)
 var p:Dictionary=profiles[park.population.records[i].species]
 if env.indoor or p.water:return {"score":100.0,"water":1.0,"energy":1.0,"damage":0.0,"activity":1.0}
 # Tolerance bands represent gameplay adaptation rather than best temperatures.
 var heat:=maxf(0,float(env.temperature)-float(p.high))
 var cold:=maxf(0,float(p.low)-float(env.temperature))
 var damp:=maxf(0,absf(float(env.humidity)-float(p.humidity))-float(p.humidity_span))
 var solar:=maxf(0,float(env.temperature)-25.0)*float(p.shade)*(1.0-float(env.shade))
 var penalty:=heat*4.0+cold*3.6+damp*.28+solar*.6
 return {"score":clampf(100.0-penalty,0,100),"water":1.0+clampf(maxf(0,float(env.temperature)-25)*.015+heat*.025,0,.35),"energy":1.0+clampf((heat+cold)*.018,0,.32),"damage":clampf((heat+cold-13.0)*.009,0,.12),"activity":clampf(1.0-(heat+cold)*.018,.72,1.0)}
func guest_sheltered(c:Vector2i)->bool:
 if park.rainforest.canopies.has(c):return true
 if influence.get(c,{}).get("shade",0.0)>.45:return true
 for f:Vector2i in [c,c+Vector2i.UP,c+Vector2i.DOWN,c+Vector2i.LEFT,c+Vector2i.RIGHT]:
  if park.guests.facilities.get(f) in ["pavilion","restaurant"] and park.guests.access(f).has(c):return true
 return false
func guest_discomfort(c:Vector2i)->float:
 if not active():return 0.0
 var exposure:=.28 if guest_sheltered(c) else 1.0
 return exposure*(.04*maxf(0,temp-28)+.025*maxf(0,9-temp)+(.30 if kind=="storm" else .17 if kind in ["rain","snow"] else 0.0))+.08*(1.0-daylight())*(1.0-float(influence.get(c,{}).get("light",0.0)))
func arrival_multiplier()->float:
 if not active():return 1.0
 return {"clear":.99,"cloud":1.0,"rain":1.09,"storm":1.24,"snow":1.13,"heat":1.14}.get(kind,1.0)
func cost_rate()->int:
 var result:=0
 for k in park.habitat_art.items.values():
  if GEAR.has(k):result+=int(GEAR[k][0])
 return result
func service_target(c:Vector2i)->bool:
 return GEAR.has(park.habitat_art.items.get(c,"")) and float(conditions.get(c,100.0))<65.0
func maintain(c:Vector2i):
 if GEAR.has(park.habitat_art.items.get(c,"")):conditions[c]=100.0;rebuild_influence()
func details(c:Variant)->String:
 if not c is Vector2i or not park.construction.within_cell(c):return summary()
 var e:=local(c)
 var k:String=park.habitat_art.items.get(c,"")
 return "%s｜%s %.1f°C / %.0f%% RH｜遮蔽 %.0f%%｜光照 %.0f%%\n%s"%[str(c),"室內／水域" if e.indoor else "室外",e.temperature,e.humidity,e.shade*100,e.light*100,("設備 %.0f%%｜每日 %d 元"%[conditions.get(c,100.0),GEAR[k][0]]) if GEAR.has(k) else "設備作用半徑 2 格；不跨棲地"]
func summary()->String:
 if not enabled:return "氣候：原版環境"
 if not active():return "氣候：教學／劇情保持原平衡"
 return "%s季第%d日｜%s %.1f°C／%.0f%% RH｜%s"%[SEASONS[season()],posmod(day-1,days_per_season)+1,NAMES[kind],temp,humidity,"白天" if daylight()>.4 else "夜晚"]
func snapshot()->Dictionary:
 return {"enabled":enabled,"started":started,"length":days_per_season,"origin":origin_day,"day":day,"seed":rng.seed,"rng":rng.state,"schedule":schedule.duplicate(true),"kind":kind,"temp":temp,"humidity":humidity,"wetness":wetness,"snow":snow,"serial":storm_serial,"episode":storm_episode,"condition":conditions.duplicate(),"sample":sample_clock,"light":light_factor,"effects":effects}
func restore(d:Variant):
 if not d is Dictionary or d.is_empty():return
 enabled=bool(d.get("enabled",false)) and not readonly()
 started=bool(d.get("started",false))
 days_per_season=clampi(int(d.get("length",7)),3,21)
 origin_day=maxi(1,int(d.get("origin",1)));day=maxi(1,int(d.get("day",1)))
 rng.seed=int(d.get("seed",302617));rng.state=int(d.get("rng",rng.state))
 schedule.clear()
 var rows:Variant=d.get("schedule",[])
 if rows is Array:
  for row in rows.slice(0,4):
   if row is Dictionary and TYPES.has(row.get("kind")) and int(row.get("day",0))==day+schedule.size():
    schedule.append({"day":int(row.day),"kind":row.kind,"duration":float(roundi(clampf(float(row.get("duration",1)),.5,1)*10000))/10000.0,"offset":float(roundi(clampf(float(row.get("offset",0)),-2,2)*1000))/1000.0})
 if enabled:fill()
 kind=d.get("kind","clear") if TYPES.has(d.get("kind")) else "clear"
 temp=clampf(float(d.get("temp",21)),-35,60);humidity=clampf(float(d.get("humidity",52)),0,100)
 wetness=clampf(float(d.get("wetness",0)),0,1);snow=clampf(float(d.get("snow",0)),0,1)
 storm_serial=maxi(0,int(d.get("serial",0)));storm_episode=int(d.get("episode",-1))
 conditions.clear()
 var saved:Variant=d.get("condition",{})
 if saved is Dictionary:
  for c in saved:
   if c is Vector2i and GEAR.has(park.habitat_art.items.get(c,"")):conditions[c]=clampf(float(saved[c]),0,100)
 sample_clock=clampf(float(d.get("sample",0)),0,1)
 light_factor=clampf(float(d.get("light",1)),.1,1);effects=bool(d.get("effects",true))
 rebuild_influence()
var sky_state:=Vector2i(-1,-1)
func atmospheric_light(day:float,cloud:float):
 if old_env==null or old_env.sky==null:return
 # Bound cubemap rebuilds as the simulation clock advances.
 var weather:=Vector2i(roundi(day*48.),roundi(cloud*16.))
 if weather==sky_state:return
 sky_state=weather
 var sky:=old_env.sky.sky_material as ProceduralSkyMaterial
 if sky==null:return
 var light:=smoothstep(.24,.99,day)
 var twilight:=sin(light*PI)*(1.-cloud)
 var horizon:=Color("222f4d").lerp(Color("e8e0c3"),light).lerp(Color("efa46c"),twilight*.64)
 sky.sky_top_color=Color("0d1832").lerp(Color("527e98"),light).lerp(Color("566772"),cloud*.6)
 sky.sky_horizon_color=horizon.lerp(Color("8b9ea2"),cloud*.64)
 sky.ground_horizon_color=sky.sky_horizon_color
 old_env.fog_light_color=sky.sky_horizon_color
 park.sun.light_color=Color("fff1d6").lerp(Color("ffba82"),twilight*.75)

func reset_visual():
 atmospheric_light(1.,0.)
 preload("res://ParkShore.gd").weather(0.)
 visual_enabled=false
 if lamp_mat!=null:lamp_mat.emission_enabled=false
 park.sun.rotation_degrees=original_sun
 park.sun.light_energy=park.crisis.sun_energy
 if old_env!=null:old_env.ambient_light_energy=original_ambient;old_env.background_color=original_background
 if is_instance_valid(flecks):flecks.hide()
 if park.ground.material_override is ShaderMaterial:
  park.ground.material_override.set_shader_parameter("season_tint",Vector3.ONE)
  park.ground.material_override.set_shader_parameter("wetness",0.0)
  park.ground.material_override.set_shader_parameter("snow_cover",0.0)
 for row in leaf_mats.values():
  if row.mat is ShaderMaterial:row.mat.set_shader_parameter("season_target",Color.TRANSPARENT)
  else:row.mat.albedo_color=row.color
 last_visual_season=-1
func prepare_leaves():
 # Copy the full geometry first. The overview then shares its local material.
 var was_coarse:bool=park.landscape.coarse
 park.landscape.set_tree_distance(false)
 # Local mesh/material copies avoid tint leaking to other saves.
 var mesh_cache:Dictionary={}
 for key in park.landscape.groups:
  if not key.begins_with("tree"):continue
  for row in park.landscape.groups[key].entries:
   var multi:MultiMesh=row.group.multimesh
   var mesh:Mesh=multi.mesh
   var id:=mesh.get_instance_id()
   if not mesh_cache.has(id):
    var copy:Mesh=mesh.duplicate()
    for i in mesh.get_surface_count():
     var original:=mesh.surface_get_material(i)
     if original is ShaderMaterial and original.shader==preload("res://art/canopy.gdshader"):
      var canopy:ShaderMaterial=original.duplicate()
      copy.surface_set_material(i,canopy)
      leaf_mats[canopy.get_instance_id()]={"mat":canopy,"evergreen":"pine" in key}
      continue
     var mat:=original as StandardMaterial3D
     if mat==null or not ("leaf" in mat.resource_name.to_lower() or "grass" in mat.resource_name.to_lower()):continue
     var m:StandardMaterial3D=mat.duplicate()
     copy.surface_set_material(i,m)
     leaf_mats[m.get_instance_id()]={"mat":m,"color":m.albedo_color,"evergreen":"pine" in key}
    mesh_cache[id]=copy
   multi.mesh=mesh_cache[id]
 park.landscape.woodland.apply_seasonal_meshes(mesh_cache)
 park.landscape.set_tree_distance(was_coarse)
func visuals(dt:float):
 if not active():return
 if DisplayServer.get_name()=="headless":return
 if is_instance_valid(flecks) and flecks.visible:particle_mat.set_shader_parameter("seconds",float(park.elapsed))
 visual_clock+=dt
 if visual_clock<.12:return
 visual_clock=0
 if not visual_enabled:visual_enabled=true
 var s:=season()
 preload("res://ParkShore.gd").weather((1. if kind=="storm" else .56 if kind=="rain" else 0.) if effects else 0.)
 if lamp_mat!=null:
  lamp_mat.emission_enabled=daylight()<.45
  lamp_mat.emission_energy_multiplier=1.5*(1.0-daylight())
 atmospheric_light(light_factor,wetness)
 park.sun.light_energy=park.crisis.sun_energy*light_factor
 park.sun.rotation_degrees=Vector3(lerpf(-15,-63,daylight()),original_sun.y,0)
 if old_env!=null:
  old_env.ambient_light_energy=original_ambient*lerpf(.65,1.0,light_factor)
  old_env.background_color=original_background.lerp(Color("586b87"),1.0-light_factor)
 if park.ground.material_override is ShaderMaterial:
  park.ground.material_override.set_shader_parameter("season_tint",[Vector3(1.06,1.08,.96),Vector3(.92,1.02,.85),Vector3(1.18,.84,.55),Vector3(.85,.88,.91)][s])
  park.ground.material_override.set_shader_parameter("wetness",wetness)
  park.ground.material_override.set_shader_parameter("snow_cover",maxf(snow,.12 if s==3 else 0.0))
 if last_visual_season!=s:
  if leaf_mats.is_empty():prepare_leaves()
  for row in leaf_mats.values():
   var target:=Color("bd8748") if s==2 else Color("9caa9d") if s==3 else Color("78a85a")
   var weight:=.62 if s in [2,3] and not row.evergreen else .20
   if row.mat is ShaderMaterial:row.mat.set_shader_parameter("season_target",Color(target,weight))
   else:row.mat.albedo_color=row.color.lerp(target,weight)
  last_visual_season=s
 var low:bool=is_instance_valid(park.performance_mode) and park.performance_mode.level==1
 if not effects or low or (park.aquarium!=null and park.aquarium.visiting!=null) or (kind not in ["rain","storm","snow"] and s!=2):
  if is_instance_valid(flecks):flecks.hide()
  return
 if not is_instance_valid(flecks):
  flecks=MultiMeshInstance3D.new()
  flecks.multimesh=MultiMesh.new();flecks.multimesh.transform_format=MultiMesh.TRANSFORM_3D
  var mesh:=QuadMesh.new();mesh.size=Vector2.ONE
  particle_mat=ShaderMaterial.new();particle_mat.shader=preload("res://art/precipitation.gdshader")
  flecks.extra_cull_margin=12.
  mesh.material=particle_mat;flecks.multimesh.mesh=mesh
  flecks.multimesh.instance_count=96
  flecks.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(flecks)
 flecks.show()
 particle_mat.set_shader_parameter("mode",{"rain":0,"storm":1,"snow":2}.get(kind,3))
 particle_mat.set_shader_parameter("seconds",float(park.elapsed))
 var center:Vector3=park.camera_control.center
 var extent:=minf(24.0,maxf(8.0,park.camera.size*.5))
 for i in 96:
  var x:=fposmod(i*7.131,extent*2)-extent
  var z:=fposmod(i*3.889,extent*2)-extent
  flecks.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,center+Vector3(x,0,z)))
