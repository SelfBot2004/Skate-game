extends SceneTree
## Integration invariant: local replacement faces are byte-for-byte
## the same as the proven standalone sectors, under one macro owner.
const Combined := preload("res://examples/breakwater_r74/BreakwaterR74ClosedSectorsQA.tscn")
const Walk := preload("res://examples/breakwater_r74/BreakwaterR74K316NorthQAPreview.tscn")
const Yard := preload("res://examples/breakwater_r74/va_y04/Y04ClosedServiceApproach.tscn")
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors.append(what)

func faces(t: Node, id: String) -> PackedVector3Array:
	var b := t.get_node_or_null(id) as StaticBody3D
	if b == null:
		return PackedVector3Array()
	for c in b.get_children():
		if c is CollisionShape3D and c.shape is ConcavePolygonShape3D:
			return c.shape.get_faces()
	return PackedVector3Array()

func _run() -> void:
	var walk := Walk.instantiate()
	var yard := Yard.instantiate()
	var combined := Combined.instantiate()
	var walk_w := SubViewport.new()
	var yard_w := SubViewport.new()
	walk_w.own_world_3d = true
	yard_w.own_world_3d = true
	walk_w.render_target_update_mode = SubViewport.UPDATE_DISABLED
	yard_w.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(walk_w)
	root.add_child(yard_w)
	walk_w.add_child(walk)
	yard_w.add_child(yard)
	root.add_child(combined)
	await physics_frame
	await physics_frame
	var t := combined.get_node("R74Terrain")
	var yt := yard.get_node("Y04Terrain")
	check(t.survey_ok and t.k316_generated and t.generated and t.tie_generated, "all inherited/cut generation switches")
	check(t.get_node_or_null("MacroFormation") != null and combined.find_children("MacroFormation", "", true, false).size() == 1, "one deterministic macro mesh")
	check(combined.find_children("MacroFormationCollision", "StaticBody3D", true, false).size() == 1, "one deterministic macro collider")
	check(float(t.stats.k316_length_m) == 49.5, "inherited extended K3-16 geometry")
	var counts: Dictionary = {}
	for key in ["K316Path", "K316Approach", "K316Feather"]:
		var a := faces(combined, "StageK316/" + key + "/Collision")
		var b := faces(walk, "StageK316/" + key + "/Collision")
		counts[key] = a.size()/3
		check(not a.is_empty() and a == b, "exact walk faces: " + key)
	for key in ["WorkshopApronSurface", "VA_Y04HeldApproachSurface"]:
		var a := faces(t, key)
		var b := faces(yt, key)
		counts[key] = a.size()/3
		check(not a.is_empty() and a == b, "exact workshop faces: " + key)
	var d := combined.get_node("WorkshopDressing")
	check(d.installed and d.get_node_or_null("LockedServiceGate/LockedGateLeaf00") is StaticBody3D, "existing workshop lock reused")
	print(JSON.stringify({"checks": checks, "errors": errors, "triangles": counts}))
	quit(0 if errors.is_empty() else 1)
