extends "res://examples/breakwater_r74/terrain/n03_perimeter_terrain.gd"
## Independently closed upper reaches use the original 7.30 m dual-kerb
## and footway section. Unmodified road supports remain with their old owners.
func _init() -> void:
	n03_spans[0] = Vector2(41.5, 107)
	n03_spans[4] = Vector2(425.25, 496)
