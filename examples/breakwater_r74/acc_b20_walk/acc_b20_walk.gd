extends Node3D
## Bounded ACC-B20 promenade approach, founded on the existing macro ground.
## No cuts of the live macro or roads, no duplicate coplanar floor.
const FINISH := preload("res://examples/breakwater_r74/w6_b14_pavement/w6_paving_finish.gdshader")
const Z_START := 1.0
const Z_END := 8.75
const WALK_HALF := 1.0
const KERB_HALF := 1.16
const STEP := .125
const WALK_LIFT := .116
const KERB_LIFT := .120
const CROSS_SLOPE := .012
var installed := false
var built_length_m := 0.
var terrain: Node3D
var pavement_body: StaticBody3D
var caps:Array[StaticBody3D]=[]
const BEGIN:=Vector2(-57.5,-28.)
const LEG_START:=0.
const FORWARD:=Vector2(-.1646508700686339,-.9863519103168208)

func _ready() -> void: call_deferred("_assemble")

func limits()->Vector2:return Vector2(Z_START,Z_END)
func label()->String:return "ACC-B20"
func pavement_name()->String:return "AccB20SouthQuayPavementSolid"
func station_for_point(p:Vector3)->float:return LEG_START+(Vector2(p.x,p.z)-BEGIN).dot(FORWARD)

func axis(s:float)->Vector2:
	return BEGIN+FORWARD*(s-LEG_START)

func point_at(z:float,u:float)->Vector2:
	var d := (axis(z+.03)-axis(z-.03)).normalized()
	return axis(z)+Vector2(-d.y,d.x)*u

func top_y(z:float,u:float)->float:
	var centre: Vector2 = axis(z)
	return terrain.macro_y(centre)+WALK_LIFT+(KERB_LIFT-WALK_LIFT if absf(u)>WALK_HALF else 0.)+u*CROSS_SLOPE

func _assemble()->void:
	terrain=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.has_method("macro_y"):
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
	var span_n:=ceili((range_m.y-range_m.x)/STEP)
	var offsets: Array[float]=[-KERB_HALF,-WALK_HALF,-WALK_HALF,-.5,0.,.5,WALK_HALF,WALK_HALF,KERB_HALF]
	var roles: Array[int]=[1,1,0,0,0,0,1,1]
	var max_slope:=0.
	for i:int in range(span_n+1):
		var z:=lerpf(range_m.x,range_m.y,float(i)/span_n)
		var row:=PackedVector3Array()
		for j:int in offsets.size():
			var u:=offsets[j]
			var p:=point_at(z,u)
			var anchor_y: float=terrain.macro_y(p)
			var floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(
				Vector3(p.x,anchor_y+2.,p.y),Vector3(p.x,anchor_y-1.,p.y),1))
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
	for j:int in roles.size():
		if j in [1,6]:continue
		var near:=rows[0]
		var far:=rows[-1]
		_quad(edging,edge_faces,near[j],near[j+1],_buried(near[j+1]),_buried(near[j]),false)
		_quad(edging,edge_faces,far[j+1],far[j],_buried(far[j]),_buried(far[j+1]),false)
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
	_terminal("AccB20CargoAnnexNearHold",Z_START+.22)
	_terminal("AccB20CargoAnnexFarHold",Z_END-.22)
	installed=true

func _terminal(label:String,s:float)->void:
	var body:=StaticBody3D.new()
	body.name=label
	body.collision_mask=0
	body.add_to_group("acc_b20_walk_closed_guard")
	add_child(body)
	var p:=axis(s)
	body.rotation.y=atan2(FORWARD.x,FORWARD.y)
	body.position=Vector3(p.x,top_y(s,0.)+.52,p.y)
	var panel:=BoxShape3D.new()
	panel.size=Vector3(2.32,1.14,.12)
	var collider:=CollisionShape3D.new()
	collider.shape=panel
	body.add_child(collider)
	# Visible high-contrast QA closures, with no gameplay route approval.
	var visual:=MeshInstance3D.new()
	var geometry:=BoxMesh.new()
	geometry.size=panel.size
	visual.mesh=geometry
	var paint:=StandardMaterial3D.new()
	paint.albedo_color=Color("#a77424")
	paint.roughness=.84
	visual.material_override=paint
	body.add_child(visual)
	caps.append(body)

func _buried(p:Vector3)->Vector3:
	return Vector3(p.x,terrain.macro_y(Vector2(p.x,p.z))-.035,p.z)

func _mesh(label:String,tool:SurfaceTool)->void:
	var model:=MeshInstance3D.new()
	model.name=label
	model.mesh=tool.commit()
	add_child(model)

func _quad(st:SurfaceTool,faces:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3,up:bool)->void:
	var normal := (c-a).cross(b-a).normalized()
	var vertices: Array[Vector3] = [a,b,c,a,c,d]
	if up and normal.y<0.:
		normal=-normal
		vertices=[a,c,b,a,d,c]
	if normal.length_squared()<.5:return
	for p:Vector3 in vertices:
		st.set_normal(normal)
		var station:=station_for_point(p)
		var dir:Vector2=(axis(station+.03)-axis(station-.03)).normalized()
		st.set_uv(Vector2((Vector2(p.x,p.z)-axis(station)).dot(Vector2(-dir.y,dir.x)),station-limits().x))
		st.add_vertex(p)
		faces.append(p)
