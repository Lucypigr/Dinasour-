extends RefCounted
## Flood-fill only after topology changes. Closed gates remain animal barriers.
const DIRECTIONS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const MIN_CELLS := 4
var model: RefCounted
var regions: Array[Dictionary] = []
var cell_region := {}
var route_cache := {}
var route_searches := 0
var topology_edges:Dictionary={}
var topology_upper:=0
var flood_rebuilds:=0

func _init(construction: RefCounted):
	model = construction

func edge(a: Vector2i,b: Vector2i) -> Vector3i:
	if a.x != b.x:
		return Vector3i(maxi(a.x,b.x),a.y,1)
	return Vector3i(a.x,maxi(a.y,b.y),0)

func neighbors(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d: Vector2i in DIRECTIONS:
		var n := c+d
		if model.within_cell(n) and not model.fences.has(edge(c,n)):
			out.append(n)
	return out

func rebuild():
	route_cache.clear()
	# Paths, gates and surface styles do not change the connected components.
	# Recompute only access/conflict metadata if fence edges and bounds match.
	if topology_upper==model.upper() and topology_edges==model.fences:
		refresh_access()
		return
	topology_edges=model.fences.duplicate()
	topology_upper=model.upper()
	flood_rebuilds+=1
	regions.clear()
	cell_region.clear()
	if model.fences.is_empty():
		return
	# Only cells within the fence envelope can be enclosed. One exterior
	# border is sufficient; the unbounded outside is never a habitat.
	var lo:=Vector2i(model.upper(),model.upper())
	var hi:=Vector2i(model.MIN,model.MIN)
	for edge_id:Vector3i in model.fences:
		var v:=Vector2i(edge_id.x,edge_id.y)
		lo=lo.min(v-Vector2i.ONE)
		hi=hi.max(v+Vector2i.ONE)
	lo=lo.max(Vector2i.ONE*model.MIN)
	hi=hi.min(Vector2i.ONE*(model.upper()-1))
	var envelope:=Rect2i(lo,hi-lo+Vector2i.ONE)
	var visited := {}
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var start := Vector2i(x,z)
			if visited.has(start):
				continue
			var queue: Array[Vector2i] = [start]
			visited[start] = true
			var head := 0
			var open := false
			var conflict := false
			while head < queue.size():
				var c := queue[head]
				head += 1
				for d: Vector2i in DIRECTIONS:
					var n := c+d
					if model.fences.has(edge(c,n)):
						continue
					if not envelope.has_point(n):
						open = true
					elif not visited.has(n):
						visited[n] = true
						queue.append(n)
			if open:
				continue
			conflict=queue.any(func(c):return model.protected_path(c) or model.paths.has(c))
			var id := regions.size()
			regions.append({"cells":queue,"area":queue.size()*model.CELL*model.CELL,"conflict":conflict,"entries":[],"border":[]})
			for c in queue:
				cell_region[c] = id
	refresh_access()

func refresh_access():
	for row:Dictionary in regions:
		row.conflict=row.cells.any(func(c):return model.protected_path(c) or model.paths.has(c))
		row.entries.clear()
		row.border.clear()
	# A gate must separate this enclosure from the exterior and touch a road.
	for e: Vector3i in model.gates:
		var pair: Array[Vector2i] = model.adjacent_cells(e)
		for i in 2:
			var inner := pair[i]
			var outer := pair[1-i]
			var id := region_at(inner)
			if id >= 0 and region_at(outer) == -1 and model.paths.has(outer):
				regions[id].entries.append(inner)
	# Cached perimeter destinations for natural patrols; rebuilt only on construction.
	for id in regions.size():
		for c: Vector2i in regions[id].cells:
			if regions[id].entries.has(c): continue
			for d: Vector2i in DIRECTIONS:
				if region_at(c+d)!=id:
					regions[id].border.append(c)
					break

func region_at(c: Vector2i) -> int:
	return cell_region.get(c,-1)

func usable(id: int) -> bool:
	return id >= 0 and id < regions.size() and not regions[id].conflict and regions[id].cells.size() >= MIN_CELLS and not regions[id].entries.is_empty()

func route(from: Vector2i,to: Vector2i) -> Array[Vector2i]:
	var key := Vector4i(from.x,from.y,to.x,to.y)
	if route_cache.has(key):
		return route_cache[key].duplicate()
	var result := search_route(from,to)
	if route_cache.size() >= 512:
		route_cache.erase(route_cache.keys()[0])
	route_cache[key] = result.duplicate()
	if not result.is_empty() and not model.wet_cells.has(from):
		var reverse:=result.duplicate()
		reverse.reverse()
		route_cache[Vector4i(to.x,to.y,from.x,from.y)]=reverse
		if route_cache.size()>512:route_cache.erase(route_cache.keys()[0])
	return result

func search_route(from: Vector2i,to: Vector2i) -> Array[Vector2i]:
	route_searches += 1
	var id := region_at(from)
	if id < 0 or id != region_at(to) or model.wet_cells.has(to):
		return []
	if from == to:
		return [from]
	var queue: Array[Vector2i] = [from]
	var previous := {from:from}
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		for n in neighbors(c):
			if region_at(n) != id or previous.has(n) or model.wet_cells.has(n):
				continue
			previous[n] = c
			if n == to:
				var result: Array[Vector2i] = [to]
				while result[-1] != from:
					result.append(previous[result[-1]])
				result.reverse()
				return result
			queue.append(n)
	return []
