extends "res://examples/breakwater_r74/arrival_pockets/arrival_pause_pockets.gd"

const SITES := [
	["B14ApproachSeat", "seat", Vector2(-141.8, 240.5)],
	["B14ApproachBin", "bin", Vector2(-141.8, 243.0)],
	["B14InformationBoard", "notice", Vector2(-141.8, 245.5)],
]
const FACE_WALK := -PI * .5
const NOTICE_BOUNDS := AABB(Vector3(-.5, 0., -.075), Vector3(1., 1.48, .15))

func fit() -> void:
	var walk := get_node_or_null("../W6B14Pavement")
	var caps := get_node_or_null("../RoadBatchHolds")
	if walk == null or caps == null or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		status = "wrong B14 path host or transform"
		return
	for i in 16:
		await get_tree().physics_frame
		if walk.installed and caps.closed_ready:
			break
	if not walk.installed or not caps.closed_ready or caps.installed.size() != 80:
		status = "closed B14 path not ready"
		return
	var basis := Basis(Vector3.UP, FACE_WALK)
	var pending: Array[Dictionary] = []
	for row: Array in SITES:
		var kind: String = row[1]
		var b := NOTICE_BOUNDS
		if kind != "notice":
			var original: Node3D = (SEAT if kind == "seat" else BIN).instantiate()
			b = model_bounds(original)
			var has_embedded_collision := not original.find_children("*", "CollisionObject3D", true, false).is_empty()
			original.free()
			if has_embedded_collision or not b.has_volume():
				status = "invalid source " + row[0]
				return
		var xy: Vector2 = row[2]
		var at := Vector3(xy.x, 0., xy.y)
		var lo := INF
		var hi := -INF
		# Include the seat/bin foundation perimeter. Only accept original macro.
		var edge := Vector2(.065, .07) if kind != "notice" else Vector2.ZERO
		for x: float in [b.position.x-edge.x, b.get_center().x, b.end.x+edge.x]:
			for z: float in [b.position.z-edge.y, b.get_center().z, b.end.z+edge.y]:
				var ground := floor_at(at + basis * Vector3(x, 0., z))
				if ground.is_empty():
					status = "no native mount at " + row[0]
					return
				lo = minf(lo, ground.position.y)
				hi = maxf(hi, ground.position.y)
		if hi-lo > .050:
			status = "uneven footing at " + row[0]
			return
		at.y = lo if kind == "notice" else hi+.015-b.position.y
		pending.append({"name":row[0], "host":"W6-B14", "type":kind, "mount":Transform3D(basis, at), "bounds":b, "terrain_lo":lo, "terrain_hi":hi})
	for p: Dictionary in pending:
		if p.type == "notice":
			place_notice(p)
		else:
			place(p)
	status = "installed"

func place_notice(p: Dictionary) -> void:
	var frame := StaticBody3D.new()
	frame.name = p.name
	frame.collision_mask = 0
	add_child(frame)
	frame.global_transform = p.mount
	for x: float in [-.35, .35]:
		notice_part(frame, "Tube", Vector3(x, .64, 0.), Vector3(.054, 1.28, .054), Color("#626865"))
	notice_part(frame, "Board", Vector3(0., 1.295, 0.), Vector3(.98, .37, .050), Color("#233835"))
	notice_part(frame, "EdgeStripe", Vector3(0., 1.148, .031), Vector3(.94, .014, .016), Color("#ccb572"), false)
	var letters := Label3D.new()
	letters.name = "BuildingIdentifier"
	letters.text = "FREIGHT OFFICE\nB14  •  W6"
	letters.font_size = 43
	letters.pixel_size = .0021
	letters.outline_size = 0
	letters.modulate = Color("#f1ebd6")
	letters.position = Vector3(0., 1.31, .026)
	frame.add_child(letters)
	p.body = frame
	p.reserve = frame.global_transform * NOTICE_BOUNDS
	installation.append(p)

func notice_part(owner_node: StaticBody3D, node_name: String, center: Vector3, dimensions: Vector3, color: Color, solid := true) -> void:
	var face := MeshInstance3D.new()
	face.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = .82
	mesh.material = material
	face.mesh = mesh
	face.position = center
	owner_node.add_child(face, true)
	if solid:
		var shape := BoxShape3D.new()
		shape.size = dimensions
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position = center
		owner_node.add_child(collision)
