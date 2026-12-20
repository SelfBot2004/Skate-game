extends SceneTree
const Rider := preload("res://scripts/rider.gd")
func _initialize() -> void:
	run.call_deferred()
func cast(exclusions: Array[RID]) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(0.,3.,0.),Vector3(0.,-.3,0.),1,exclusions)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)
func run() -> void:
	var floor_body:=StaticBody3D.new()
	floor_body.name="UnchangedFloor"
	var col:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(5.,.2,5.)
	col.shape=box
	floor_body.add_child(col)
	floor_body.position.y=-.10
	root.add_child(floor_body)
	var rider:=Rider.new()
	rider.name="ObservedStockRider"
	root.add_child(rider)
	rider.global_position=Vector3(0.,.302,0.)
	for i: int in 24: await physics_frame
	var wrong:=cast([])
	var right:=cast([rider.get_rid()])
	var passed: bool=rider.is_on_floor() and not wrong.is_empty() and wrong.collider==rider and not right.is_empty() and right.collider==floor_body
	print("W402_STOCK_SELF_RAY_CONTROL ",JSON.stringify({
		"pass":passed,"observed_stock_on_floor":rider.is_on_floor(),
		"without_exclusion":String(wrong.collider.name) if not wrong.is_empty() else "MISS",
		"with_only_stock_rid_excluded":String(right.collider.name) if not right.is_empty() else "MISS"}))
	quit(int(not passed))
