extends "res://examples/breakwater_r74/survey_capped_walk/survey_capped_walk.gd"
## Test only: the four original panels and the native macro are not modified.
const PIN_OFFSETS := [-1.91,-1.75,-1.75,-.875,0.,.875,1.75,1.75,1.91]
var left_rid: RID
var right_rid: RID
var exact_pins := 0

func _check_end(walk: Node3D, station: float) -> bool:
	var collider:=walk.pavement_body.get_child(0) as CollisionShape3D
	var shape:=collider.shape as ConcavePolygonShape3D
	if shape==null or collider.global_transform!=Transform3D.IDENTITY: return false
	var old:=shape.get_faces()
	for j:int in PIN_OFFSETS.size():
		var u:float=PIN_OFFSETS[j]
		var p:=point_at(station,u)
		var vertex:=Vector3(p.x,top_y(station,u)+(.004 if j in [1,7] else 0.),p.y)
		if not old.has(vertex): return false
		exact_pins+=1
	return true

func _fit() -> void:
	var parent:=get_parent()
	var holds:=parent.get_node_or_null("RoadBatchHolds")
	var left:=parent.get_node_or_null("K702SurveyClosedQALeaf2") as Node3D
	var right:=parent.get_node_or_null("K702SurveyClosedQALeaf3") as Node3D
	terrain=parent.get_node_or_null("R74Terrain")
	if holds==null or left==null or right==null or terrain==null: return
	for i in 40:
		await get_tree().physics_frame
		if not holds.closed_ready or holds.installed.size()!=80 or not left.installed or not right.installed or left.caps.size()!=2 or right.caps.size()!=2: continue
		var span:=limits()
		if not _check_end(left,span.x) or not _check_end(right,span.y) or exact_pins!=18:
			push_error("K702 gap rejected: old literal end profile differs")
			return
		left_rid=left.pavement_body.get_rid()
		right_rid=right.pavement_body.get_rid()
		await _assemble()
		return

func _assemble()->void:
	terrain=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("macro_y") or not terrain.has_node(road_body_name()):
		return
	for i:int in 4:await get_tree().physics_frame
	var space:=get_world_3d().direct_space_state
	var deck:=SurfaceTool.new()
	var edging:=SurfaceTool.new()
	var deck_faces:=PackedVector3Array()
	var edge_faces:=PackedVector3Array()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	edging.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[PackedVector3Array] = []
	var range_m:=limits()
	built_length_m=0.
	var span_n:=ceili((range_m.y-range_m.x)/STEP)
	var w := walk_half_width()
	var k := w + (KERB_HALF-WALK_HALF)
	var offsets: Array[float]=[-k,-w,-w,-w*.5,0.,w*.5,w,w,k]
	var roles: Array[int]=[1,1,0,0,0,0,1,1]
	var max_slope:=0.
	for i:int in range(span_n+1):
		var z:=lerpf(range_m.x,range_m.y,float(i)/span_n)
		var row:=PackedVector3Array()
		for j:int in offsets.size():
			var u:=offsets[j]
			var p:=point_at(z,u)
			var anchor_y: float=terrain.macro_y(p)
			var skip: Array[RID] = []
			if i==0: skip.append(left_rid)
			if i==span_n: skip.append(right_rid)
			var floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(p.x,anchor_y+2.,p.y),Vector3(p.x,anchor_y-1.,p.y),1,skip))
			if floor.is_empty() or floor.collider.name!="MacroFormationCollision" or absf(floor.position.y-anchor_y)>.014:
				push_error(label()+" rejected: no exact native substrate at "+str(Vector2(z,u)))
				return
			var y:=top_y(z,u)+(.004 if j in [1,7] else 0.)
			if y<=anchor_y+.030:
				push_error(label()+" rejected: deck intersects substrate at "+str(Vector2(z,u)))
				return
			row.append(Vector3(p.x,y,p.y))
		if not rows.is_empty():
			var p:Vector3=rows[-1][4]
			var d:Vector3=row[4]-p
			max_slope=maxf(max_slope,absf(d.y)/Vector2(d.x,d.z).length())
			built_length_m+=Vector2(d.x,d.z).length()
		rows.append(row)
	if max_slope>.05:
		push_error(label()+" rejected: local footway longitudinal grade exceeds 5 percent")
		return
	for i:int in range(1,rows.size()):
		var a:=rows[i-1]
		var b:=rows[i]
		for j:int in roles.size():
			if roles[j]==0:
				_quad(deck,deck_faces,a[j],a[j+1],b[j+1],b[j],true)
			else:
				if j in [1,6]:_quad(edging,edge_faces,a[j],b[j],b[j+1],a[j+1],false)
				else:_quad(edging,edge_faces,a[j],a[j+1],b[j+1],b[j],true)
		# A solid, modelled kerb face and foundation above the retained grade.
		for side:int in [0,8]:
			if side==0:_quad(edging,edge_faces,_buried(a[side]),_buried(b[side]),b[side],a[side],false)
			else:_quad(edging,edge_faces,a[side],b[side],_buried(b[side]),_buried(a[side]),false)
	var paved:=ShaderMaterial.new()
	paved.shader=FINISH
	var kerb:=StandardMaterial3D.new()
	kerb.albedo_color=Color("#6c706b")
	kerb.roughness=.83
	deck.set_material(paved)
	edging.set_material(kerb)
	_mesh("JointedConcreteWalk",deck)
	_mesh("MouldedKerb",edging)
	pavement_body=StaticBody3D.new()
	pavement_body.name=pavement_name()
	pavement_body.collision_mask=0
	var collision:=CollisionShape3D.new()
	var backing:=ConcavePolygonShape3D.new()
	deck_faces.append_array(edge_faces)
	backing.set_faces(deck_faces)
	collision.shape=backing
	pavement_body.add_child(collision)
	add_child(pavement_body)
	set_meta("maximum_longitudinal_grade",max_slope)
	installed=true
