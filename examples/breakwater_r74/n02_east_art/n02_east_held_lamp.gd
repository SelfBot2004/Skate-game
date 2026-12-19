extends "res://examples/breakwater_r74/n02_art/n02_held_furniture.gd"
## Exactly the surveyed L-N02-11 at station 315. L-N02-12 is not
## installed at the east end. This shares the existing original lamp kit.
const LAMP_ID := "L-N02-11"

func _fit_survey() -> void:
	var road:=get_node_or_null(road_path)
	if road==null or not bool(road.get("n02_east_installed")):return
	for i in 4:await get_tree().physics_frame
	var mount:Dictionary=_find_east_mount(road)
	if mount.is_empty():return
	_install(mount)
	installed=true

func _find_east_mount(road:Node3D) -> Dictionary:
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not raw is Dictionary:return {}
	for row:Dictionary in raw.get("items",[]):
		if row.get("id","")!=LAMP_ID or row.get("road","")!="N02":continue
		var s:=float(row.get("chainage",-1.))
		if not is_equal_approx(s,315.) or not road.has_node("N02EastCarriageway"):return {}
		var xz:=Vector2(float(row.point[0]),float(row.point[1]))
		var centre:Vector3=road.n02_center_at(s)
		var n:Vector2=road.n02_right_at(s)
		var diff:=xz-Vector2(centre.x,centre.z)
		var offset:=diff.dot(n)
		var reserve:=absf(offset)-float(road.p75_road_pave_extent_at(s,signf(offset)))-PLACEMENT_WIDTH_M
		# The inherited helper uses the full generic N02 paved profile after
		# the selective south apron, not the earlier B10 frontage narrowing.
		var project_along:=absf(diff.dot(Vector2(n.y,-n.x)))
		if reserve<.27 or project_along>1.:return {}
		var q:=PhysicsRayQueryParameters3D.create(Vector3(xz.x,4,xz.y),Vector3(xz.x,-2,xz.y),1)
		var g:=get_world_3d().direct_space_state.intersect_ray(q)
		if g.is_empty() or not g.collider is StaticBody3D:return {}
		if g.collider.name!="MacroFormationCollision" and not String(g.collider.get_parent().name).begins_with("N02East"):return {}
		if g.collider.name!="MacroFormationCollision" and not String(g.collider.get_parent().name).contains("Feather"):return {}
		var side:=signf(offset)
		return {"id":LAMP_ID,"mount":g.position-Vector3.UP*.008,"aim":Vector3(-side*n.x,0,-side*n.y).normalized(),
			"height_m":7.85,"road_reserve_margin_m":reserve,"station_m":s,"offset_m":offset}
	return {}
