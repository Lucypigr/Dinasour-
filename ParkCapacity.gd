extends RefCounted
## The original constants remain compatibility defaults. Capacity belongs to the saved park.
const TIERS := [[24,12,24],[48,24,80],[80,32,120]]
const LAND_COST := [0,650,1300]
var park:Node
var experimental:=false
var names:Dictionary={}
func _init(p:Node):park=p
func tier()->int:
	if not park.challenge.id.is_empty():return 0
	return park.construction.size_index if experimental else 0
func animal_limit()->int:return TIERS[tier()][0]
func staff_limit()->int:return TIERS[tier()][1]
func guest_limit()->int:return TIERS[tier()][2]
func can_expand(index:int)->bool:
	return park.challenge.id.is_empty() and index>park.construction.size_index and index<3 and (park.sandbox or index==park.construction.size_index+1)
func land_price(index:int)->int:
	return 0 if park.sandbox else LAND_COST[index]
func set_experimental(value:bool)->bool:
	if not park.challenge.id.is_empty():return false
	if not value and (park.population.pending_count()>24 or park.staff.workers.size()>12 or park.visitors.size()>24):return false
	experimental=value
	return true
func zone(c:Vector2i)->Vector2i:
	return Vector2i(floori(float(c.x-park.construction.MIN)/26),floori(float(c.y-park.construction.MIN)/26))
func zone_name(id:Vector2i)->String:
	return names.get(id,"區域 %d-%d"%[id.x+1,id.y+1])
func rename(id:Vector2i,value:String):
	if id.x>=0 and id.y>=0 and id.x<4 and id.y<4:names[id]=value.strip_edges().left(24)
func snapshot()->Dictionary:return {"experimental":experimental,"names":names.duplicate()}
func restore(data:Variant):
	if not data is Dictionary:return
	experimental=data.get("experimental",false)==true and park.challenge.id.is_empty()
	if data.get("names") is Dictionary:
		for key in data.names:
			if key is Vector2i and data.names[key] is String:rename(key,data.names[key])

func scaled_limit(base:int)->int:return base*[1,2,4][park.construction.size_index]
