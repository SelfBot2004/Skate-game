extends "res://examples/breakwater_r74/east_walk/east_walk_terrain.gd"

func _walk_specs() -> Dictionary:
	return {
		"W310WorkshopSide": ["W3-10",74.75,84.75,2.5],
		"W310TransitShedWest": ["W3-10",107.75,113.25,2.5],
		"W310TransitShedEast": ["W3-10",124.,133.75,2.5],
	}

# The flat crossfall needs no mesh edge exactly on the centre of this diagonal axis.
# Move only that internal triangulation edge; neither surface grade nor width changes.
func _walk_centre_mesh_knot() -> float:
	return .07
