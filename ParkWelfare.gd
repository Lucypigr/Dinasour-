extends RefCounted
## Simulation values are gameplay tuning, not real-world care standards.
const MIN_AREA_PER_ANIMAL := 32.0
var facility_sizes:Dictionary={}
const WATER_COST := 24
const REST_COST := 20
const DEFAULT := {"water":88.0,"energy":90.0,"health":100.0,"stress":8.0}
var individuals: Array[Dictionary] = []
var facilities: Dictionary = {}

func _init(count := 2):
	for i in count:
		individuals.append(DEFAULT.duplicate())

func spatial(area: float,count: int) -> float:
	return clampf(area / (maxi(count,1)*MIN_AREA_PER_ANIMAL)*100.0,0.0,100.0)

func social(count: int) -> float:
	return 100.0 if count >= 2 else 35.0

func advance(i: int, dt: float, hunger: float, space: float, company: float, drinking: bool, resting: bool, socializing := false, cleanliness := 100.0, biome_fit := 100.0,adaptation:=.5,care_modifier:=0.0,water_rate:=1.0,energy_rate:=1.0,climate_damage:=0.0):
	var a := individuals[i]
	a.water = clampf(a.water + dt*(18.0 if drinking else -0.28*water_rate),0,100)
	a.energy = clampf(a.energy + dt*(12.0 if resting else -0.20*energy_rate),0,100)
	var stress_target := (100.0-minf(space,company))*0.65 + (100.0-minf(hunger,a.water))*0.25 - (12.0 if socializing else 0.0) + (100.0-cleanliness)*0.28 + (100.0-biome_fit)*lerpf(.24,.12,adaptation)+care_modifier
	a.stress = move_toward(a.stress,clampf(stress_target,0,100),dt*1.4)
	var danger := minf(hunger,minf(a.water,a.energy))
	if danger < 20.0 or a.stress > 80.0 or cleanliness < 25.0:
		a.health = maxf(0,a.health-dt*0.5)
	elif danger >= 60.0 and a.stress < 45.0:
		a.health = minf(100,a.health+dt*0.3)
	if climate_damage>0:a.health=maxf(0,a.health-dt*climate_damage)

func scores(i: int, hunger: float, space: float, company: float) -> Array[float]:
	var a := individuals[i]
	return [clampf(hunger,0,100),a.water,a.energy,a.health,100.0-a.stress,space,company]

func overall(values: Array[float]) -> float:
	var sum := 0.0
	for v in values:
		sum += v
	# Serious unmet needs must not be hidden by other high scores.
	return minf(sum/values.size(),float(values.min())+45.0)

func snapshot() -> Dictionary:
	return {"individuals":individuals.duplicate(true),"facilities":facilities.duplicate(),"facility_sizes":facility_sizes.duplicate()}

func restore(data: Variant):
	if not data is Dictionary:
		return
	var saved = data.get("individuals",[])
	if saved is Array and saved.size() == individuals.size():
		for i in individuals.size():
			if not saved[i] is Dictionary:
				continue
			for k in DEFAULT:
				var v = saved[i].get(k,DEFAULT[k])
				if (v is float or v is int) and is_finite(float(v)):
					individuals[i][k] = clampf(float(v),0,100)
	facilities.clear()
	facility_sizes.clear()
	var f = data.get("facilities",{})
	if f is Dictionary:
		for c in f:
			if c is Vector2i and f[c] in ["water","rest","food"]:
				facilities[c] = f[c]
				if data.get("facility_sizes",{}) is Dictionary and data.get("facility_sizes",{}).get(c)=="large": facility_sizes[c]="large"

func water_capacity(c:Vector2i)->float:
	return 200.0 if facility_sizes.get(c)=="large" else 100.0
