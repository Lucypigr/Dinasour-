extends RefCounted
## Grid coordinates are stable save IDs. A fence edge is (vertex x, z, axis).
const CELL := 2.0
const ORIGIN := Vector2(0.0, 1.2)
const MIN := -26
const MAX := 26
const PATH_PRICE := 4
const FENCE_PRICE := 6
const GATE_PRICE := 8
const LIMIT := 1024
const SIZES := [52,80,104]
var size_index := 0

func upper() -> int:
	return MIN+SIZES[size_index]

func object_limit() -> int:
	return [LIMIT,2560,4096][size_index]

func expand(index:int) -> bool:
	if index<=size_index or index>=SIZES.size():return false
	size_index=index
	return true
const MAX_STROKE := 64
const PROTECTED := [Rect2(-12.0, -4.0, 24.0, 9.2), Rect2(-18.0, -16.0, 36.0, 13.0)]
const CATALOG=preload("res://ParkBuildCatalog.gd")
var path_styles: Dictionary={}
var fence_styles: Dictionary={}
var path_themes: Dictionary={}
var fence_themes: Dictionary={}
var paths: Dictionary = {}
var entrance_cells:Dictionary={}
var fences: Dictionary = {}
var gates: Dictionary = {}
# Integer half-metre grid vertex heights, sparse and backward-compatible.
const HEIGHT_STEP := 0.5
const HEIGHT_LIMIT := 4
const SLOPE_LIMIT := 2
const CORNERS := [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]
var elevations: Dictionary = {}
var wet_cells:Dictionary={}

func level(v: Vector2i) -> int:
	return int(elevations.get(v,0))

func flat_cell(c: Vector2i) -> bool:
	for offset: Vector2i in CORNERS:
		if level(c+offset)!=0: return false
	return true

func vertex_protected(v: Vector2i) -> bool:
	if v.x<=MIN or v.x>=upper() or v.y<=MIN or v.y>=upper(): return true
	for offset: Vector2i in CORNERS:
		var c:=v-offset
		if paths.has(c) or protected_path(c): return true
		for e: Vector3i in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
			if fences.has(e): return true
	return false

func height_at(p: Vector3) -> float:
	if elevations.is_empty(): return 0.0
	var c:=cell(p)
	var origin:=vertex_world(c)
	var x:=(p.x-origin.x)/CELL
	var z:=(p.z-origin.z)/CELL
	var a:=float(level(c))
	var b:=float(level(c+Vector2i.RIGHT))
	var d:=float(level(c+Vector2i.DOWN))
	var e:=float(level(c+Vector2i.ONE))
	return HEIGHT_STEP*(a+(b-a)*x+(d-a)*z if x+z<=1.0 else e+(d-e)*(1.0-x)+(b-e)*(1.0-z))

func grounded(p: Vector3) -> Vector3:
	p.y=height_at(p)
	return p

func valid_slope(changes: Dictionary) -> bool:
	for v: Vector2i in changes:
		for x in range(-1,2):
			for z in range(-1,2):
				var n:=v+Vector2i(x,z)
				if absi(int(changes[v])-int(changes.get(n,level(n))))>SLOPE_LIMIT: return false
	return true

func apply_heights(changes: Dictionary) -> bool:
	if changes.is_empty() or not valid_slope(changes): return false
	for v: Vector2i in changes:
		if vertex_protected(v) or absi(int(changes[v]))>HEIGHT_LIMIT: return false
	for v: Vector2i in changes:
		if changes[v]==0: elevations.erase(v)
		else: elevations[v]=changes[v]
	return true


func vertex(p: Vector3) -> Vector2i:
	return Vector2i(roundi((p.x-ORIGIN.x)/CELL), roundi((p.z-ORIGIN.y)/CELL))

func cell(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x-ORIGIN.x)/CELL), floori((p.z-ORIGIN.y)/CELL))

func vertex_world(v: Vector2i) -> Vector3:
	return Vector3(v.x*CELL+ORIGIN.x, 0, v.y*CELL+ORIGIN.y)

func cell_world(v: Vector2i) -> Vector3:
	return vertex_world(v) + Vector3(CELL/2, 0, CELL/2)

func edge_center(e: Vector3i) -> Vector3:
	return vertex_world(Vector2i(e.x,e.y)) + (Vector3.RIGHT if e.z == 0 else Vector3.BACK) * CELL/2

func within_cell(c: Vector2i) -> bool:
	return c.x >= MIN and c.x < upper() and c.y >= MIN and c.y < upper()

func protected_path(c: Vector2i) -> bool:
	if entrance_cells.has(c):return true
	var p := vertex_world(c)
	var tile := Rect2(p.x,p.z,CELL,CELL)
	for r: Rect2 in PROTECTED:
		if tile.intersects(r):
			return true
	return false

func valid_edge(e: Vector3i) -> bool:
	if e.z not in [0,1]:
		return false
	var start := Vector2i(e.x,e.y)
	var finish := start + (Vector2i(1,0) if e.z == 0 else Vector2i(0,1))
	for p in [start,finish]:
		if p.x < MIN or p.y < MIN or p.x > upper() or p.y > upper():
			return false
	for c: Vector2i in adjacent_cells(e):
		if entrance_cells.has(c):return false
		if not flat_cell(c): return false
	var m := edge_center(e)
	var footprint := Rect2(m.x-1.0,m.z-0.09,2.0,0.18) if e.z == 0 else Rect2(m.x-0.09,m.z-1.0,0.18,2.0)
	for r: Rect2 in PROTECTED:
		if footprint.intersects(r):
			return false
	return true

func adjacent_cells(e: Vector3i) -> Array[Vector2i]:
	var a := Vector2i(e.x,e.y)
	return [a, a-Vector2i(0,1) if e.z == 0 else a-Vector2i(1,0)]

func route(a: Vector2i,b: Vector2i) -> Array[Vector2i]:
	var result: Array[Vector2i] = [a]
	if absi(b.x-a.x)+absi(b.y-a.y) > MAX_STROKE:
		return []
	var current := a
	while current.x != b.x:
		current.x += signi(b.x-current.x)
		result.append(current)
	while current.y != b.y:
		current.y += signi(b.y-current.y)
		result.append(current)
	return result

func path_preview(a: Vector2i,b: Vector2i,style: String="legacy",theme: String="forest",replace:=false) -> Dictionary:
	var cells := route(a,b)
	var items: Array = []
	var valid := not cells.is_empty()
	for c in cells:
		if not within_cell(c) or protected_path(c) or not flat_cell(c):
			valid = false
		# Never create a new road connection through an existing fence.
		for e: Vector3i in [Vector3i(c.x,c.y,0), Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
			if fences.has(e):
				var pair := adjacent_cells(e)
				var other := pair[1] if pair[0] == c else pair[0]
				if paths.has(other) or cells.has(other):
					valid = false
		if paths.has(c)==replace and (not replace or path_styles.get(c,"legacy")!=style or path_themes.get(c,"forest")!=theme):
			items.append(c)
		elif replace and not paths.has(c): valid=false
	return styled("replace_path" if replace else "path",items,valid and (replace or paths.size()+items.size() <= object_limit()),style,theme,CATALOG.ROADS)

func fence_preview(a: Vector2i,b: Vector2i,style: String="legacy",theme: String="forest",replace:=false) -> Dictionary:
	var points := route(a,b)
	var items: Array = []
	var valid := points.size() >= 2
	for i in range(1,points.size()):
		var p := points[i-1]
		var q := points[i]
		var e := Vector3i(mini(p.x,q.x),mini(p.y,q.y),0 if p.y == q.y else 1)
		var pair := adjacent_cells(e)
		if not valid_edge(e) or (paths.has(pair[0]) and paths.has(pair[1])):
			valid = false
		if fences.has(e)==replace and (not replace or fence_styles.get(e,"legacy")!=style or fence_themes.get(e,"forest")!=theme):
			items.append(e)
		elif replace and not fences.has(e): valid=false
	return styled("replace_fence" if replace else "fence",items,valid and (replace or fences.size()+items.size() <= object_limit()),style,theme,CATALOG.FENCES)

func styled(kind:String,items:Array,valid:bool,style:String,theme:String,table:Dictionary)->Dictionary:
	var p:=result(kind,items,valid and table.has(style) and CATALOG.THEMES.has(theme),int(table.get(style,["",0])[1]))
	p.style=style
	p.theme=theme
	return p

func public_path(c:Vector2i)->bool:
	return entrance_cells.has(c) or (paths.has(c) and path_styles.get(c,"legacy")!="staff")

func security(e:Vector3i)->int:
	return CATALOG.FENCES[fence_styles.get(e,"legacy")][3]

func transparency(e:Vector3i)->float:
	return CATALOG.FENCES[fence_styles.get(e,"legacy")][4]

func result(kind: String,items: Array,valid: bool,unit_price: int) -> Dictionary:
	return {"kind":kind,"items":items,"valid":valid and not items.is_empty(),"price":items.size()*unit_price}

func gate_preview(p: Vector3) -> Dictionary:
	var removal := demolition_preview(p)
	if removal.kind != "remove_fence" or not removal.valid:
		return result("gate",[],false,GATE_PRICE)
	var e: Vector3i = removal.items[0]
	return result("gate",[e],not gates.has(e),GATE_PRICE)

func demolition_preview(p: Vector3) -> Dictionary:
	var c := cell(p)
	var nearest := Vector3i.ZERO
	var closest := 0.55
	var found := false
	# Choose the nearest side of the tapped tile (including boundary neighbors).
	for e: Vector3i in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y+1,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1)]:
		if not fences.has(e):
			continue
		var d := edge_center(e)-p
		var distance := absf(d.z) if e.z == 0 else absf(d.x)
		if distance < closest:
			closest = distance
			nearest = e
			found = true
	if found:
		return result("remove_fence",[nearest],true,0)
	if paths.has(c) and not entrance_cells.has(c):
		return result("remove_path",[c],true,0)
	return result("remove_path",[],false,0)

func commit(plan: Dictionary, cash: int) -> bool:
	if not plan.get("valid",false):
		return false
	var kind: String = plan.get("kind","")
	var items: Array = plan.get("items",[])
	if items.is_empty() or items.size() > MAX_STROKE+1:
		return false
	var style:String=plan.get("style","legacy")
	var theme:String=plan.get("theme","forest")
	var table:Dictionary=CATALOG.ROADS if kind.ends_with("path") else CATALOG.FENCES
	if not table.has(style) or not CATALOG.THEMES.has(theme): return false
	var unit:int=table[style][1] if kind in ["path","fence","replace_path","replace_fence"] else GATE_PRICE if kind=="gate" else 0
	if plan.get("price",-1) != items.size()*unit or cash < items.size()*unit:
		return false
	var unique := {}
	for item in items:
		if unique.has(item):
			return false
		unique[item] = true
	match kind:
		"path":
			if paths.size()+items.size() > object_limit():
				return false
			for c in items:
				if not c is Vector2i or paths.has(c) or not within_cell(c) or protected_path(c) or not flat_cell(c):
					return false
			for e: Vector3i in fences:
				var pair := adjacent_cells(e)
				if (paths.has(pair[0]) or unique.has(pair[0])) and (paths.has(pair[1]) or unique.has(pair[1])):
					return false
		"fence":
			if fences.size()+items.size() > object_limit():
				return false
			for e in items:
				if not e is Vector3i or fences.has(e) or not valid_edge(e):
					return false
				var pair := adjacent_cells(e)
				if paths.has(pair[0]) and paths.has(pair[1]):
					return false
		"replace_path","replace_fence":
			var existing:Dictionary=paths if kind=="replace_path" else fences
			for item in items:
				if not existing.has(item) or (kind=="replace_path" and entrance_cells.has(item)): return false
				if kind=="replace_path" and path_styles.get(item,"legacy")==style and path_themes.get(item,"forest")==theme: return false
				if kind=="replace_fence" and fence_styles.get(item,"legacy")==style and fence_themes.get(item,"forest")==theme: return false
		"gate":
			if items.size() != 1 or not fences.has(items[0]) or gates.has(items[0]):
				return false
		"remove_path":
			if items.size() != 1 or not paths.has(items[0]) or entrance_cells.has(items[0]):
				return false
		"remove_fence":
			if items.size() != 1 or not fences.has(items[0]):
				return false
		_: return false
	for item in items:
		match kind:
			"path","replace_path":
				paths[item] = true
				path_styles[item]=style
				path_themes[item]=theme
			"fence","replace_fence":
				fences[item] = true
				fence_styles[item]=style
				fence_themes[item]=theme
			"remove_path":
				paths.erase(item)
				path_styles.erase(item)
				path_themes.erase(item)
			"gate": gates[item] = true
			"remove_fence":
				fences.erase(item)
				fence_styles.erase(item)
				fence_themes.erase(item)
				gates.erase(item)
	return true

func snapshot() -> Dictionary:
	return {"size_index":size_index,"paths":paths.keys(),"fences":fences.keys(),"gates":gates.keys(),"elevations":elevations.duplicate(),"path_styles":path_styles.duplicate(),"fence_styles":fence_styles.duplicate(),"path_themes":path_themes.duplicate(),"fence_themes":fence_themes.duplicate()}

func restore(data: Variant):
	var protected_entry:=entrance_cells.duplicate()
	paths.clear()
	entrance_cells.clear()
	fences.clear()
	gates.clear()
	elevations.clear()
	path_styles.clear()
	fence_styles.clear()
	path_themes.clear()
	fence_themes.clear()
	if not data is Dictionary:
		entrance_cells=protected_entry
		return
	var saved_size:Variant=data.get("size_index",0)
	size_index=clampi(saved_size if saved_size is int else 0,0,SIZES.size()-1)
	var saved_paths = data.get("paths",[])
	var saved_fences = data.get("fences",[])
	if saved_paths is Array:
		for c in saved_paths:
			if paths.size() >= object_limit():
				break
			if c is Vector2i and within_cell(c) and not protected_path(c):
				paths[c] = true
	if saved_fences is Array:
		for e in saved_fences:
			if fences.size() >= object_limit():
				break
			if e is Vector3i and valid_edge(e):
				var pair := adjacent_cells(e)
				if not (paths.has(pair[0]) and paths.has(pair[1])):
					fences[e] = true

	var saved_gates = data.get("gates",[])
	if saved_gates is Array:
		for e in saved_gates:
			if fences.has(e):
				gates[e] = true

	var saved_heights: Variant=data.get("elevations",{})
	if saved_heights is Dictionary:
		var clean: Dictionary={}
		for v in saved_heights:
			if v is Vector2i and saved_heights[v] is int and absi(saved_heights[v])<=HEIGHT_LIMIT and saved_heights[v]!=0 and not vertex_protected(v):
				clean[v]=saved_heights[v]
		if valid_slope(clean): elevations=clean

	for pair in [["path_styles",path_styles,paths,CATALOG.ROADS],["fence_styles",fence_styles,fences,CATALOG.FENCES],["path_themes",path_themes,paths,CATALOG.THEMES],["fence_themes",fence_themes,fences,CATALOG.THEMES]]:
		var saved:Variant=data.get(pair[0],{})
		if saved is Dictionary:
			for k in saved:
				if pair[2].has(k) and pair[3].has(saved[k]): pair[1][k]=saved[k]

	entrance_cells=protected_entry
