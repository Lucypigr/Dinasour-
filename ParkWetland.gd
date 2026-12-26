extends Node3D
## Water is an explicit, saved layer over the shared terrain, never a decorative pond.
const SPEC=preload("res://ParkSpecies.gd")
const MAX_CELLS=144
const MAX_PROPS=64
const SURFACE=-0.04
const WATERLINES={"rockhopper":.20,"flamingo":.315,"great_white_pelican":.255,"white_stork":.34,"eurasian_otter":.186,"beaver":.246,"platypus":.061,"nile_crocodile":.353,"american_alligator":.315,"green_anaconda":.127,"red_ear_slider":.095,"polar_bear":.915}
const PROPS={
 "float_log":["浮木",16,"world/log",Vector3(1.4,.30,.50),true],
 "water_reeds":["水生蘆葦",9,"world/grass_leafs",Vector3(.9,.9,.9),true],
 "underwater_rock":["水下岩石",14,"world/rock_largeA",Vector3(1.2,.32,1.1),true],
 "penguin_deck":["企鵝休息台",24,"nature/bridge_woodNarrow",Vector3(1.6,.35,1.2),false],
 "beaver_lodge":["河狸巢穴",38,"world/log",Vector3(1.5,.6,1.4),false],
 "croc_bask":["鱷魚曬陽台",30,"world/rock_largeA",Vector3(1.6,.22,1.6),false],
 "turtle_bask":["烏龜曬背台",18,"nature/stump_roundDetailed",Vector3(1.0,.24,1.0),false],
 "fish_feeder":["魚類餵食器",28,"survival/box-open",Vector3(.9,.55,.8),false],
 "water_toy":["水中豐容玩具",16,"platformer/crate",Vector3(.55,.5,.55),true],
 "filter":["水質過濾設備",56,"survival/box-open",Vector3(1.2,.8,1.0),false],
 "glass_view":["水下玻璃觀景",65,"nature/bridge_woodNarrow",Vector3(1.6,.2,1.6),false],
 "wet_boardwalk":["濕地木棧道",22,"nature/bridge_woodNarrow",Vector3(1.8,.25,1.8),false]
}
const PROFILES={
 "great_white_pelican":[.5,2.0,"swim",1.05,4,""],
 "white_stork":[.2,.65,"wade",.7,3,""],
 "rockhopper":[1.0,2.0,"dive",1.7,4,"penguin_deck"],
 "flamingo":[.2,.65,"wade",.72,3,""],
 "eurasian_otter":[.7,2.0,"dive",1.6,3,""],
 "beaver":[.6,2.0,"swim",1.15,3,"beaver_lodge"],
 "platypus":[.6,2.0,"dive",1.2,3,""],
 "nile_crocodile":[.7,2.0,"ambush",1.1,5,"croc_bask"],
 "american_alligator":[.6,2.0,"ambush",1.05,4,"croc_bask"],
 "green_anaconda":[.5,2.0,"dive",1.0,3,""],
 "red_ear_slider":[.4,2.0,"dive",.7,2,"turtle_bask"],
 "polar_bear":[.8,2.0,"swim",1.3,5,""],
 "capybara":[.5,2.0,"swim",1.0,2,""],
 "hippo":[.6,2.0,"bottom_walk",.85,4,""],
 "tapir":[.5,2.0,"swim",1.0,2,""]
}
var park:Node
var quality:Dictionary={}
var props:Dictionary={}
var states:Dictionary={}
var cooldown:Dictionary={}
var water_view:=MeshInstance3D.new()
var prop_root:=Node3D.new()
var water_material:ShaderMaterial
var hint_seen:=false
var timer:=0.0
var visits:=0
var page:=0
var viewing:Variant=null
var previous_environment:Environment
var previous_fov:=0.
var wet_cells:Dictionary:
 get:return park.construction.wet_cells

func _init(p:Node):park=p
func _ready():
 add_child(water_view)
 add_child(prop_root)
 water_view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 water_material=preload("res://ParkShore.gd").water("wetland")
 water_view.material_override=water_material

func depth(c:Vector2i)->float:
 return maxf(0.0,SURFACE-park.construction.height_at(park.construction.cell_world(c))) if wet_cells.has(c) else 0.0

func basin(c:Vector2i)->bool:
 for offset in park.construction.CORNERS:
  if park.construction.level(c+offset)>-1:return false
 return true

func region(c:Vector2i)->int:return park.habitats.region_at(c)
func is_dry(c:Vector2i)->bool:return not wet_cells.has(c)
func adjacent_water(c:Vector2i)->Array[Vector2i]:
 var result:Array[Vector2i]=[]
 for n:Vector2i in park.habitats.neighbors(c):
  if wet_cells.has(n) and region(n)==region(c):result.append(n)
 return result

func dry_connected(id:int,proposed:Dictionary)->bool:
 if not park.habitats.usable(id):return false
 var cells:Array=park.habitats.regions[id].cells
 var entry:Vector2i=park.habitats.regions[id].entries[0]
 if proposed.has(entry):return false
 var seen:Dictionary={entry:true}
 var q:Array[Vector2i]=[entry]
 var head:=0
 while head<q.size():
  var c:Vector2i=q[head];head+=1
  for n:Vector2i in park.habitats.neighbors(c):
   if region(n)==id and not proposed.has(n) and not seen.has(n):
    seen[n]=true;q.append(n)
 # Every dry island must remain connected to the main gate.
 for c in cells:
  if not proposed.has(c) and not seen.has(c):return false
 # Every flooded component needs a safe sloping dry bank.
 var visited:Dictionary={}
 for c:Vector2i in cells:
  if not proposed.has(c) or visited.has(c):continue
  var component:Array[Vector2i]=[c];visited[c]=true;head=0
  var bank:=false
  while head<component.size():
   var a:Vector2i=component[head];head+=1
   for n:Vector2i in park.habitats.neighbors(a):
    if region(n)!=id:continue
    if proposed.has(n):
     if not visited.has(n):visited[n]=true;component.append(n)
    elif seen.has(n) and absf(park.construction.height_at(park.construction.cell_world(n))-park.construction.height_at(park.construction.cell_world(a)))<=1.01:bank=true
  if not bank:return false
 return true

func can_flood(c:Vector2i)->bool:
 if (park.aquarium!=null and park.aquarium.occupied(c)) or not park.habitat_art.valid_cell(c) or (park.aviary!=null and park.aviary.props.has(c)) or props.has(c) or park.habitat_art.items.has(c) or park.welfare.facilities.has(c):return false
 for supply in [park.habitat_food,park.habitat_meat,park.habitat_eucalyptus]+park.specialist_food.values():
  if supply.get(c,0)>0:return false
 for egg in park.population.eggs:
  if egg.relocated and park.construction.cell(egg.position)==c:return false
 for w in park.staff.workers:
  if park.construction.cell(w.node.position)==c:return false
 for i in park.animals.size():
  if park.relocated[i] and park.construction.cell(park.animals[i].position)==c:return false
 return true

func edit(cell:Variant,kind:String,wide:bool=false)->bool:
 if park.crisis.closed() or not cell is Vector2i or (park.aquarium!=null and not park.aquarium.tank_cells(region(cell)).is_empty()) or not park.habitat_art.valid_cell(cell):return park.habitat_art.fail("請選擇可施工的封閉棲地")
 var id:int=region(cell)
 var before:Dictionary=park.construction.elevations.duplicate()
 var proposed:Dictionary=wet_cells.duplicate()
 var radius:=1 if wide else 0
 var targets:Array[Vector2i]=[]
 for x in range(-radius,radius+1):
  for z in range(-radius,radius+1):
   var c:Vector2i=cell+Vector2i(x,z)
   if region(c)==id:targets.append(c)
 var changes:Dictionary={}
 var cost:=0
 if kind in ["shallow","deep"]:
  # Dig one legal half-metre step using the original terrain validator.
  changes=park.terrain_editor.plan(cell,"lower",wide)
  if kind=="shallow" and basin(cell):changes.clear()
  if kind=="deep" and depth(cell)>=1.45:changes.clear()
  if not changes.is_empty() and not park.construction.apply_heights(changes):return park.habitat_art.fail("坡度或保護地格限制")
 if kind=="drain":
  for c in targets:
   if props.has(c) and props[c] in ["float_log","water_reeds","underwater_rock","water_toy"]:
    return park.habitat_art.fail("請先移除水中設施")
   proposed.erase(c)
 else:
  for c in targets:
   if not wet_cells.has(c) and basin(c) and can_flood(c):
    proposed[c]=true;cost+=8
  if not changes.is_empty():cost+=park.terrain_editor.PRICE*(3 if wide else 1)
 if proposed.size()>park.capacity.scaled_limit(MAX_CELLS) or not dry_connected(id,proposed) or park.cash<cost:
  park.construction.elevations=before
  return park.habitat_art.fail("水域上限、資金、孤島或安全岸線限制")
 if proposed==wet_cells and changes.is_empty():return park.habitat_art.fail("無變更：先降低地形或選擇池水")
 if viewing!=null:observe(viewing)
 clear_animals()
 park.construction.wet_cells=proposed
 for c in quality.keys():
  if not wet_cells.has(c):quality.erase(c)
 for c in wet_cells:
  if not quality.has(c):quality[c]=100.0
 park.cash-=cost;park.ledger[2]+=cost
 refresh_topology()
 return park.habitat_art.finish("水域已更新｜深度 %.2f m"%depth(cell))

func refresh_topology():
 if park.aviary!=null:park.aviary.invalidate()
 park.habitats.route_cache.clear()
 park.staff.route_cache.clear()
 park.terrain_editor.rebuild()
 park.construction_view.refresh_landscape()
 park.habitat_art.draw_terrain()
 for a in park.animals:a.position=park.construction.grounded(a.position)
 if park.aquarium!=null:park.aquarium.reconcile()
 for w in park.staff.workers:
  if not park.construction.is_upper(park.construction.walk_cell(w.node.position)):w.node.position=park.construction.grounded(w.node.position)
 for b in park.brains:b.reset()
 park.staff.reconcile()
 park.guests.refresh_views()
 park.ecology.invalidate()
 rebuild()

func reconcile():
 # Save/load and terrain repairs only keep actual submerged cells in valid enclosures.
 for c in wet_cells.keys():
  if is_instance_valid(park.transport) and park.transport.public_water.has(c) and basin(c):continue
  if not park.habitats.usable(region(c)) or not basin(c):
   wet_cells.erase(c);quality.erase(c)
 # Reject malformed disconnected water layers rather than stranding workers.
 for id in park.habitats.regions.size():
  if has_water(id) and not dry_connected(id,wet_cells):
   for c in wet_cells.keys():
    if region(c)==id:wet_cells.erase(c);quality.erase(c)
 for c in props.keys():
  if props[c]=="glass_view" or props[c]=="wet_boardwalk":
   if not park.guests.road(c):props.erase(c)
  elif PROPS[props[c]][4] and not wet_cells.has(c):props.erase(c)
  elif not PROPS[props[c]][4] and (not park.habitat_art.valid_cell(c) or wet_cells.has(c)):props.erase(c)
 park.habitats.route_cache.clear();park.staff.route_cache.clear()
 rebuild()

func rebuild():
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for c:Vector2i in wet_cells:
  for off in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.ONE,Vector2i.DOWN]:
   var p:Vector3=park.construction.vertex_world(c+off);p.y=SURFACE
   var floor_y:float=park.construction.height_at(p)
   st.set_normal(Vector3.UP)
   st.set_color(Color(clampf((SURFACE-floor_y)/2.0,0,1),0,0,1))
   st.add_vertex(p)
 water_view.mesh=st.commit() if not wet_cells.is_empty() else null
 water_view.visible=not wet_cells.is_empty()
 for child in prop_root.get_children():
  prop_root.remove_child(child);child.queue_free()
 preload("res://ParkShore.gd").rim(prop_root,wet_cells,park.construction)
 for c:Vector2i in props:
  var kind:String=props[c]
  var pos:Vector3=park.construction.grounded(park.construction.cell_world(c))
  if kind=="water_toy":
   pos.y=SURFACE
   preload("res://ParkShore.gd").enrichment(prop_root,pos)
   continue
  if kind=="water_reeds":
   pos.y=SURFACE-.08
   preload("res://ParkShore.gd").reeds(prop_root,pos,c)
   continue
  if kind=="float_log":pos.y=SURFACE-.08
  preload("res://ParkWetlandProps.gd").place(prop_root,kind,pos)
  if kind=="glass_view":
   var window:Variant=glass_target(c)
   if window==null:continue
   var box:=BoxMesh.new();box.size=Vector3(1.65,.85,.10)
   var pane:=MeshInstance3D.new();pane.mesh=box
   var mat:=StandardMaterial3D.new();mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA;mat.albedo_color=Color(.34,.79,.83,.32);mat.roughness=.2
   pane.material_override=mat;prop_root.add_child(pane)
   var w:Vector3=park.construction.cell_world(window)
   var direction:Vector3=(w-pos).normalized();direction.y=0
   pane.position=Vector3(w.x,-.49,w.z)-direction*.45
   pane.rotation.y=atan2(direction.x,direction.z)

func near_water(c:Vector2i,radius:float=1.5)->bool:
 for w in wet_cells:
  if c.distance_to(w)<=radius:return true
 return false

# A viewing station has an actual submerged window in the adjacent habitat.
func glass_target(c:Vector2i)->Variant:
 var best:=INF;var result:Variant=null
 for w:Vector2i in wet_cells:
  if depth(w)<.75 or c.distance_to(w)>4.5:continue
  var belongs:=false
  for d:Vector2i in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
   if region(c+d)==region(w) and park.construction.fences.has(park.habitats.edge(c,c+d)):belongs=true
  if belongs and c.distance_to(w)<best:best=c.distance_to(w);result=w
 return result

func water_link(a:Vector2i,b:Vector2i)->bool:
 if not wet_cells.has(a) or not wet_cells.has(b):return false
 var q:Array[Vector2i]=[a];var seen:Dictionary={a:true};var j:=0
 while j<q.size():
  var c:Vector2i=q[j];j+=1
  if c==b:return true
  for n in adjacent_water(c):
   if not seen.has(n):seen[n]=true;q.append(n)
 return false

func observe(c:Variant):
 if viewing!=null:
  park.camera.environment=previous_environment
  previous_environment=null
  park.camera.fov=previous_fov
  viewing=null;park.set_view(false);return
 if not c is Vector2i or props.get(c)!="glass_view":return
 var w:Variant=glass_target(c)
 if w==null:return
 viewing=c
 previous_environment=park.camera.environment
 previous_fov=park.camera.fov
 var base:Environment=previous_environment if previous_environment!=null else park.get_world_3d().environment
 var underwater:Environment=base.duplicate() if base!=null else Environment.new()
 underwater.fog_enabled=true
 underwater.fog_light_color=Color("317575")
 underwater.fog_density=.102
 underwater.background_mode=Environment.BG_COLOR
 underwater.background_color=Color("336963")
 underwater.ambient_light_color=Color("bbdcd5")
 park.camera.environment=underwater
 var a:Vector3=park.construction.cell_world(c);var b:Vector3=park.construction.cell_world(w)
 var d:Vector3=(b-a).normalized();d.y=0
 park.camera.projection=Camera3D.PROJECTION_PERSPECTIVE
 park.camera.fov=46
 park.camera.position=Vector3(b.x,-.47,b.z)-d*.72
 park.camera.look_at(Vector3(b.x,-.48,b.z)+d*2.0)

func valid_prop(c:Variant,kind:String,existing:bool=false)->bool:
 if not c is Vector2i or not PROPS.has(kind) or (park.aviary!=null and park.aviary.props.has(c)):return false
 if not existing and (props.has(c) or park.habitat_art.items.has(c) or park.welfare.facilities.has(c)):return false
 if kind=="glass_view":return park.guests.road(c) and glass_target(c)!=null
 if kind=="wet_boardwalk":return park.guests.road(c) and near_water(c,4.0)
 if PROPS[kind][4]:return wet_cells.has(c)
 return park.habitat_art.valid_cell(c) and is_dry(c) and near_water(c) and park.staff.serviceable(c)

func place(c:Variant,kind:String)->bool:
 if park.crisis.closed() or props.size()>=park.capacity.scaled_limit(MAX_PROPS) or not valid_prop(c,kind) or park.cash<PROPS.get(kind,["",99999])[1]:return park.habitat_art.fail("選擇合適水域或可達岸線，並確認資金")
 var cost:int=PROPS[kind][1]
 props[c]=kind;park.cash-=cost;park.ledger[2]+=cost
 rebuild();park.guests.refresh_views()
 return park.habitat_art.finish("已建造 "+PROPS[kind][0])

func remove(c:Variant)->bool:
 if park.crisis.closed() or not props.has(c):return false
 for supply in park.specialist_food.values():supply.erase(c)
 if viewing==c:observe(c)
 props.erase(c);rebuild();park.guests.refresh_views()
 return park.habitat_art.finish("濕地設施已拆除")

func feeder(id:int)->Variant:
 for c in props:
  if props[c]=="fish_feeder" and region(c)==id and park.staff.serviceable(c):return c
 return null

func filter_target(c:Vector2i)->bool:
 return props.get(c)=="filter" and park.staff.serviceable(c) and pool_quality(region(c))<78.0
func clean(c:Vector2i):
 for w in wet_cells:
  if region(w)==region(c) and w.distance_to(c)<=4:quality[w]=minf(100.0,float(quality.get(w,100.0))+55.0)
 park.ecology.invalidate()

func has_water(id:int)->bool:
 for c in wet_cells:
  if region(c)==id:return true
 return false

func pool_quality(id:int)->float:
 var sum:=0.0;var count:=0
 for c in wet_cells:
  if region(c)==id:sum+=float(quality.get(c,100.0));count+=1
 return sum/count if count>0 else 100.0

func habitat_score(i:int)->float:
 var key:String=park.population.records[i].species
 if not PROFILES.has(key) or not park.relocated[i]:return 100.0
 var p:Array=PROFILES[key];var id:int=region(park.construction.cell(park.animals[i].position))
 var count:=0
 for c in wet_cells:
  if region(c)==id and depth(c)>=float(p[0])*.8 and depth(c)<=float(p[1]):count+=1
 var score:=minf(100.0,100.0*count/float(p[4]))*.75+pool_quality(id)*.25
 if not str(p[5]).is_empty():
  var available:=false
  for c in props:
   if region(c)==id and props[c]==p[5]:available=true;break
  score=score*.85+15.0*int(available)
 return score

func release(uid:int):
 if not states.has(uid):return
 var state:Dictionary=states[uid];states.erase(uid)
 cooldown[uid]=11.0
 var i:int=park.population.index_of(uid)
 if i<0 or i>=park.animals.size():return
 var animal:Node3D=park.animals[i]
 var bank:Vector2i=state.bank
 if park.relocated[i] and wet_cells.has(park.construction.cell(animal.position)) and region(bank)==region(park.construction.cell(animal.position)) and is_dry(bank):
  animal.position=park.cell_slot(i,bank)
 else:animal.position=park.construction.grounded(animal.position)
 animal.rotation.z=0
 animal.get_meta("contact_shadow").visible=true
 park.brains[i].reset()
func clear_animals():
 for uid in states.keys():release(uid)

func recover():
 for i in park.animals.size():
  var animal:Node3D=park.animals[i]
  var c:Vector2i=park.construction.cell(animal.position)
  if park.relocated[i] and wet_cells.has(c):
   var id:int=region(c)
   if park.habitats.usable(id):animal.position=park.cell_slot(i,park.habitats.regions[id].entries[0])
  animal.rotation.z=0
  animal.get_meta("contact_shadow").visible=true

func start(i:int)->bool:
 if park.aviary!=null and park.aviary.states.has(park.population.records[i].id):return false
 if wet_cells.is_empty() or not park.relocated[i] or park.crisis.ill(i) or park.crisis.escaped(i):return false
 var key:String=park.population.records[i].species
 if not PROFILES.has(key):return false
 var cfg:Array=PROFILES[key]
 var from:Vector2i=park.construction.cell(park.animals[i].position)
 var id:int=region(from)
 var bank:Variant=null;var path:Array[Vector2i]=[];var goal:Variant=null
 var best:=INF
 # Search each accessible shore once; then flood through the animal's depth range.
 for water:Vector2i in wet_cells:
  if region(water)!=id or depth(water)>float(cfg[1]):continue
  for n:Vector2i in park.habitats.neighbors(water):
   if region(n)!=id or wet_cells.has(n):continue
   if absf(park.construction.height_at(park.construction.cell_world(n))-park.construction.height_at(park.construction.cell_world(water)))>1.01:continue
   var route:Array[Vector2i]=park.habitats.route(from,n)
   if route.is_empty():continue
   var q:Array[Vector2i]=[water];var prev:Dictionary={water:n};var head:=0
   while head<q.size():
    var a:Vector2i=q[head];head+=1
    if depth(a)>=float(cfg[0])*.8:
     var segment:Array[Vector2i]=[a]
     while segment[0]!=water:segment.push_front(prev[segment[0]])
     var score:float=route.size()+segment.size()*.3-depth(a)*2
     if score<best:best=score;bank=n;goal=a;path=route+segment
    for b:Vector2i in adjacent_water(a):
     if not prev.has(b) and depth(b)<=float(cfg[1]):prev[b]=a;q.append(b)
 if goal==null:return false
 var uid:int=park.population.records[i].id
 var returning:Array[Vector2i]=path.duplicate();returning.reverse()
 while not returning.is_empty() and returning[-1]!=bank:returning.pop_back()
 states[uid]={"bank":bank,"route":path,"back":returning,"goal":goal,"phase":"out","time":0.0,"fed":false}
 park.brains[i].reset()
 return true

func step_animal(i:int,dt:float)->Variant:
 var uid:int=park.population.records[i].id
 var key:String=park.population.records[i].species
 if not PROFILES.has(key):return null
 if not park.relocated[i] or park.crisis.escaped(i) or park.crisis.ill(i):
  release(uid);return null
 var cfg:Array=PROFILES[key]
 var a:Dictionary=park.welfare.individuals[i]
 cooldown[uid]=maxf(0.0,float(cooldown.get(uid,0.0))-dt)
 if not states.has(uid):
  if cooldown[uid]>0 or a.water<55 or a.energy<45 or park.hunger[i]<45 or park.eating[i]>0:return null
  cooldown[uid]=5.0
  if not start(i):return null
 var state:Dictionary=states[uid]
 if not wet_cells.has(state.goal) or region(state.bank)!=region(state.goal):
  release(uid);return null
 var animal:Node3D=park.animals[i]
 if state.phase=="out" and (a.water<30 or a.energy<25 or park.hunger[i]<30):
  release(uid);return null
 if state.phase=="bask":
  state.time+=dt
  set_pose(i,animal.position,"bask",dt,cfg)
  if state.time>=4.0:release(uid)
  return "rest"
 if state.phase=="water":
  state.time+=dt
  if state.time>=7.0 or a.water<35 or a.energy<30:
   state.phase="return";state.route=state.back.duplicate()
  else:
   var mode:String=cfg[2]
   var clip:String="swim" if mode=="ambush" or park.population.records[i].species=="rockhopper" else mode
   if mode in ["dive","ambush"] and state.time>2.0 and state.time<5.7:clip="dive"
   if mode=="wade":clip="water_forage"
   if state.time>4.0 and not state.fed and park.diet(i) in ["fish","aquatic"]:
    var f:Variant=feeder(region(state.goal))
    if f!=null and park.food_supply(park.diet(i)).get(f,0)>0:
     park.food_supply(park.diet(i))[f]-=1;park.hunger[i]=minf(100.0,park.hunger[i]+25.0);state.fed=true;clip="water_forage"
     if park.population.records[i].species in ["rockhopper","great_white_pelican"] and park.players[i].has_animation(clip):
      state.scoop_end=state.time+park.players[i].get_animation(clip).length
   if state.time<state.get("scoop_end",0.0):clip="water_forage"
   var target:Vector3=park.construction.cell_world(state.goal)
   target.x+=sin(state.time*1.6)*.43;target.z+=cos(state.time*1.6)*.43
   set_pose(i,target,clip,dt,cfg)
   quality[state.goal]=maxf(0.0,float(quality.get(state.goal,100.0))-dt*.12)
   return "wet_activity"
 if state.route.is_empty():
  if state.phase=="return":
   var rest_path:Array[Vector2i]=[]
   for prop in props:
    if props[prop]==cfg[5] and region(prop)==region(state.bank):
     rest_path=park.habitats.route(state.bank,prop)
     if not rest_path.is_empty():break
   if not rest_path.is_empty():
    state.phase="shore";state.route=rest_path;return "wet_activity"
   release(uid);return null
  if state.phase=="shore":
   state.phase="bask";state.time=0.0;return "rest"
  state.phase="water";state.time=0.0;visits+=1
  return "wet_activity"
 var c:Vector2i=state.route[0]
 var target:Vector3=park.construction.cell_world(c)
 var clip:String="walk"
 if wet_cells.has(c):
  clip="wade" if cfg[2]=="wade" else "bottom_walk" if cfg[2]=="bottom_walk" else "swim"
 var at:Vector3=animal.position;at.y=0;target.y=0
 var delta:=target-at
 if delta.length()<.08:
  state.route.pop_front()
 else:
  var next:=at.move_toward(target,dt*float(cfg[3]))
  var from_cell:Vector2i=park.construction.cell(at);var to_cell:Vector2i=park.construction.cell(next)
  if region(to_cell)!=region(state.bank) or (from_cell!=to_cell and not park.habitats.neighbors(from_cell).has(to_cell)):
   release(uid);return null
  set_pose(i,next,clip,dt,cfg)
 return "wet_activity"

# The raised lip is drawn above the excavated ground. Only adjust visual
# height here. Ground routes, depths, goals, feeding and costs stay unchanged.
func shore_height(cell:Vector2i,pos:Vector3,floor_y:float,scale:float,submersion:float)->float:
 var wet:=wet_cells.has(cell)
 var center:Vector3=park.construction.cell_world(cell)
 var gap:=INF
 for d:Vector2i in park.habitats.DIRECTIONS:
  if wet_cells.has(cell+d)==wet:continue
  gap=minf(gap,park.construction.CELL*.5-(pos-center).dot(Vector3(d.x,0,d.y)))
 var lip:=SURFACE+.015
 if wet:
  # Adult waterline at breast height for swimmers and below the belly for waders.
  var waterline:=maxf(floor_y,SURFACE-scale*submersion)
  return lerpf(lip,waterline,smoothstep(.115,.68,gap))
 return maxf(floor_y,lerpf(lip,floor_y,smoothstep(.14,.87,gap)))

func set_pose(i:int,pos:Vector3,clip:String,dt:float,cfg:Array):
 var a:Node3D=park.animals[i]
 var current:Vector3=a.position
 var cell:Vector2i=park.construction.cell(pos)
 var floor_y:float=park.construction.height_at(pos)
 var target_y:=floor_y
 if wet_cells.has(cell):
  if clip=="dive":target_y=maxf(floor_y+.15,SURFACE-(.45 if park.population.records[i].species in ["rockhopper","red_ear_slider","platypus","eurasian_otter"] else .68))
  elif clip in ["swim","water_forage"] and cfg[2]!="wade":target_y=maxf(floor_y+.04,SURFACE-.26)
  elif clip=="bottom_walk":target_y=floor_y+.03
 var species:String=park.population.records[i].species
 if WATERLINES.has(species) and clip!="dive":
  target_y=shore_height(cell,pos,floor_y,a.scale.y,WATERLINES[species])
 if clip=="bask":
  target_y+=float({"croc_bask":.106,"turtle_bask":.065,"penguin_deck":.094}.get(props.get(cell,""),0.))
 var delta:=pos-current;delta.y=0
 # Long bills need clearance when lowering into the water at an outside corner.
 if clip=="water_forage" and WATERLINES.has(species):
  var inward:=Vector3.ZERO
  for d:Vector2i in park.habitats.DIRECTIONS:
   if not wet_cells.has(cell+d):inward-=Vector3(d.x,0,d.y)
  if not inward.is_zero_approx():delta=inward
 if delta.length()>.015:a.rotation.y=rotate_toward(a.rotation.y,atan2(-delta.z,delta.x),dt*5.0)
 a.position=Vector3(pos.x,move_toward(current.y,target_y,dt*1.5),pos.z)
 a.get_meta("contact_shadow").visible=not wet_cells.has(cell)
 a.rotation.z=move_toward(a.rotation.z,0.0,dt*2.4)
 park.actions[i]={"walk":"返回或前往岸邊","swim":"水面游泳","dive":"水下游動","wade":"淺水涉水","bottom_walk":"水底推進","water_forage":"水中覓食","bask":"岸邊休息"}.get(clip,"水域活動")
 var pace:float=delta.length()/dt if clip=="walk" and dt>0. and a.has_meta("gait_cycle_m") else -1.
 park.animate(i,clip if park.players[i].has_animation(clip) else "walk",pace)

func step(dt:float):
 timer+=dt
 if timer<2.0:return
 for c in wet_cells:quality[c]=maxf(0.0,float(quality.get(c,100.0))-timer*.025)
 timer=0.0
func snapshot()->Dictionary:return {"cells":wet_cells.duplicate(),"quality":quality.duplicate(),"props":props.duplicate(),"hint":hint_seen,"visits":visits}
func restore(data:Variant):
 if not data is Dictionary:return
 if data.get("cells") is Dictionary:
  for c in data.cells:
   if c is Vector2i and wet_cells.size()<park.capacity.scaled_limit(MAX_CELLS) and park.habitats.usable(region(c)) and basin(c):wet_cells[c]=true
 if data.get("quality") is Dictionary:
  for c in wet_cells:quality[c]=clampf(float(data.quality.get(c,100.0)),0,100)
 if data.get("props") is Dictionary:
  for c in data.props:
   if c is Vector2i and PROPS.has(data.props[c]) and props.size()<park.capacity.scaled_limit(MAX_PROPS):props[c]=data.props[c]
 hint_seen=data.get("hint",false)==true;visits=maxi(0,int(data.get("visits",0)))
