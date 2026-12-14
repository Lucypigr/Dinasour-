extends "res://tests/aviary_suite.gd"
func _initialize():
 species_subset=S.PHASE244.slice(8)
 call_deferred("run")
