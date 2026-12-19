extends Node3D
## Off the closed bowl's east fence, outside the bowl and the future N08 cut.
## Original Courtyard Equipment art (not a public rider entrance).
const ART := preload("res://examples/breakwater_r74/skate_destination/viewing_kit_part.gd")
const FENCE_WEST_X := -161.65
const N08_PLAN_WEST_LIMIT := -157.11
const MIN_THROUGH_CLEARANCE := 1.38
const POSITIONS := [
	{"kind": &"Bench", "xz": Vector2(-159.35,190.), "art_anchor": Vector3(-1.21,0,-.05),
	 "plan": Vector2(2.02,.722), "parts": [[Vector3(0,.240,.016),Vector3(1.96,.48,.58)], [Vector3(0,.762,-.22),Vector3(1.96,.61,.14)]]},
	{"kind": &"Planter", "xz": Vector2(-159.35,192.05), "art_anchor": Vector3(.59,0,-.12),
	 "plan": Vector2(1.36,.89), "parts": [[Vector3(0,.23,0),Vector3(1.36,.46,.89)]]},
	{"kind": &"Bin", "xz": Vector2(-159.35,188.10), "art_anchor": Vector3(1.85,0,.03),
	 "plan": Vector2(.60,.57), "parts": [[Vector3(0,.47,0),Vector3(.59,.94,.54)]]},
]
var placed := 0
var max_ground_variation_m := 0.

func _ready() -> void:
	install.call_deferred()

func install() -> void:
	if placed > 0 or not global_transform.is_equal_approx(Transform3D.IDENTITY):
		return
	var ancestor := get_parent()
	var terrain: Node
	while ancestor != null and terrain == null:
		terrain=ancestor.get_node_or_null("R74Terrain")
		ancestor=ancestor.get_parent()
	if terrain == null or terrain.get("h03_generated") != true:
		return
	for _i in 2: await get_tree().physics_frame
	var floor: Node = terrain.get_node_or_null("MacroFormationCollision")
	if floor == null: return
	var space := get_world_3d().direct_space_state
	var ready: Array[float] = []
	var occupied := Rect2()
	for spec: Dictionary in POSITIONS:
		var xz: Vector2=spec.xz
		var size: Vector2=spec.plan
		var bounds := Rect2(xz-Vector2(size.y,size.x)*.5,Vector2(size.y,size.x))
		if FENCE_WEST_X+.06+MIN_THROUGH_CLEARANCE>=bounds.position.x or bounds.end.x+MIN_THROUGH_CLEARANCE>=N08_PLAN_WEST_LIMIT:
			return
		if occupied.has_area() and occupied.intersects(bounds): return
		occupied=occupied.merge(bounds) if occupied.has_area() else bounds
		var low := INF
		var high := -INF
		for wx: float in [bounds.position.x,xz.x,bounds.end.x]:
			for wz: float in [bounds.position.y,xz.y,bounds.end.y]:
				var at := Vector3(wx,0,wz)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*12.,at-Vector3.UP*6.,1))
				if hit.is_empty() or hit.collider != floor or hit.normal.y<.98:
					return
				low=minf(low,hit.position.y)
				high=maxf(high,hit.position.y)
		if high-low > .02: return
		max_ground_variation_m=maxf(max_ground_variation_m,high-low)
		ready.append(low-.001)
	for i in POSITIONS.size():
		var spec: Dictionary=POSITIONS[i]
		var xz: Vector2=spec.xz
		var host := StaticBody3D.new()
		host.name=spec.kind
		host.position=Vector3(xz.x,ready[i],xz.y)
		host.rotation.y=-PI*.5
		host.collision_mask=0
		add_child(host)
		var kit:=ART.new()
		kit.part=spec.kind
		kit.position=-spec.art_anchor
		host.add_child(kit)
		for box: Array in spec.parts:
			var shape:=BoxShape3D.new()
			shape.size=box[1]
			var leaf:=CollisionShape3D.new()
			leaf.position=box[0]
			leaf.shape=shape
			host.add_child(leaf)
		placed+=1
