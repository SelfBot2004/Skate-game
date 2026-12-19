extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Separate opt-in closure across each portal, not a licence to remove any
## inherited barrier. The guard locations come from the accepted pad and verify
## native supporting ground prior to building any physical closure.
const PORTAL_IDS := ["north", "south", "east"]
@export var active_portal_ids: PackedStringArray = PackedStringArray(PORTAL_IDS)
const GUARD_GROUP := "j19_pad_terminal_guard"

func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	_install.call_deferred()

func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var pad := get_parent().get_node_or_null("R74Terrain") as Node3D
	if pad == null or pad.get("j19_ready") != true:
		return
	var portals: Variant = pad.get("j19_portals")
	if not portals is Dictionary:
		return
	var ring: PackedVector2Array = pad.get("j19_formation_xz")
	if ring.size() < 3:
		return
	var portals_to_close := active_portal_ids
	if active_portal_ids.size() < PORTAL_IDS.size() and (pad.get("east_join_accepted") != true or pad.get("e05_west_installed") != true):
		portals_to_close = PackedStringArray(PORTAL_IDS)
	var specs: Array[Dictionary] = []
	var space := get_world_3d().direct_space_state
	for key: String in portals_to_close:
		if key not in PORTAL_IDS: return
		var spec := _portal_spec(key, portals.get(key, {}), ring, space)
		if spec.is_empty():
			push_error("J19 pad cap did not verify a full supported portal: " + key)
			return
		specs.append(spec)
	_material(_metal, Color("#435354"), .51, .71)
	_material(_zinc, Color("#96a4a7"), .61, .59)
	_material(_warning, Color("#cd9c4f"), .06, .73)
	_material(_dark, Color("#303b3c"), .21, .65)
	route = "J19"
	native_prefix = "j19_pad"
	for spec: Dictionary in specs:
		_network_panel(spec)
	closed_ready = not portals_to_close.is_empty() and installed.size() == portals_to_close.size()

func _portal_spec(key: String, record: Dictionary, ring: PackedVector2Array, space: PhysicsDirectSpaceState3D) -> Dictionary:
	var raw_xz: Array = record.get("preview_xz", [])
	var raw_inward: Array = record.get("inward_xz", [])
	var raw_axis: Array = record.get("native_right_xz", record.get("right_xz", []))
	if min(min(raw_xz.size(), raw_inward.size()), raw_axis.size()) != 2:
		return {}
	var terminal := Vector2(raw_xz[0], raw_xz[1])
	var inward := Vector2(raw_inward[0], raw_inward[1]).normalized()
	var axis := Vector2(raw_axis[0], raw_axis[1]).normalized()
	if not terminal.is_finite() or absf(inward.dot(axis)) > .005 or not is_equal_approx(inward.length(), 1.) or not is_equal_approx(axis.length(), 1.):
		return {}
	for inset: float in [.16, .24, .34, .42, .54, .66, .80]:
		var center := terminal + inward * inset
		if not Geometry2D.is_point_in_polygon(center, ring):
			continue
		var low_u := -INF
		var high_u := INF
		for i in ring.size():
			var p: Variant = Geometry2D.segment_intersects_segment(center - axis * 18., center + axis * 18., ring[i], ring[(i + 1) % ring.size()])
			if not p is Vector2:
				continue
			var u: float = (p - center).dot(axis)
			if u < 0.: low_u = maxf(low_u, u - .05)
			else: high_u = minf(high_u, u + .05)
		if not is_finite(low_u) or not is_finite(high_u) or low_u > -3.50 or high_u < 3.50 or high_u - low_u > 15.:
			continue
		var min_y := INF
		var max_y := -INF
		var probes := 0
		for i in 25:
			var lateral := lerpf(low_u, high_u, float(i) / 24.)
			for depth: float in [-DEPTH * .5, 0., DEPTH * .5]:
				var point := center + inward * depth + axis * lateral
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(point.x, 7., point.y), Vector3(point.x, -2., point.y), 1))
				if hit.is_empty():
					continue
				min_y = minf(min_y, hit.position.y)
				max_y = maxf(max_y, hit.position.y)
				probes += 1
		if probes != 75 or not is_finite(min_y) or max_y - min_y > .49:
			continue
		center += axis * ((low_u + high_u) * .5)
		var front := inward * DEPTH * .5
		var w := high_u - low_u
		var half := axis * w * .5
		return {"id": "J19" + key.capitalize() + "PadHold", "portal": key, "terminal_xz": terminal, "axis": axis, "inward": inward, "xz": center, "bottom": min_y - .14, "width": w, "footprint": PackedVector2Array([center - half - front, center + half - front, center + half + front, center - half + front]), "inset_m": inset, "support_probes": probes}
	return {}
