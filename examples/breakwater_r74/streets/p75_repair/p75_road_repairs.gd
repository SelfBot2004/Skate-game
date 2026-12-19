extends Node3D
## Material-only saw-cut and patch work at exact chainage, no surface overlay.
const WEST := preload("res://examples/breakwater_r74/streets/p75_repair/P75WestAsphaltRepairs.tres")
const EAST := preload("res://examples/breakwater_r74/streets/p75_repair/P75EastAsphaltRepairs.tres")
var applied := false

func _ready() -> void:
	call_deferred("_apply")

func _apply() -> void:
	var terrain := get_node_or_null("../R74Terrain")
	if terrain == null or terrain.get("p75_road_installed") != true:
		return
	var west := terrain.get_node_or_null("P75RoadWestCarriageway") as MeshInstance3D
	var east := terrain.get_node_or_null("P75RoadEastCarriageway") as MeshInstance3D
	if west == null or east == null:
		return
	west.material_override = WEST
	east.material_override = EAST
	applied = true
