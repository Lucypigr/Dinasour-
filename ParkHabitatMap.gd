extends RefCounted
## Flood-fill only after topology changes. Closed gates remain animal barriers.
const DIRECTIONS := [Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT,Vector2i.UP]
const MIN_CELLS := 4
var model: RefCounted
var regions: Array[Dictionary] = []
var cell_region := {}
var route_cache := {}
var route_searches := 0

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
	regions.clear()
	cell_region.clear()
	if model.fences.is_empty():
		return
	var visited := {}
	for x in range(model.MIN,model.MAX):
		for z in range(model.MIN,model.MAX):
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
				if model.protected_path(c) or model.paths.has(c):
					conflict = true
				for d: Vector2i in DIRECTIONS:
					var n := c+d
					if model.fences.has(edge(c,n)):
						continue
					if not model.within_cell(n):
						open = true
					elif not visited.has(n):
						visited[n] = true
						queue.append(n)
			if open:
				continue
			var id := regions.size()
			regions.append({"cells":queue,"area":queue.size()*model.CELL*model.CELL,"conflict":conflict,"entries":[],"border":[]})
			for c in queue:
				cell_region[c] = id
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
	if route_cache.size() >= 128:
		route_cache.clear()
	route_cache[key] = result.duplicate()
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
