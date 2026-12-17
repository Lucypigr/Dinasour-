extends RefCounted
## A protected civic walkway, separate from purchased construction IDs.
const LEGACY:=Vector2i(-6,1)
const EDGE:=Vector2i(-26,1)
const DIRS:=[Vector2i.RIGHT,Vector2i.DOWN,Vector2i.UP,Vector2i.LEFT]
var park:Node
var route_cells:Array[Vector2i]=[]
var start:=LEGACY
var additional_blocked:Dictionary={}

func _init(p:Node):
	park=p

func free_cell(c:Vector2i)->bool:
	var d:RefCounted=park.construction
	if c==LEGACY:return true
	if not d.within_cell(c) or not d.flat_cell(c) or d.protected_path(c) or d.reserved(c) or park.habitats.region_at(c)>=0:return false
	if additional_blocked.has(c):return false
	if d.paths.has(c) and not d.public_path(c):return false
	if park.staff.logistics.sites.has(c) or park.guests.facilities.has(c) or park.guests.platforms.has(c) or park.habitat_art.items.has(c) or park.habitat_art.terrain.has(c) or park.welfare.facilities.has(c):return false
	if park.habitat_food.has(c) or park.habitat_meat.has(c) or park.habitat_eucalyptus.has(c):return false
	for supply in park.specialist_food.values():
		if supply.has(c):return false
	# Do not cut along existing enclosure edges or alter any existing plot.
	for e:Vector3i in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
		if d.fences.has(e):return false
	return true

func find_route()->Array[Vector2i]:
	if not free_cell(EDGE):return []
	var q:Array[Vector2i]=[EDGE]
	var prev:Dictionary={EDGE:EDGE}
	var head:=0
	while head<q.size():
		var c:Vector2i=q[head]
		head+=1
		if c==LEGACY:
			var result:Array[Vector2i]=[c]
			while c!=EDGE:
				c=prev[c]
				result.push_front(c)
			return result
		for off:Vector2i in DIRS:
			var n:=c+off
			if not prev.has(n) and free_cell(n) and not park.construction.fences.has(park.habitats.edge(c,n)):
				prev[n]=c
				q.append(n)
	return []

func migrate(saved:Variant=[])->bool:
	var d:RefCounted=park.construction
	if not route_cells.is_empty():return true
	var candidate:Array[Vector2i]=[]
	if saved is Array and saved.size()>=2 and saved[0]==EDGE and saved[-1]==LEGACY and saved.size()<=2704:
		var good:=true
		for c in saved:
			if not c is Vector2i or candidate.has(c) or not free_cell(c):
				good=false
				break
			if not candidate.is_empty():
				var diff:Vector2i=c-candidate[-1]
				if absi(diff.x)+absi(diff.y)!=1 or d.fences.has(park.habitats.edge(candidate[-1],c)):
					good=false
					break
			candidate.append(c)
		if not good:candidate.clear()
	if candidate.is_empty():candidate=find_route()
	if candidate.is_empty():return false
	route_cells=candidate
	start=EDGE
	for c in route_cells:
		if c!=LEGACY:d.entrance_cells[c]=true
	park.habitats.rebuild()
	park.staff.route_cache.clear()
	park.guests.START=start
	park.guests.rebuild_network()
	return true
