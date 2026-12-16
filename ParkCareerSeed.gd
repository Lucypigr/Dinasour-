extends RefCounted
## Paid starting layouts; no changes to simulation prices, needs, or capacity.
const S=preload("res://ParkSpecies.gd")
var p:Node
var career:RefCounted
var error:=""
func _init(park:Node,owner:RefCounted):p=park;career=owner
func require(ok:bool,what:String)->bool:
 if not ok and error.is_empty():error=what
 return ok
func home(k:String,side:int=0,north:=false)->Variant:
 p.market.select_species(k)
 if not require(p.market.quick_build(side,north),"建造 "+k+"："+p.market.status):return null
 return p.market.target
func resident(k:String,c:Variant,sex:String)->bool:
 if c==null:return false
 # Research already possessed by the previous owner, only for actual opening residents.
 if not p.research.unlocked(k) and k not in S.DINOS:p.research.researched[k]=true
 p.market.select_species(k);p.market.target=c;p.market.sex=sex
 return require(p.market.buy(),"安置 "+k+"："+p.market.status)
func pair(k:String,c:Variant,count:int=2):
 for i in count:
  if not resident(k,c,"F" if i%2==0 else "M"):return
func services(kinds:Array,near:Variant=null):
 for k in kinds:
  var placed:=false
  var roads:Array=p.guests.reachable.keys()
  roads.sort_custom(func(a,b):return Vector2(a-near).length_squared()<Vector2(b-near).length_squared() if near is Vector2i else a.x<b.x if a.x!=b.x else a.y<b.y)
  for road:Vector2i in roads:
   for d:Vector2i in p.guests.DIRS:
    var c:=road+d
    if p.guests.build(c,k):placed=true;break
   if placed:break
  require(placed,"遊客服務 "+k)
func team(roles:Array):
 for k in ["prep","rest","cleaning","maintenance"]:require(p.staff.build(k),"後勤 "+k)
 for r in roles:require(p.staff.hire(r),"僱用 "+r)
func paid_path(a:Vector2i,b:Vector2i)->bool:
 var plan:Dictionary=p.construction.path_preview(a,b)
 if plan.items.is_empty():return true
 p.build_plan=plan;p.apply_construction()
 return plan.items.all(func(c):return p.construction.paths.has(c) or p.construction.protected_path(c))
func local(c:Variant,kinds:Array):
 if c==null:return
 for k in kinds:
  var loc:Variant=p.staff.logistics.find_site(c)
  if loc!=null:require(p.staff.logistics.build(k,loc,c),"區域後勤 "+k)
func decorate(c:Variant,biome:String,props:Array):
 if not c is Vector2i:return
 if biome!="grass":p.habitat_art.paint(biome,c)
 var id:int=p.habitats.region_at(c)
 for k in props:
  for n:Vector2i in p.habitats.regions[id].cells:
   if p.habitat_art.free_cell(n) and p.habitat_art.place(k,n):break
func tunnel(c:Vector2i):
 var id:int=p.habitats.region_at(c)
 var cells:Array=p.habitats.regions[id].cells
 var min_y:int=c.y;var max_y:int=c.y;var max_x:int=c.x
 for cell:Vector2i in cells:
  min_y=mini(min_y,cell.y);max_y=maxi(max_y,cell.y);max_x=maxi(max_x,cell.x)
 if not require(paid_path(Vector2i(max_x,min_y-1),Vector2i(max_x+1,min_y-1)),"水族入口道路"):return
 if not require(paid_path(Vector2i(max_x+1,min_y-1),Vector2i(max_x+1,max_y+1)),"水族側面道路"):return
 if not require(paid_path(Vector2i(max_x+1,max_y+1),Vector2i(max_x,max_y+1)),"水族出口道路"):return
 for y in range(min_y,max_y+1):
  if not require(p.aquarium.tunnel_edit(Vector2i(max_x,y),"entrance" if y in [min_y,max_y] else "tunnel"),"水下隧道 "+str(y)):return
 require(not p.aquarium.tunnel_path(id).is_empty(),"水下隧道可達")
func run(key:String)->String:
 p.choose(0);p.build()
 for i in 4:p.feed()
 require(p.site>=0,"原園食槽")
 match key:
  "story_founder":
   services(["bench","drink"])
   require(p.staff.build("prep"),"飼料室")
   require(p.staff.hire("keeper"),"飼養員")
  "story_rescue":
   var c:Variant=home("deer",5)
   pair("deer",c);decorate(c,"leaf",["tree"])
   team(["keeper","cleaner"]);services(["bench","drink"])
   require(p.crisis.build_clinic(),"獸醫中心")
   require(p.crisis.infect(0),"初始患病")
   if not p.construction.gates.is_empty():
    career.initial_gate=p.construction.gates.keys()[0]
    p.crisis.gate_health[career.initial_gate]=38.0
   if c!=null:p.staff.waste[c]=7
   p.economy.upkeep_debt=60
   p.economy.prices.ticket=2
  "story_savanna":
   var c:Variant=home("giraffe",9)
   pair("giraffe",c);pair("zebra",c)
   decorate(c,"grass",["tree","ball","shelter","grass_tuft","boulder","tree","bush"])
   team(["keeper","keeper","cleaner","cleaner","mechanic","vet"])
   require(p.crisis.build_clinic(),"草原獸醫中心")
   local(c,["prep","rest","cleaning","clinic"])
   services(["education","restaurant","drink","bench","toilet"])
  "story_rainforest":
   var hall:Variant=home("capybara",4)
   if hall!=null:require(p.rainforest.edit(hall,"hall"),"熱帶雨林館")
   decorate(hall,"jungle",["palm","rock","fern","bamboo","fern","bush"])
   var bird:Variant=home("blue_yellow_macaw")
   pair("blue_yellow_macaw",bird,3)
   decorate(bird,"jungle",["tree","rock"])
   var box:Variant=home("green_iguana",0,true)
   pair("green_iguana",box,1)
   team(["keeper","keeper","cleaner","mechanic"]);services(["education","restaurant","drink","pavilion","toilet"])
  "story_ocean":
   var sea:Variant=home("blacktip_reef_shark",6)
   if sea!=null:tunnel(sea)
   pair("blacktip_reef_shark",sea)
   # No freshwater fish species exists in the 115-species catalog. The fresh
   # display is a genuine unstocked water-quality exhibit, not a recoloured animal.
   var fresh:Variant=home("deer",4,true)
   if fresh!=null:
    var id:int=p.habitats.region_at(fresh)
    for c in p.habitats.regions[id].cells:
     p.welfare.facilities.erase(c);p.habitat_food.erase(c)
    require(p.aquarium.preset(fresh,"fresh"),"淡水展示槽")
    var entry:Vector2i=p.habitats.regions[id].entries[0]
    require(p.aquarium.place(entry+Vector2i.RIGHT,"circulation"),"淡水循環")
   team(["keeper","keeper","cleaner","mechanic","vet"]);require(p.crisis.build_clinic(),"水族獸醫中心")
   local(sea,["prep","rest","cleaning","clinic"])
   services(["restaurant","drink","pavilion","toilet","education","bin"],sea)
   services(["drink","bench","bin"])
  "story_prehistoric":
   var c:Variant=home("triceratops",8)
   decorate(c,"leaf",["rock","tree","boulder","fallen_tree","fern","rockery"])
   require(p.research.build("lab"),"研究室");require(p.research.build("hatchery"),"孵化中心")
   team(["keeper","cleaner","mechanic"])
   services(["education","drink","bench"])
 p.market.close();p.construction_view.highlight_habitat([]);p.construction_view.show_grid(false)
 p.guests.refresh_views();p.staff.draw_waste()
 p.construction_view.show_food(p.habitat_food,p.habitat_meat)
 p.construction_view.show_facilities(p.welfare.facilities)
 p.fit_park()
 return error
