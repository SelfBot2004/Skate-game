extends "res://examples/breakwater_r74/arrival_pockets/arrival_pause_pockets.gd"

const LAMP := preload("res://art/bd04/roadside/service_verges/street-lamp-01.glb")
const N05_SITES := [
	["CampusWestPauseSeat", "seat", 52.5, 9.35],
	["CampusVergeLamp", "lamp", 58.0, 8.55],
	["CampusEastPauseSeat", "seat", 64.0, 9.35],
	["CampusEastPauseBin", "bin", 66.8, 9.35],
]

func fit() -> void:
	var terrain := get_node_or_null("../R74Terrain")
	var caps := get_node_or_null("../R401CentralHolds")
	var service := get_node_or_null("../N05CampusFurniture")
	if terrain == null or caps == null or service == null or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		status = "wrong fixture, parent or transform"
		return
	for tick in 2:
		await get_tree().physics_frame
	for tick in 18:
		if caps.closed_ready and service.status == "installed":
			break
		await get_tree().physics_frame
	if not caps.closed_ready or caps.installed.size() != 2 or service.status != "installed" or not terrain.has_node("N05CampusCarriageway"):
		status = "closed campus baseline unavailable"
		return
	var pending: Array[Dictionary] = []
	for row: Array in N05_SITES:
		var kind: String = row[1]
		var station: float = row[2]
		var offset: float = row[3]
		var center: Vector3 = terrain.call("r401_central_center_at", station)
		var right: Vector2 = terrain.call("r401_central_right_at", station)
		var across := Vector3(right.x, 0., right.y).normalized()
		var along := Vector3(right.y, 0., -right.x).normalized()
		# Local +Z is the front of the seating model: face the footway.
		var basis := Basis(-along, Vector3.UP, -across)
		var point := center + across * offset
		var source: PackedScene = LAMP if kind == "lamp" else SEAT if kind == "seat" else BIN
		var probe: Node3D = source.instantiate()
		var bounds := model_bounds(probe)
		var embedded_collision := not probe.find_children("*", "CollisionObject3D", true, false).is_empty()
		probe.free()
		if not bounds.has_volume() or embedded_collision:
			status = "invalid source model " + row[0]
			return
		# Sample under the foundation, including beyond the model itself.
		var half_x := bounds.size.x * .5 + .065
		var half_z := bounds.size.z * .5 + .07
		if kind == "lamp":
			# Lamp cap overhang is included in clearance, not foundation.
			half_x = .20
			half_z = .20
		var lo := INF
		var hi := -INF
		for x: float in [-half_x, 0., half_x]:
			for z: float in [-half_z, 0., half_z]:
				var support := floor_at(point + basis * Vector3(bounds.get_center().x + x if kind != "lamp" else x, 0., bounds.get_center().z + z if kind != "lamp" else z))
				if support.is_empty():
					status = "native support declined " + row[0]
					return
				lo = minf(lo, support.position.y)
				hi = maxf(hi, support.position.y)
		if hi - lo > .062:
			status = "foundation grade declined " + row[0]
			return
		point.y = hi + .015 - bounds.position.y if kind != "lamp" else lo - bounds.position.y
		pending.append({"name": row[0], "host": "N05", "type": kind, "station": station, "offset": offset,
			"bounds": bounds, "mount": Transform3D(basis, point), "terrain_lo": lo, "terrain_hi": hi})
	for prop: Dictionary in pending:
		if prop.type == "lamp":
			place_lamp(prop)
		else:
			place(prop)
	status = "installed"

func place_lamp(p: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.name = p.name
	body.collision_mask = 0
	add_child(body)
	body.global_transform = p.mount
	var model := LAMP.instantiate()
	body.add_child(model)
	var column := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = .16
	shape.height = 3.75
	column.shape = shape
	column.position.y = p.bounds.position.y + shape.height * .5
	body.add_child(column)
	p.body = body
	var pole_bounds := AABB(Vector3(-.16, p.bounds.position.y, -.16), Vector3(.32, shape.height, .32))
	p.reserve = body.global_transform * (p.bounds as AABB).merge(pole_bounds)
	installation.append(p)
