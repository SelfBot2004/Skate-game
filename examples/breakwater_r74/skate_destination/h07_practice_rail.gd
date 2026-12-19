extends Node3D
## Positions the original Tevy rail, unchanged, on native H07 macro terrain.
## The imported asset is visual only; physical shapes and grind line are local.
const RAIL_VISUAL := preload("res://art/bd04/skate_assets/flat_rail/rail-lod1.glb")
const DECK_HALF := 2.0
const MAX_FOUNDATION_VARIATION := .026
const FLOOR_EMBED := .004
const TOP_M := .504
const INNER_END_M := 1.46
const EXPECTED_XZ := Vector2(-191.0,273.0)
var installed := false
var ground_variation_m := INF
var top_body: StaticBody3D

func _ready() -> void:
	install.call_deferred()

func install() -> void:
	if installed:
		return
	var ancestor := get_parent()
	var terrain: Node
	while ancestor != null and terrain == null:
		terrain=ancestor.get_node_or_null("R74Terrain")
		ancestor=ancestor.get_parent()
	if terrain == null or terrain.get("generated") != true:
		return
	if Vector2(global_position.x,global_position.z).distance_to(EXPECTED_XZ) > .001 or not global_basis.is_equal_approx(Basis.IDENTITY):
		return
	for _i in 2:
		await get_tree().physics_frame
	var low := INF
	var high := -INF
	var floor_id := RID()
	var state := get_world_3d().direct_space_state
	for x: float in [-1.975,-.9875,0.,.9875,1.975]:
		for z: float in [-1.975,-.9875,0.,.9875,1.975]:
			var at := global_position+Vector3(x,0,z)
			var hit := state.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*12,at-Vector3.UP*6,1))
			if hit.is_empty() or hit.collider != terrain.get_node_or_null("MacroFormationCollision") or hit.normal.y < .98:
				return
			if not floor_id.is_valid(): floor_id=hit.rid
			if floor_id != hit.rid: return
			low = minf(low,hit.position.y)
			high = maxf(high,hit.position.y)
	ground_variation_m = high-low
	if ground_variation_m > MAX_FOUNDATION_VARIATION:
		return
	global_position.y = low-FLOOR_EMBED
	var visual := RAIL_VISUAL.instantiate()
	visual.name = "TevyCompatibleLOD1"
	add_child(visual)
	# Visual base is 4 m square, 0–0.100 m high. Set its collision
	# top to the authored geometry, never use the low-poly render mesh.
	_box("PracticeRailFooting",Vector3(0,.050,0),Vector3(4,.100,4),1)
	for z: float in [-1.6,0.,1.6]:
		var height := .293 if absf(z)>.2 else .430
		_box("PracticeRailFoot",Vector3(0,.096+height*.5,z),Vector3(.065,height,.068),1)
	top_body = _box("PracticeRailTop",Vector3(0,.474,0),Vector3(.058,.060,3.00),17)
	top_body.add_to_group("grind_rail")
	installed = true

func rail_line() -> Dictionary:
	if not installed:
		return {}
	return {"start":to_global(Vector3(0,TOP_M,-INNER_END_M)),
			"end":to_global(Vector3(0,TOP_M,INNER_END_M)), "body":top_body}

func _box(label: String,at: Vector3,dimensions: Vector3,layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name=label
	body.position=at
	body.collision_mask=0
	body.collision_layer=layer
	var shape := BoxShape3D.new()
	shape.size=dimensions
	var leaf := CollisionShape3D.new()
	leaf.shape=shape
	body.add_child(leaf)
	add_child(body,true)
	return body
