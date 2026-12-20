extends Node3D
## Opt-in visual Y08 calibration-service stock. Installation is atomic and deliberately
## never adds physics objects or alters traffic, rider contact or route gates.
const Layout := preload("res://examples/breakwater_r74/custom_y08/PLACEMENT.json")
const PLAN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
var installed := false
var reason := ""
var witness := {}

func _ready() -> void:
	install.call_deferred()

func rect(v: Array) -> Rect2:
	return Rect2(v[0], v[1], v[2]-v[0], v[3]-v[1])

func floor_at(at: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(at+Vector3.UP*6., at-Vector3.UP*4., 1))

func install() -> void:
	if installed:
		return
	var terrain := get_node_or_null("../R74Terrain")
	if not global_transform.is_equal_approx(Transform3D.IDENTITY) or terrain == null or terrain.get("weighbridge_installed") != true:
		reason = "expected identity mount and native weigh frontage"
		return
	var holds := get_node_or_null("../Y08ClosedYardHolds")
	if holds == null or holds.get("ready_held") != true:
		reason = "four physical Y08 holds required"
		return
	for i in range(4):
		await get_tree().physics_frame
	if installed:
		return
	var cfg: Dictionary = Layout.data
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not plan is Dictionary:
		reason = "missing yard register"
		return
	var yards: Dictionary = {}
	for entry: Dictionary in plan["items"]:
		if entry.id in cfg.required_yards and entry.bounds == cfg.required_yards[entry.id]:
			yards[entry.id] = rect(entry.bounds)
	if yards.size() != cfg.required_yards.size():
		reason = "surveyed yard changed"
		return
	var ready_rows: Array[Dictionary] = []
	for row: Dictionary in cfg.placements:
		var spec: Dictionary = cfg.types[row.type]
		var model := load(spec.asset) as PackedScene
		var qty := int(row.count)
		var at := Vector3(row.xz[0], 0., row.xz[1])
		if model == null or qty < 1 or qty > 3 or (qty > 1 and spec.stack_pitch <= 0.):
			reason = "invalid pinned asset or quantity: "+row.id
			return
		var floor_hit := floor_at(at)
		if floor_hit.is_empty() or str(floor_hit.collider.get_parent().name) != "Y08WeighHardstand" or floor_hit.collider.get_parent().get_parent() != terrain or floor_hit.normal.y < .99:
			reason = "missing unobstructed native support: "+row.id
			return
		var yaw := Basis(Vector3.UP, deg_to_rad(float(row.yaw_deg)))
		var rest := Transform3D(Basis(Quaternion(Vector3.UP, floor_hit.normal))*yaw, floor_hit.position)
		var dims := Vector3(spec.size_xyz[0], spec.size_xyz[1], spec.size_xyz[2])
		var limits := Rect2(Vector2(at.x, at.z), Vector2.ZERO)
		var support_error := 0.
		for x: float in [-.5, 0., .5]:
			for z: float in [-.5, 0., .5]:
				var sample := rest * Vector3(x*dims.x, 0., z*dims.z)
				limits = limits.expand(Vector2(sample.x, sample.z))
				var hit := floor_at(sample)
				if hit.is_empty() or hit.collider != floor_hit.collider:
					reason = "different native support owner: "+row.id
					return
				support_error = maxf(support_error, absf(hit.position.y-sample.y))
		if support_error > .025 or not (yards[row.host] as Rect2).grow(-.35).encloses(limits):
			reason = "unsupported or outside surveyed inset: "+row.id
			return
		for clear: Array in cfg.kept_unoccupied[row.host]:
			if limits.grow(.25).intersects(rect(clear)):
				reason = "keep-clear strip obstructed: "+row.id
				return
		for other: Dictionary in ready_rows:
			if limits.grow(.30).intersects(other.limits):
				reason = "overlapping freight groups: "+row.id
				return
		ready_rows.append({"row":row, "spec":spec, "tr":rest, "limits":limits, "model":model, "error":support_error})
	for p in ready_rows:
		var group := Node3D.new()
		group.name = p.row.id
		group.set_meta("yard", p.row.host)
		group.set_meta("operation", p.row.purpose)
		group.set_meta("asset_register", p.spec.register)
		add_child(group)
		group.global_transform = p.tr
		var correction: Array = p.spec.origin_correction
		for i in int(p.row.count):
			var model: Node3D = p.model.instantiate()
			model.position = Vector3(-correction[0], -correction[1]+i*float(p.spec.stack_pitch), -correction[2])
			group.add_child(model)
		witness[p.row.id] = {"support_error_mm": p.error*1000., "model_instances": p.row.count}
	installed = true
