extends "res://examples/breakwater_r74/garden_art/courtyard_equipment.gd"
## Select one mesh grouping; no geometry, material or texture duplication.
var part: StringName

func _bench() -> void:
	if part == &"Bench": super._bench()

func _planter() -> void:
	if part == &"Planter": super._planter()

func _bin() -> void:
	if part == &"Bin": super._bin()
