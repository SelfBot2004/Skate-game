extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## Physically cap both ends of each generated road ribbon without adding any floor.
## Specs are validated atomically before emitting a single body.
const GROUP := "road_batch_terminal_guard"

func _install() -> void:
	if closed_ready or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var terrain := get_parent().get_node_or_null("R74Terrain")
	if terrain == null or not terrain.has_method("batch_surface_y"):
		return
	var spans: Array = terrain.road_rows
	if spans.is_empty():
		return
	var specs: Array[Dictionary] = []
	for span: Dictionary in spans:
		var id: String = span.id
		var begin: float = span.start_m
		var end: float = span.end_m
		if id.is_empty() or end - begin < 2.0:
			push_error("Invalid closed road span: " + id)
			return
		for side: float in [-1., 1.]:
			var terminal: float = begin if side < 0. else end
			var start_text := "StartHold" if side < 0. else "EndHold"
			var spec := _cap_spec(terrain, span, terminal, side, id + start_text)
			if spec.is_empty():
				push_error("No safe native batch cap at " + id + start_text)
				return
			for prior: Dictionary in specs:
				if not Geometry2D.intersect_polygons(prior.footprint, spec.footprint).is_empty():
					push_error("Batch caps overlap: " + prior.id + " and " + spec.id)
					return
			specs.append(spec)
	_material(_metal, Color("#435354"), .51, .71)
	_material(_zinc, Color("#96a4a7"), .61, .59)
	_material(_warning, Color("#cd9c4f"), .06, .73)
	_material(_dark, Color("#303b3c"), .21, .65)
	native_prefix = "road_batch"
	for spec: Dictionary in specs:
		route = spec.road
		_network_panel(spec)
	closed_ready = installed.size() == 2 * spans.size()

func _cap_spec(terrain: Node, span: Dictionary, terminal: float, side: float, id: String) -> Dictionary:
	var span_id: String = span.id
	var hard_c: Vector3 = terrain.batch_center_at(span_id, terminal)
	var hard_xz := Vector2(hard_c.x, hard_c.z)
	var hard_axis: Vector2 = terrain.batch_right_at(span_id, terminal)
	# Extra centimetres on each side close the feather too, not just the vehicle lane.
	var left: float = float(span.right_cut_m) + .05
	var right_extent: float = float(span.left_cut_m) + .05
	if not hard_c.is_finite() or absf(hard_axis.length() - 1.) > .005 or minf(left, right_extent) < 1.0:
		return {}
	for inset: float in [.16, .2, .25, .32, .4, .5, .65, .8]:
		var station := terminal - side * inset
		var road_c: Vector3 = terrain.batch_center_at(span_id, station)
		var axis: Vector2 = terrain.batch_right_at(span_id, station)
		var xz := Vector2(road_c.x, road_c.z)
		var along := Vector2(axis.y, -axis.x)
		if not road_c.is_finite() or absf(axis.length() - 1.) > .005:
			return {}
		var low := INF
		var high := -INF
		var terminal_clearance := INF
		for i in 33:
			var u := lerpf(-left, right_extent, float(i) / 32.)
			var clearance := (hard_xz + hard_axis * u - xz - axis * u).dot(along) * side - DEPTH * .5
			terminal_clearance = minf(terminal_clearance, clearance)
			for s_delta: float in [-DEPTH * .5, 0., DEPTH * .5]:
				var y: float = terrain.batch_surface_y(span_id, station + s_delta, u)
				low = minf(low, y)
				high = maxf(high, y)
		if terminal_clearance < .018:
			continue
		if not is_finite(low) or not is_finite(high) or high - low > .49:
			continue # Do not place a floating or buried ineffective panel on a steep tie-in.
		var mid := xz + axis * ((right_extent - left) * .5)
		var half := (left + right_extent) * .5
		var front := along * DEPTH * .5
		var footprint := PackedVector2Array([mid - axis * half - front, mid + axis * half - front, mid + axis * half + front, mid - axis * half + front])
		return {"id": id, "span_id": span_id, "road": span.road, "xz": mid, "station": station, "axis": axis, "bottom": low - .14, "terminal": terminal, "outward": side, "inset_m": inset, "terminal_clearance": terminal_clearance, "footprint": footprint, "width": half * 2., "lateral_shift": (right_extent - left) * .5}
	return {}
