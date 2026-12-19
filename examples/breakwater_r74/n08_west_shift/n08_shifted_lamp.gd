extends "res://examples/breakwater_r74/n02_art/n02_held_furniture.gd"
const DESIGN := "res://examples/breakwater_r74/n08_west_shift/design.json"
const POLE := "L-N08-05"
const ROAD := "N08WestShiftApproach"

func _fit_survey() -> void:
	var terrain := get_node_or_null(road_path)
	if terrain==null or not terrain.has_node(ROAD+"Carriageway"):return
	var design: Variant = JSON.parse_string(FileAccess.get_file_as_string(DESIGN))
	var plan: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not design is Dictionary or not plan is Dictionary or design.lamp.id!=POLE:return
	var old := Vector2(design.lamp.old_xz[0],design.lamp.old_xz[1])
	var at := Vector2(design.lamp.local_xz[0],design.lamp.local_xz[1])
	var witness := false
	for row:Dictionary in plan.items:
		if row.id==POLE and row.road=="N08" and Vector2(row.point[0],row.point[1]).is_equal_approx(old):
			witness = true
	if not witness or absf(old.distance_to(at)-1.925)>.0001:return
	for i in 4:await get_tree().physics_frame
	var ground:=get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(Vector3(at.x,5.,at.y),Vector3(at.x,-2.,at.y),1))
	if ground.is_empty() or not ground.collider is StaticBody3D or ground.collider.name!="MacroFormationCollision":
		return
	_install({"id":POLE,"mount":ground.position-Vector3.UP*.008,"aim":Vector3.RIGHT,
		"height_m":7.85,"road_reserve_margin_m":.425})
	installed=true
