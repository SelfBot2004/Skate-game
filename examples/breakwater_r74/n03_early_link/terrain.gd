extends "res://examples/breakwater_r74/n03_arm_reaches/terrain.gd"
## The 31–39 north pilot and the adjacent 41.5–107 arm use the same
## carriageway alignment. Reconstruct the one early chain under one macro cut.
func _init() -> void:
	super._init()
	n03_spans[0] = Vector2(31, 107)
