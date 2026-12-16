extends RefCounted
## Non-timed scenario objectives; all evidence is read from the live park.
const SPECIES=preload("res://ParkSpecies.gd")
const COLLECTION="user://pond-career-medals-v1.cfg"
const MEDALS=["未獲獎牌","銅牌","銀牌","金牌"]
const STORIES={
 "story_founder":{"name":"白手起家","cash":1800,"difficulty":"入門","story":"小池塘旁的地契交到你手中。把兩隻水豚的家發展為能自給自足的動物園。","course":"finance","stages":[[["habitat","可達新棲地",1],["species2","可觀賞物種",2]],[["service","遊客服務種類",3],["sight","實際觀賞",15]],[["profit_days","連續正營業淨利日",2],["happy","滿意離園",12]]]},
 "story_rescue":{"name":"失落的動物園","cash":2200,"difficulty":"進階","story":"昔日的明星園區因欠款、設備磨損與感染而停滯。居民需要一位願意親自整理營運的園長。","course":"vet","stages":[[["treatment","實際完成治療",1],["repaired","原有老舊大門修復",1]],[["clean","最低清潔度",65],["staff","在職員工",2]],[["profit_days","連續正營業淨利日",2],["happy","滿意離園",8]]]},
 "story_savanna":{"name":"非洲草原保育計畫","cash":6000,"difficulty":"進階","story":"保育站委託你重建草原動物族群。讓有相容性的動物共居，讓遊客理解保育價值。","course":"conservation","stages":[[["savanna","健康草原物種",2],["mixed","相容混養草原棲地",1]],[["savanna_birth","草原動物自然出生",1],["education","完成遊客教育",3]],[["savanna_release","草原動物野放",1],["theme_sight","草原動物觀賞",8]]]},
 "story_rainforest":{"name":"雨林深處","cash":8500,"difficulty":"進階","story":"雨季來臨前，請讓玻璃館、鳥園和生態展示箱成為安全的雨林避風港。","course":"rainforest","stages":[[["halls","溫濕度正常雨林館",1],["aviary","在用封閉鳥園",1],["boxes","運作且有居民的展示箱",1]],[["rain_species","健康鳥類及展示物種",2],["theme_sight","雨林動物觀賞",8]],[["rain_species","健康鳥類及展示物種",2],["education","完成遊客教育",2],["profit_days","連續正營業淨利日",1]]]},
 "story_ocean":{"name":"蔚藍海洋","cash":9500,"difficulty":"專家","story":"港灣的水族館需要重新營運。管理淡海水展示、循環設備以及水下通道，讓入場費負擔維護。","course":"aquarium","stages":[[["salt","正常海水水槽",1],["fresh","正常淡水水槽",1]],[["underwater","完成水下通道觀景",2],["theme_sight","水族動物觀賞",6]],[["quality","最低使用中水質",75],["profit_days","連續正營業淨利日",2],["happy","滿意離園",8]]]},
 "story_prehistoric":{"name":"史前世界","cash":6500,"difficulty":"專家","story":"研究站已取得一片空地。從化石探勘開始，讓首次人工復育的史前居民安全抵達。","course":"dinosaur","stages":[[["dna","完整恐龍 DNA",1],["lab","研究室及孵化中心",1]],[["hatches","實際人工孵化恐龍",1],["dino","可觀賞恐龍物種",1]],[["theme_sight","恐龍觀賞",6],["profit_days","連續正營業淨利日",1],["habitat","可達封閉新棲地",2]]]}
}
const ADVICE={"habitat":"從道路拉出封閉圍欄與大門，確認員工與遊客可達。","species2":"在市場引進不同物種並安置到遊客可觀景的棲地。","service":"沿已連通道路建造飲水、休息或餐飲設施。","sight":"沿圍欄設置觀景路線，等待來客實際觀賞。","profit_days":"從財務中心調整票價、維護與員工配置；等待完整財務日。","happy":"檢查遊客飲水、休息、餐飲與實際觀景結果。","treatment":"選擇病患、建獸醫中心或派遣獸醫，支付治療費。","repaired":"從危機管理修復開局的老舊大門。","clean":"聘用清潔員，配置就近清潔站與棲地工作區。","staff":"從員工管理僱用合適職業並指派區域。","savanna":"檢查草原物種的空間、群居及個體福利。","mixed":"把相容草食動物安置在同一座足夠大的棲地。","savanna_birth":"備妥健康親本和足夠幼崽空間，等待自然繁殖。","education":"建造動物解說站並等待遊客完成課程。","savanna_release":"等待園內出生的草原動物成年及健康達標，再到保育介面野放。","theme_sight":"在主題棲地旁設可達觀景點，讓遊客實際抵達。","halls":"維持玻璃館的通風、加熱及溫濕度控制。","aviary":"提供封閉鳥園、雙門與合適翼展空間。","boxes":"安置相容爬蟲及兩棲類，保留照明與溫濕度設備。","rain_species":"配備專用食性、棲架及補給，維持每隻動物福利。","salt":"保持有居民的海水槽、循環及正常水質。","fresh":"用空棲地建立淡水展示槽，配置循環設備。","underwater":"連通水下隧道兩端的公共步道，等待實際觀賞。","quality":"維護循環、過濾和增氧設備，避免水槽負荷過重。","dna":"建造研究室，探索化石及逐次分析 DNA。","lab":"建造研究室及孵化中心。","hatches":"完成 DNA 後，在可達的大型封閉棲地付費孵化恐龍。"}
const SAVANNA=["zebra","giraffe","impala","wildebeest","ostrich","elephant","rhino"]
var park:Node
var challenge:Node
var seeding:=false
var ready:=false
var seed_error:=""
var initial_gate:Variant=null
var stable:=0.0
var sample:=0.0
var baseline:Dictionary={}
var cached:Dictionary={}
var last_message:=""
var hatches:=0
var underwater_views:=0
func _init(p:Node,c:Node):
 park=p;challenge=c
static func owns(key:String)->bool:return STORIES.has(key)
static func best(key:String)->Dictionary:
 var file:=ConfigFile.new()
 file.load(COLLECTION)
 var value:Variant=file.get_value("best",key,{})
 return value if value is Dictionary else {}
func record_best():
 if park.preview_session:return
 var file:=ConfigFile.new();file.load(COLLECTION)
 var old:Dictionary=best(challenge.id)
 if challenge.medal>int(old.get("medal",0)) or (challenge.medal==int(old.get("medal",0)) and challenge.seconds<float(old.get("seconds",INF))):
  file.set_value("best",challenge.id,{"medal":challenge.medal,"seconds":challenge.seconds,"day":park.economy.day,"name":park.slot_name})
  load("res://ParkSaveSlots.gd").atomic(file,COLLECTION,false)
func seed():
 seeding=true
 var setup=preload("res://ParkCareerSeed.gd").new(park,self)
 seed_error=setup.run(challenge.id)
 ready=seed_error.is_empty()
 seeding=false
 if not ready:
  push_error("Career initial park: "+seed_error)
  park.info="劇情建立失敗："+seed_error+"；未覆蓋其他存檔"
  return
 baseline={"birth":park.population.births,"treatment":park.crisis.treatments,"evidence":park.population.evidence.duplicate(true)}
 park.economy.start()
 park.guests.refresh_views()
 cached=metrics()
func healthy(i:int)->bool:
 var scores:Array=park.welfare_scores(i)
 return not park.crisis.ill(i) and not park.crisis.escaped(i) and park.welfare.overall(scores)>=70 and scores.min()>=40 and park.welfare.individuals[i].health>=65
func safe()->bool:
 if park.animals.size()<2 or park.crisis.closed() or park.economy.upkeep_debt>0 or not park.economy.loan.is_empty() or park.cash<0:return false
 for w in park.staff.workers:
  if w.debt>0:return false
 for i in park.animals.size():
  if not healthy(i):return false
 return true
func evidence(keys:Array,kind:String)->int:
 var n:=0
 for k in keys:
  var current:Dictionary=park.population.evidence.get(k,{})
  var prev:Dictionary=baseline.get("evidence",{}).get(k,{})
  n+=maxi(0,int(current.get(kind,0))-int(prev.get(kind,0)))
 return n
func metrics()->Dictionary:
 var v:Dictionary=park.progress.metrics()
 v.profit_days=0
 for i in range(park.economy.history.size()):
  if int(park.economy.history[i].get("operating_profit",0))<=0:break
  v.profit_days+=1
 v.treatment=park.crisis.treatments-int(baseline.get("treatment",0))
 v.repaired=int(initial_gate is Vector3i and park.construction.gates.has(initial_gate) and park.crisis.gate_health.get(initial_gate,100.0)>=80)
 v.clean=100
 v.worst=100
 var grass:Dictionary={};var mixed:Dictionary={};var rain:Dictionary={}
 for i in park.animals.size():
  var r:Dictionary=park.population.records[i]
  var k:String=r.species
  var id:int=park.crisis.home_id(i)
  var scores:Array=park.welfare_scores(i)
  v.worst=mini(v.worst,roundi(park.welfare.overall(scores)))
  v.clean=mini(v.clean,roundi(park.staff.cleanliness(i)))
  if not healthy(i) or not park.habitats.usable(id):continue
  if k in SAVANNA:
   grass[k]=true
   if not mixed.has(id):mixed[id]={}
   mixed[id][k]=true
  if SPECIES.FLIGHT.has(k) or SPECIES.EXHIBIT.has(k):rain[k]=true
 v.savanna=grass.size()
 v.mixed=0
 for id in mixed:
  var keys:Array=mixed[id].keys()
  if keys.size()>=2:
   var ok:=true
   for a in keys:
    for b in keys:
     if a!=b and SPECIES.mixing(a,b).level>=2:ok=false
   if ok:v.mixed+=1
 v.savanna_birth=evidence(SAVANNA,"birth")
 v.savanna_release=evidence(SAVANNA,"released")
 v.education=park.economy.education_visits
 v.rain_species=rain.size();v.halls=0;v.boxes=0;v.aviary=0
 for c in park.rainforest.rooms:
  var room:Dictionary=park.rainforest.rooms[c]
  var id:int=park.habitats.region_at(c)
  if not park.habitats.usable(id) or room.condition<65 or absf(room.temperature-room.target_t)>3 or absf(room.humidity-room.target_h)>12 or not room.vent or not room.light:continue
  if room.kind=="hall":v.halls+=1
  elif park.population.records.any(func(r):return SPECIES.EXHIBIT.has(r.species) and park.crisis.home_id(park.population.index_of(r.id))==id):v.boxes+=1
 var birds:Dictionary={}
 for i in park.animals.size():
  if SPECIES.FLIGHT.has(park.population.records[i].species):
   var id:int=park.crisis.home_id(i)
   if id>=0 and park.aviary.sealed(id).closed:birds[id]=true
 v.aviary=birds.size()
 v.salt=0;v.fresh=0;v.quality=100;v.underwater=underwater_views
 var tanks:Dictionary={}
 for c in park.aquarium.tanks:
  var id:int=park.habitats.region_at(c)
  if not park.habitats.usable(id):continue
  if not tanks.has(id):tanks[id]=[]
  tanks[id].append(c)
 for id in tanks:
  var q:float=park.aquarium.quality(id)
  v.quality=mini(v.quality,roundi(q))
  if q<75:continue
  if not park.aquarium.props.keys().any(func(c):return park.habitats.region_at(c)==id and park.aquarium.props[c] in ["circulation","filter"]):continue
  var cells:Array=tanks[id]
  if cells.all(func(c):return float(park.aquarium.tanks[c].salt)<=2):v.fresh+=1
  if cells.all(func(c):return float(park.aquarium.tanks[c].salt)>=30) and park.aquarium.has_marine(id):v.salt+=1
 v.lab=int(park.research.lab_built and park.research.hatchery_built)
 v.hatches=hatches
 v.theme_sight=0
 for k in park.guests.species_visits:
  var match_theme:bool=(challenge.id=="story_savanna" and k in SAVANNA) or (challenge.id=="story_rainforest" and (SPECIES.FLIGHT.has(k) or SPECIES.EXHIBIT.has(k))) or (challenge.id=="story_ocean" and SPECIES.MARINE.has(k)) or (challenge.id=="story_prehistoric" and k in park.research.DINOS)
  if match_theme:v.theme_sight+=int(park.guests.species_visits[k])
 return v
func step(dt:float):
 if not ready or challenge.medal>=3:return
 challenge.seconds+=maxf(dt,0)
 sample+=maxf(dt,0)
 if sample<1:return
 stable=stable+sample if safe() else 0.0
 sample=0
 cached=metrics()
 var stages:Array=STORIES[challenge.id].stages
 for stage in range(challenge.medal+1):
  for goal in stages[stage]:
   if cached.get(goal[0],0)<goal[2]:return
 if challenge.medal==2 and stable<30:return
 challenge.medal+=1
 challenge.status="won" if challenge.medal==3 else "running"
 last_message="獲得"+MEDALS[challenge.medal]+"！"+("委託完成，仍可繼續經營。" if challenge.medal==3 else "下一階段委託已開啟。")
 park.info=last_message;park.audio_park.notify_event()
 park.persist()
 if not park.save_error:record_best()
func snapshot()->Dictionary:
 return {"id":challenge.id,"career_version":1,"ready":ready,"seconds":challenge.seconds,"medal":challenge.medal,"stable":stable,"initial_gate":initial_gate,"baseline":baseline,"hatches":hatches,"underwater_views":underwater_views}
func restore(data:Dictionary):
 ready=data.get("ready",false)==true
 challenge.seconds=maxf(0,float(data.get("seconds",0)))
 challenge.medal=clampi(int(data.get("medal",0)),0,3)
 challenge.status="won" if challenge.medal==3 else "running"
 stable=clampf(float(data.get("stable",0)),0,challenge.seconds)
 hatches=maxi(0,int(data.get("hatches",0)))
 underwater_views=maxi(0,int(data.get("underwater_views",0)))
 initial_gate=data.get("initial_gate")
 baseline=data.get("baseline",{}) if data.get("baseline",{}) is Dictionary else {}
func hud()->String:
 if challenge.medal>=3:return "委託完成"
 if not ready:return "園區建立未完成"
 for goal in STORIES[challenge.id].stages[challenge.medal]:
  var value:int=int(cached.get(goal[0],0))
  if value<goal[2]:return "%s %d/%d"%[goal[1],value,goal[2]]
 return "等待下一階段條件" if challenge.medal<2 else "安全持續 %.0f/30 秒"%minf(stable,30)
func description()->String:
 var spec:Dictionary=STORIES[challenge.id]
 var v:=metrics()
 var result:String=spec.story+"\n"+MEDALS[challenge.medal]+"｜已經營 %d 日\n"%park.economy.day
 for i in 3:
  result+="\n"+MEDALS[i+1]+(" ✓" if challenge.medal>i else " · 進行中" if challenge.medal==i else "")+"\n"
  for g in spec.stages[i]:
   result+="%s：%d / %d%s\n"%[g[1],v.get(g[0],0),g[2]," ✓" if v.get(g[0],0)>=g[2] else ""]
 result+="\n最低個體福利 %d%%｜健康、無欠款及貸款：%s｜金牌安全持續 %.0f/30 秒"%[v.worst,"符合" if safe() else "尚未符合",minf(stable,30)]
 if not ready:result+="\n"+seed_error
 if not last_message.is_empty():result+="\n"+last_message
 if challenge.medal==3:return result+"\n委託圓滿完成，可繼續經營；不發放額外資金。"
 for g in spec.stages[challenge.medal]:
  if v.get(g[0],0)<g[2]:return result+"\n下一步："+ADVICE.get(g[0],g[1])
 return result+"\n下一步：確認之前的目標與個體健康，金牌需連續安全 30 秒。"
