extends RefCounted
## Named parks are isolated from the five old single-file parks. Original files are never removed.
const PREFIX="pond-slot-"
const EXT=".cfg"
const MIGRATION="user://pond-migration-v1.cfg"
const LIMIT=12*1024*1024
const MODES=["career","sandbox","care","visitor","finance"]
const STORY_MODES=["story_founder","story_rescue","story_savanna","story_rainforest","story_ocean","story_prehistoric"]
const NAMES={"career":"原經營園區","sandbox":"原沙盒園區","care":"照護典範","visitor":"人氣園區","finance":"精打細算","story_founder":"白手起家","story_rescue":"失落的動物園","story_savanna":"非洲草原保育計畫","story_rainforest":"雨林深處","story_ocean":"蔚藍海洋","story_prehistoric":"史前世界"}
const SPECIES=preload("res://ParkSpecies.gd")
const LEGACY={"career":"user://pond-v1.cfg","sandbox":"user://pond-sandbox-v1.cfg","care":"user://pond-challenge-care-v1.cfg","visitor":"user://pond-challenge-visitor-v1.cfg","finance":"user://pond-challenge-finance-v1.cfg"}

static func path(id:String)->String:
 if id.is_empty() or id.length()>64 or not id.is_valid_identifier():return ""
 return "user://"+PREFIX+id+EXT

static func fresh_id()->String:
 return "p_%d_%d"%[int(Time.get_unix_time_from_system()*1000),randi()]

static func read(pathname:String)->ConfigFile:
 if pathname.is_empty() or not FileAccess.file_exists(pathname):return null
 var input:=FileAccess.open(pathname,FileAccess.READ)
 if input==null or input.get_length()>LIMIT:return null
 var cfg:=ConfigFile.new()
 if cfg.parse(input.get_as_text())!=OK:return null
 return cfg

static func finite(value:Variant)->bool:
 return (value is int or value is float) and is_finite(float(value))

static func valid_record(r:Variant)->bool:
 if not r is Dictionary or not ["id","name","species","sex","age","genes","parents","cooldown","court","mate","pregnancy"].all(func(k):return r.has(k)):return false
 if not r.id is int or r.id<1 or not r.name is String or not SPECIES.DATA.has(r.species) or r.sex not in ["F","M"] or not r.parents is Array or not r.pregnancy is Dictionary or not r.genes is Dictionary or not r.mate is int:return false
 for k in ["age","cooldown","court"]:
  if not finite(r[k]) or r[k]<0:return false
 for k in ["size","vitality","fertility"]:
  if not finite(r.genes.get(k)) or r.genes[k]<0 or r.genes[k]>1:return false
 return true

static func valid(cfg:ConfigFile,strict:=true)->bool:
 if cfg==null or not cfg.has_section("park"):return false
 if not cfg.get_value("park","cash",null) is int:return false
 var ledger:Variant=cfg.get_value("park","ledger",null)
 if not ledger is Array or ledger.size()!=4 or not ledger.all(func(v):return v is int):return false
 if not finite(cfg.get_value("park","elapsed",0)) or cfg.get_value("park","elapsed",0)<0:return false
 for key in ["stock","site"]:
  if not cfg.get_value("park",key,0) is int:return false
 if cfg.get_value("park","site",-1) not in [-1,0,1] or cfg.get_value("park","stock",0)<0:return false
 if not strict and not cfg.has_section_key("park","population"):return true
 var pop:Variant=cfg.get_value("park","population",null)
 var construction:Variant=cfg.get_value("park","construction",null)
 var capacity:Variant=cfg.get_value("park","capacity",{})
 if not pop is Dictionary or not pop.get("records") is Array or not pop.get("eggs",[]) is Array or not construction is Dictionary or not capacity is Dictionary:return false
 var size:Variant=construction.get("size_index",0)
 if not size is int or size<0 or size>2:return false
 var mode:Variant=cfg.get_value("slot","mode","career")
 if not mode in MODES and not mode in STORY_MODES:return false
 var limit:int=[24,48,80][size] if capacity.get("experimental",false)==true and mode in ["career","sandbox"] else 24
 var ids:Dictionary={}
 var pending:int=pop.records.size()+pop.get("eggs",[]).size()
 for r in pop.records:
  if not valid_record(r) or ids.has(r.id):return false
  ids[r.id]=true
  if not r.pregnancy.is_empty():
   var child:Variant=r.pregnancy.get("child")
   if not valid_record(child) or ids.has(child.id) or not finite(r.pregnancy.get("remaining")):return false
   ids[child.id]=true
   pending+=1
 for egg in pop.get("eggs",[]):
  if not egg is Dictionary or not valid_record(egg.get("child")) or ids.has(egg.child.id) or not egg.get("position") is Vector3 or not egg.get("relocated") is bool or not finite(egg.get("remaining")):return false
  ids[egg.child.id]=true
 if pending>limit:return false
 var count:=int(pop.records.size())
 for key in ["hunger","eating","positions","relocated"]:
  var value:Variant=cfg.get_value("park",key,[])
  if not value is Array or (strict and value.size()!=count):return false
  for element in value:
   if key in ["hunger","eating"] and not finite(element):return false
   if key=="positions" and (not element is Vector3 or not element.is_finite()):return false
   if key=="relocated" and not element is bool:return false
 for key in ["paths","fences","gates"]:
  var values:Variant=construction.get(key,[])
  if not values is Array or values.size()>[1024,2560,4096][size]:return false
  for item in values:
   if key=="paths" and not item is Vector2i:return false
   if key!="paths" and not item is Vector3i:return false
 var advanced:Variant=construction.get("advanced",{})
 if not advanced is Dictionary:return false
 for key in ["decks","shaped","curves","links","modules","painted"]:
  var values:Variant=advanced.get(key,{})
  if not values is Dictionary or values.size()>(1024 if key=="painted" else 4352 if key=="links" else 4096 if key in ["shaped","curves"] else 256):return false
  for cell in values:
   if not cell is Vector2i:return false
   if key=="links" and (not values[cell] is Array or values[cell].size()>12 or not values[cell].all(func(v):return v is Vector2i)):return false
   if key=="modules" and (not values[cell] is Array or values[cell].size()>6 or not values[cell].all(func(v):return preload("res://ParkBuildParts.gd").valid_row(v))):return false
 for key in ["welfare","staff","guest_sim","economy","research","crisis","ecology","habitat_art","wetland","aviary","aquarium","rainforest","progress","tutorial_v2","transport"]:
  if cfg.has_section_key("park",key) and not cfg.get_value("park",key) is Dictionary:return false
 if mode not in ["career","sandbox"]:
  var challenge:Variant=cfg.get_value("park","challenge",{})
  if not challenge is Dictionary or challenge.get("id","")!=mode:return false
  if str(mode).begins_with("story_") :
   if challenge.get("career_version")!=1 or challenge.get("ready")!=true or not challenge.get("medal") is int or challenge.medal<0 or challenge.medal>3 or not finite(challenge.get("seconds")) or challenge.seconds<0 or not finite(challenge.get("stable",0)) or not challenge.get("baseline") is Dictionary:return false
   if not challenge.baseline.get("evidence",{}) is Dictionary or not challenge.get("hatches",0) is int or challenge.get("hatches",0)<0 or not challenge.get("underwater_views",0) is int or challenge.get("underwater_views",0)<0:return false
   for e in challenge.baseline.get("evidence",{}).values():
    if not e is Dictionary:return false
 return true

static func stamp(cfg:ConfigFile,kind:String,title:String):
 cfg.set_value("slot","mode",kind)
 cfg.set_value("slot","name",title.strip_edges().left(32))
 cfg.set_value("slot","updated",int(Time.get_unix_time_from_system()))
 cfg.set_value("slot","format",1)

static func atomic(cfg:ConfigFile,destination:String,backup:=true)->bool:
 var tmp:=destination+".tmp"
 if cfg.save(tmp)!=OK:return false
 if read(tmp)==null:return false
 # Copy the previous complete generation before replacing it. Failed writes leave both old generations.
 if backup and FileAccess.file_exists(destination):
  var old:=read(destination)
  if old!=null and old.has_section("park"):
   if DirAccess.copy_absolute(destination,destination+".bak.tmp")!=OK:return false
   if DirAccess.rename_absolute(destination+".bak.tmp",destination+".bak")!=OK:return false
 return DirAccess.rename_absolute(tmp,destination)==OK

static func migrate()->Array:
 var failed:Array=[]
 var state:=ConfigFile.new()
 state.load(MIGRATION)
 for kind in LEGACY:
  var old:String=LEGACY[kind]
  var dest:=path("legacy_"+kind)
  if state.get_value("migrated",kind,false)==true or not FileAccess.file_exists(old):continue
  if FileAccess.file_exists(dest):
   if read(dest)!=null:state.set_value("migrated",kind,true)
   else:failed.append(kind)
   continue
  var cfg:=read(old)
  if cfg==null:failed.append(kind);continue
  stamp(cfg,kind,NAMES[kind])
  if not valid(cfg,false) or not atomic(cfg,dest,false):failed.append(kind);continue
  state.set_value("migrated",kind,true)
 if state.save(MIGRATION)!=OK:failed.append("migration index")
 return failed

static func metadata(id:String)->Dictionary:
 var pathname:=path(id)
 var cfg:=read(pathname)
 if cfg==null or not valid(cfg,false):return {"id":id,"valid":false,"backup":FileAccess.file_exists(pathname+".bak"),"manual":FileAccess.file_exists(pathname+".manual")}
 var eco:Dictionary=cfg.get_value("park","economy",{}) if cfg.get_value("park","economy",{}) is Dictionary else {}
 var pop:Dictionary=cfg.get_value("park","population",{}) if cfg.get_value("park","population",{}) is Dictionary else {}
 var guests:Dictionary=cfg.get_value("park","guest_sim",{}) if cfg.get_value("park","guest_sim",{}) is Dictionary else {}
 var research:Dictionary=cfg.get_value("park","research",{}) if cfg.get_value("park","research",{}) is Dictionary else {}
 return {"id":id,"valid":true,"name":str(cfg.get_value("slot","name","園區")).left(32),"mode":str(cfg.get_value("slot","mode","career")),"updated":int(cfg.get_value("slot","updated",0)),"day":int(eco.get("day",1)),"cash":cfg.get_value("park","cash",0),"rating":float(guests.get("rating",70.0)),"reputation":float(research.get("reputation",0.0)),"animals":pop.get("records",[{},{}]).size(),"backup":FileAccess.file_exists(pathname+".bak"),"manual":FileAccess.file_exists(pathname+".manual")}

static func list_slots()->Array:
 var files:=DirAccess.get_files_at("user://")
 var ids:Dictionary={}
 for file in files:
  if file.begins_with(PREFIX) and (file.ends_with(EXT) or file.ends_with(EXT+".bak") or file.ends_with(EXT+".manual")):
   var id:=file.trim_prefix(PREFIX).trim_suffix(".bak").trim_suffix(".manual").trim_suffix(EXT)
   if not path(id).is_empty():ids[id]=metadata(id)
 var rows:=ids.values()
 rows.sort_custom(func(a,b):return int(a.get("updated",0))>int(b.get("updated",0)))
 return rows

static func export_slot(id:String)->String:
 var cfg:=read(path(id))
 if not valid(cfg,false):return ""
 var body:=cfg.encode_to_text()
 return JSON.stringify({"format":"pond-journal-save-1","body":body,"sha256":body.sha256_text()})

static func import_slot(text:String)->String:
 if text.length()>LIMIT*2:return ""
 var parser:=JSON.new()
 if parser.parse(text)!=OK:return ""
 var obj:Variant=parser.data
 if not obj is Dictionary or obj.get("format")!="pond-journal-save-1" or not obj.get("body") is String or obj.body.length()>LIMIT or obj.get("sha256")!=obj.body.sha256_text():return ""
 # Imported data must be inert Variant text; reject object/resource constructors.
 var forbidden:=RegEx.new()
 forbidden.compile("(?i)(Object|Resource|ExtResource|SubResource|Callable|Signal|RID)\\s*\\(")
 if forbidden.search(obj.body)!=null:return ""
 var cfg:=ConfigFile.new()
 if cfg.parse(obj.body)!=OK or not valid(cfg,true):return ""
 var id:=fresh_id()
 stamp(cfg,cfg.get_value("slot","mode","career"),str(cfg.get_value("slot","name","匯入園區"))+"（匯入）")
 return id if atomic(cfg,path(id),false) else ""

static func backup(id:String)->bool:
 var p:=path(id);var cfg:=read(p)
 return valid(cfg,false) and atomic(cfg,p+".bak",false)

static func manual_backup(id:String)->bool:
 var p:=path(id);var cfg:=read(p)
 return valid(cfg,false) and atomic(cfg,p+".manual",false)

static func recover(id:String,manual:=false)->String:
 var cfg:=read(path(id)+(".manual" if manual else ".bak"))
 if not valid(cfg,false):return ""
 var new_id:=fresh_id()
 stamp(cfg,cfg.get_value("slot","mode","career"),str(cfg.get_value("slot","name","園區"))+"（備份）")
 return new_id if atomic(cfg,path(new_id),false) else ""

static func archive(id:String)->bool:
 var p:=path(id)
 if p.is_empty() or not FileAccess.file_exists(p):return false
 # Recoverable archive, not deletion. Backup may still be opened as a fresh slot.
 if not backup(id):return false
 return DirAccess.rename_absolute(p,p+".archived-"+str(int(Time.get_unix_time_from_system())))==OK
