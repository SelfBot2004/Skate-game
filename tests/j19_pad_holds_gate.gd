extends SceneTree
## Ground probes and all three stops in the actual opt-in native scene.
const KIT := preload("res://examples/breakwater_r74/j19_pad/J19PadHolds.tscn")
var errors: Array[String] = []
var checks := 0
var guard_rays := 0
var capsule_stops := 0
var ground_rays := 0
var cap_footprints := {}
var max_inboard_grade_pct := 0.

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, why: String) -> void:
	checks += 1
	if not ok: errors.append(why)

func p3(xz: Vector2, y: float) -> Vector3:
	return Vector3(xz.x, y, xz.y)

func shadow(scene: Node) -> Dictionary:
	var result := {}
	for co: CollisionShape3D in scene.find_children("*", "CollisionShape3D", true, false):
		if co.get_parent().is_in_group("j19_pad_terminal_guard"):
			continue
		if "Hold" not in String(co.get_parent().name) and "Stop" not in String(co.get_parent().name):
			continue
		result[str(scene.get_path_to(co))] = [co.global_transform, co.disabled, co.shape.get_class(), co.shape.get_debug_mesh().get_aabb()]
	return result

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("Pass J19 opt-in scene path")
		quit(2)
		return
	var pkg := load(args[0]) as PackedScene
	if pkg == null:
		quit(2)
		return
	var scene := pkg.instantiate()
	root.add_child(scene)
	for i in 4: await physics_frame
	var terrain := scene.get_node_or_null("R74Terrain")
	var prior := shadow(scene)
	var kit := scene.get_node_or_null("J19PadHolds")
	if kit == null:
		kit = KIT.instantiate()
		scene.add_child(kit)
	var mover := CharacterBody3D.new()
	mover.collision_layer = 0
	mover.collision_mask = 1
	mover.position.y = 20.
	var hitbox := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = .19
	capsule.height = .50
	hitbox.shape = capsule
	mover.add_child(hitbox)
	root.add_child(mover)
	for i in 5: await physics_frame
	check(terrain != null and terrain.get("j19_ready") == true, "exact J19 retained grade loaded")
	check(kit.closed_ready and kit.installed.size() == 3, "exact three physical J19 portal stops")
	check(not prior.is_empty() and prior == shadow(scene), "inherited physical closures unchanged")
	check(scene.find_children("MacroFormationCollision", "StaticBody3D", true, false).size() == 1, "exact single macro owner")
	var space := root.world_3d.direct_space_state
	for id: String in kit.installed:
		var spec: Dictionary = kit.installed[id]
		var body: StaticBody3D = spec.body
		var points: Array[Array] = []
		for xy: Vector2 in spec.footprint:
			points.append([xy.x, xy.y])
		cap_footprints[id] = {"xz_polygon": points, "inside_pad_m": spec.inset_m, "width_m": spec.width, "lowest_cap_m": spec.bottom}
		for ratio: float in [-.99, -.87, -.73, -.60, -.4, -.2, 0., .2, .4, .60, .73, .87, .99]:
			var x: float = ratio * spec.width * .5
			var p: Vector2 = spec.xz + spec.axis * x
			for dir: float in [-1., 1.]:
				for k: float in [.53, .94]:
					var d: Vector2 = spec.inward * dir * .35
					var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p3(p + d, spec.bottom + k), p3(p - d, spec.bottom + k), 1))
					var ok: bool = not hit.is_empty() and hit.collider == body
					check(ok, "%s exact ray at %.3f from %.0f (%.2f)" % [id, x, dir, k])
					guard_rays += int(ok)
				if absf(ratio) > .87:
					continue
				var floor_y := -INF
				for ax: float in [-.185, 0., .185]:
					for d: float in [.125, .18, .24, .30, .45, .6, .8, 1.05]:
						var q: Vector2 = p + spec.axis * ax + spec.inward * d * dir
						var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p3(q, 7.), p3(q, -2.), 1, [body.get_rid()]))
						if not h.is_empty(): floor_y = maxf(floor_y, h.position.y)
				var c := KinematicCollision3D.new()
				var t := Transform3D(Basis.IDENTITY, p3(p + spec.inward * dir * .96, floor_y + .265))
				var stop := is_finite(floor_y) and mover.test_move(t, p3(-spec.inward * dir * 1.92, 0.), c, .001)
				var kbody := c.get_collider() as Node if stop else null
				var ok := stop and kbody == body and c.get_travel().length() < .9
				check(ok, "%s swept %.3f from %.0f -> %s" % [id, x, dir, kbody.name if kbody else "none"])
				capsule_stops += int(ok)
		# Test inboard pavement against the J19 owner, not the uncut legacy macro.
		for u: float in [-3.25, -2.1, -1., 0., 1., 2.1, 3.25]:
			var previous_y := INF
			var previous_s := 0.
			for setback: float in [.93, 1.09, 1.25, 1.45, 1.65, 1.85, 2.1]:
				var p: Vector2 = spec.terminal_xz + spec.inward * setback + spec.axis * u
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(p3(p, 7.), p3(p, -2.), 1, [body.get_rid()]))
				var own: bool = not h.is_empty() and str(h.collider.get_parent().name) == "J19PadCarriageway"
				check(own, "%s exact J19 carriageway at %.2f, %.2f" % [id, setback, u])
				ground_rays += int(own)
				if own and is_finite(previous_y):
					var grade_pct := 100. * absf(h.position.y - previous_y) / (setback - previous_s)
					max_inboard_grade_pct = maxf(grade_pct, max_inboard_grade_pct)
					check(grade_pct <= 6.0, "%s discontinuous inboard grade %.4f%% at %.2f/%.2f" % [id, grade_pct, setback, u])
				previous_y = float(h.position.y) if own else INF
				previous_s = setback
	print("J19_PAD_HOLDS ", JSON.stringify({"checks": checks, "guards": kit.installed.size(), "exact_guard_rays": guard_rays, "swept_capsule_stops": capsule_stops, "exact_inboard_ground": ground_rays, "preserved_guard_shapes": prior.size(), "physical_cap_footprints": cap_footprints, "max_inboard_grade_pct": max_inboard_grade_pct, "errors": errors}))
	quit(int(not errors.is_empty()))
