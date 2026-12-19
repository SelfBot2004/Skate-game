extends "res://examples/breakwater_r74/streets/service_verges/service_verge_furniture.gd"
## Disconnected campus access remains capped. Ground checks precede all mounts.
const SITES := [
	["CampusOuterInspectionCover", 52., 6.80, "cover", "A015"],
	["CampusPedestrianLitterBin", 55.5, 6.72, "bin", "A141"],
	["CampusMaintenanceCover", 57.5, -6.78, "cover", "A015"],
	["CampusOuterVergeChannel", 61., 6.92, "channel", "A013"],
	["CampusInnerVergeChannel", 64., -7.10, "channel", "A013"],
]

func fit() -> void:
	var road := get_parent().get_node_or_null("R74Terrain")
	if road == null or not road.has_node("N05CampusCarriageway") or not bool(road.get("r401_central_installed")):
		status = "wrong native fixture"
		return
	for i in 4: await get_tree().physics_frame
	var checked: Array[Dictionary] = []
	for row: Array in SITES:
		var s := float(row[1])
		var offset := float(row[2])
		var right: Vector2 = road.call("r401_central_right_at", s)
		var center: Vector3 = road.call("r401_central_center_at", s)
		var outboard := Vector3(right.x, 0, right.y)
		var along := Vector3(right.y, 0, -right.x)
		var part := _site(center + outboard * offset, along, str(row[3]), s, offset)
		if part.is_empty():
			status = "mount rejected: " + str(row[0])
			return
		part.id = row[0]
		part.key = row[4]
		checked.append(part)
	for part: Dictionary in checked:
		_install(part)
	status = "installed"
