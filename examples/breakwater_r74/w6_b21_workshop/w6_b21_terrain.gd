extends "res://examples/breakwater_r74/east_walk/east_walk_terrain.gd"

func _walk_specs() -> Dictionary:
	return {
		"B21WorkshopWest": ["W6-B21",48.75,90.,2.],
		"B21WorkshopMiddle": ["W6-B21",24.,40.75,2.],
		"B21WorkshopFrontage": ["W6-B21",7.50,16.75,2.],
	}
