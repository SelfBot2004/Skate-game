extends Node3D
## Opt-in, trapped infill. Keep old endpoint faces and all four physical panels.
## Never add duplicate vertical faces at either exact seam.
const FINISH := preload("res://examples/breakwater_r74/w6_b14_pavement/w6_paving_finish.gdshader")
const HUB := Vector2(-50.0,305.0)
const OFFSETS := [-1.41,-1.25,-1.25,-.5,0.,.5,1.25,1.25,1.41]
const ROLES := [1,1,0,0,0,0,1,1]
var installed := false
var reason := ""
var terrain: Node3D
var old: Array[Node3D] = []
var stations: Array[PackedVector3Array] = []
var infill: StaticBody3D
var max_slope := 0.0
var min_lift := INF


func _ready() -> void:
	assemble.call_deferred()


func row_at(approach: Node3D, station: float) -> PackedVector3Array:
	var edge := PackedVector3Array()
	for j in OFFSETS.size():
		var u: float = OFFSETS[j]
		var p: Vector2 = approach.point_at(station,u)
		var y: float = approach.top_y(station,u) + (.004 if j in [1,7] else 0.)
		edge.append(Vector3(p.x,y,p.y))
	return edge


func hub_row(a: PackedVector3Array, b: PackedVector3Array) -> PackedVector3Array:
	var na := Vector2(a[8].x-a[0].x,a[8].z-a[0].z).normalized()
	var nb := Vector2(b[8].x-b[0].x,b[8].z-b[0].z).normalized()
	var bisector := (na+nb).normalized()
	var result := PackedVector3Array()
	for j in OFFSETS.size():
		var u: float = OFFSETS[j]
		var p := HUB + bisector * (u / bisector.dot(na))
		var y: float = terrain.macro_y(HUB) + (.120 if absf(u)>1.25 else .116) + .012*u
		result.append(Vector3(p.x,y+(.004 if j in [1,7] else 0.),p.y))
	return result


func assemble() -> void:
	terrain=get_parent().get_node_or_null("R74Terrain")
	var a:=get_parent().get_node_or_null("W306ShipOutApproach") as Node3D
	var b:=get_parent().get_node_or_null("W307SouthQuayApproach") as Node3D
	if terrain==null or a==null or b==null or not terrain.has_method("macro_y"):
		reason="missing original approach or macro terrain"
		return
	old.assign([a,b])
	for i in range(10):
		if a.get("installed")==true and b.get("installed")==true:
			break
		await get_tree().physics_frame
	if a.get("installed")!=true or b.get("installed")!=true or a.caps.size()!=2 or b.caps.size()!=2:
		reason="failed to install the four original physical holds"
		return
	var e0:=row_at(a,a.limits().y)
	var e1:=row_at(b,b.limits().x)
	var middle:=hub_row(e0,e1)
	var base_rows: Array[PackedVector3Array] = [e0,middle,e1]
	var space:=get_world_3d().direct_space_state
	var excluded: Array[RID]=[a.pavement_body.get_rid(),b.pavement_body.get_rid()]
	for approach in old:
		for cap: StaticBody3D in approach.caps:
			excluded.append(cap.get_rid())
	for k in range(2):
		var prev:=base_rows[k]
		var next:=base_rows[k+1]
		var metres:=Vector2(next[4].x-prev[4].x,next[4].z-prev[4].z).length()
		var count:=ceili(metres/.125)
		if metres<=.0 or absf(next[4].y-prev[4].y)/metres>.05:
			reason="invalid segment pitch"
			return
		max_slope=maxf(max_slope,absf(next[4].y-prev[4].y)/metres)
		for i in range(1 if k==1 else 0,count+1):
			var row:=PackedVector3Array()
			for j in OFFSETS.size():
				var v:=prev[j].lerp(next[j],float(i)/count)
				var soil: float=terrain.macro_y(Vector2(v.x,v.z))
				var g:=space.intersect_ray(PhysicsRayQueryParameters3D.create(
					Vector3(v.x,soil+1.,v.z),Vector3(v.x,soil-.5,v.z),1,excluded))
				if g.is_empty() or g.collider.name!="MacroFormationCollision" 						or absf(g.position.y-soil)>.014 or v.y-g.position.y<=.030:
					reason="unsupported infill at "+str(v)
					return
				min_lift=minf(min_lift,v.y-g.position.y)
				row.append(v)
			stations.append(row)
	var deck:=SurfaceTool.new()
	var trim:=SurfaceTool.new()
	deck.begin(Mesh.PRIMITIVE_TRIANGLES)
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:=PackedVector3Array()
	for i in range(1,stations.size()):
		var p:=stations[i-1]
		var q:=stations[i]
		for j in ROLES.size():
			var target:=deck if ROLES[j]==0 else trim
			if j in [1,6]:
				quad(target,faces,p[j],q[j],q[j+1],p[j+1],false)
			else:
				quad(target,faces,p[j],p[j+1],q[j+1],q[j],true)
		quad(trim,faces,buried(p[0]),buried(q[0]),q[0],p[0],false)
		quad(trim,faces,p[8],q[8],buried(q[8]),buried(p[8]),false)
	var paved:=ShaderMaterial.new()
	paved.shader=FINISH
	deck.set_material(paved)
	var concrete:=StandardMaterial3D.new()
	concrete.albedo_color=Color("#6c706b")
	concrete.roughness=.83
	trim.set_material(concrete)
	for tool in [deck,trim]:
		var visual:=MeshInstance3D.new()
		visual.mesh=tool.commit()
		add_child(visual)
	infill=StaticBody3D.new()
	infill.name="ShipOutClosedMiterInfill"
	infill.collision_mask=0
	var body:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	body.shape=shape
	infill.add_child(body)
	add_child(infill)
	installed=true


func buried(p: Vector3) -> Vector3:
	return Vector3(p.x,terrain.macro_y(Vector2(p.x,p.z))-.035,p.z)


func quad(tool: SurfaceTool, faces: PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3,up:bool)->void:
	var normal:=(c-a).cross(b-a).normalized()
	if normal.length_squared()<.5:return
	var vertices: Array[Vector3]=[a,b,c,a,c,d]
	if up and normal.y<0.:
		normal=-normal
		vertices=[a,c,b,a,d,c]
	for p in vertices:
		tool.set_normal(normal)
		tool.set_uv(Vector2(p.x,p.z))
		tool.add_vertex(p)
		faces.append(p)
