extends "res://examples/breakwater_r74/survey_capped_walk/k702_protected_gap.gd"
## Gatehouse gap only. Does not build the reserved P01 tee or change the door/caps.
const B01_PINS := [-1.16,-1.,-1.,-.5,0.,.5,1.,1.,1.16]

func _check_end(walk: Node3D,station: float) -> bool:
	var collider:=walk.pavement_body.get_child(0) as CollisionShape3D
	var shape:=collider.shape as ConcavePolygonShape3D
	if shape==null or collider.global_transform!=Transform3D.IDENTITY: return false
	var old:=shape.get_faces()
	for j:int in B01_PINS.size():
		var u:float=B01_PINS[j]
		var p:=point_at(station,u)
		var vertex:=Vector3(p.x,top_y(station,u)+(.004 if j in [1,7] else 0.),p.y)
		if not old.has(vertex): return false
		exact_pins+=1
	return true

func _fit() -> void:
	var parent:=get_parent()
	var holds:=parent.get_node_or_null("RoadBatchHolds")
	var north:=parent.get_node_or_null("W6B01North") as Node3D
	var south:=parent.get_node_or_null("W6B01South") as Node3D
	terrain=parent.get_node_or_null("R74Terrain")
	if holds==null or north==null or south==null or terrain==null: return
	for i in 40:
		await get_tree().physics_frame
		if not holds.closed_ready or holds.installed.size()!=80 or not north.installed or not south.installed or north.caps.size()!=2 or south.caps.size()!=2: continue
		var span:=limits()
		if not _check_end(north,span.x) or not _check_end(south,span.y) or exact_pins!=18:
			push_error("B01 held infill rejected: old literal end profile differs")
			return
		left_rid=north.pavement_body.get_rid()
		right_rid=south.pavement_body.get_rid()
		await _assemble()
		return
