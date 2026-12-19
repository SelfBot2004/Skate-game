extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
const ROAD := "R401P74HeldAccess"

func _ready() -> void:
	for j in 8: await get_tree().physics_frame
	_install()

func _install() -> void:
	var t:=get_parent().get_node("R74Terrain")
	if not t._batch_by_id.has(ROAD): return
	# Orient a separate works barrier across the actual driveway throat,
	# not across the live-shaped carriageway. Permanent access isn't opened.
	var a:Vector3=t.batch_center_at(ROAD,76.45)
	var b:Vector3=t.batch_center_at(ROAD,84.05)
	var axis:=Vector2(b.x-a.x,b.z-a.z).normalized()
	var c:Vector3=t.batch_center_at(ROAD,80.25)
	var east:Vector2=-t.batch_right_at(ROAD,80.25)
	var xz:=Vector2(c.x,c.z)+east*4.24
	var floor_y:=INF
	for i in 13:
		var p:=xz+axis*lerpf(-3.7,3.7,i/12.)
		var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,3.,p.y),Vector3(p.x,-1.,p.y),1)
		var ray:=get_world_3d().direct_space_state.intersect_ray(q)
		if ray.is_empty(): return
		floor_y=minf(floor_y,ray.position.y)
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	route="R401"
	native_prefix="p74_access"
	_network_panel({"id":"P74DWorksHold","xz":xz,"axis":axis,"bottom":floor_y-.14,"width":7.6})
	closed_ready=installed.size()==1
