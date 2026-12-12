extends RefCounted
## One transient state machine per individual. Save stable RNG state, not stale paths.
const THRESHOLDS := {"food":58.0,"water":55.0,"rest":50.0}
var personality: String
var speed: float
var social_chance: float
var rng := RandomNumberGenerator.new()
var state := "idle"
var intent := ""
var resource: Variant = null
var waypoints: Array[Vector3] = []
var goal := Vector3.ZERO
var reconsider := 0.0
var remaining := 0.0
var social_cooldown := 0.0
var enrichment_cooldown:=0.0
var companion := -1
var activity := "" # transient natural behavior; no save migration needed

func _init(index := 0):
	personality = "好奇" if index % 2 == 0 else "親群"
	speed = 1.28 if index % 2 == 0 else 1.13
	social_chance = 0.28 if index % 2 == 0 else 0.68
	rng.seed = 314159+index*271

func need_priority(kind: String, value: float) -> float:
	return 100.0-value + (4.0 if kind == "water" else 0.0)

func choose_need(values: Dictionary, available: Dictionary) -> String:
	var best := ""
	var priority := -1.0
	for kind in ["water","food","rest"]:
		var value: float = values[kind]
		if available.get(kind,false) and value < THRESHOLDS[kind]:
			var score := need_priority(kind,value)
			if score > priority:
				priority = score
				best = kind
	return best

func leisure(has_companion: bool) -> String:
	if has_companion and social_cooldown <= 0 and rng.randf() < social_chance:
		return "social"
	return "explore" if rng.randf() < 0.78 else "idle"

func reset():
	state = "idle"
	intent = ""
	resource = null
	waypoints.clear()
	remaining = 0.0
	reconsider = 0.0
	companion = -1
	activity = ""
