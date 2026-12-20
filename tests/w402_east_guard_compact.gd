extends SceneTree
## Only temporary test collision boxes. No road/footway/scene is mounted.
## Emit actual float32 panel footprints for the original guard audit.

var cage: Node3D
var axis_a: Vector2
var forward_xz: Vector2
var lateral_xz: Vector2
var bodies: Dictionary={}
var widths: Dictionary={}
var checks := 0
var failures: Array=[]

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, witness: Variant) -> void:
	checks+=1
	if not ok: failures.append(witness)

func world(s: float,u: float,y: float) -> Vector3:
	var xz:=axis_a+forward_xz*s+lateral_xz*u
	return Vector3(xz.x,y,xz.y)

func make_panel(row: Dictionary) -> Dictionary:
	var ends: Array=row.bounds
	var size:=Vector3(ends[1]-ends[0],row.top_y-row.bottom_y,ends[3]-ends[2])
	var box:=BoxShape3D.new()
	box.size=size
	var col:=CollisionShape3D.new()
	col.shape=box
	var body:=StaticBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	body.name=row.id
	cage.add_child(body)
	body.global_transform=Transform3D(
		Basis(Vector3(forward_xz.x,0.,forward_xz.y),Vector3.UP,Vector3(lateral_xz.x,0.,lateral_xz.y)),
		world((ends[0]+ends[1])*.5,(ends[2]+ends[3])*.5,(row.top_y+row.bottom_y)*.5))
	body.add_child(col)
	bodies[row.id]=body
	widths[row.id]=size
	var vertices: Array=[]
	for corner: Vector2 in [Vector2(-.5,-.5),Vector2(.5,-.5),Vector2(.5,.5),Vector2(-.5,.5)]:
		var p:=body.to_global(Vector3(size.x*corner.x,0.,size.z*corner.y))
		vertices.append([p.x,p.z])
	return {"id":row.id,"footprint_xz":vertices,"bottom_y":body.position.y-size.y*.5,"top_y":body.position.y+size.y*.5}

func sweep(a: Vector3,b: Vector3, excluded: Array[RID]=[]) -> Dictionary:
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.22
	capsule.height=1.49
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=capsule
	q.transform=Transform3D(Basis.IDENTITY,a)
	q.motion=b-a
	q.collision_mask=1
	q.exclude=excluded
	q.margin=.001
	var space:=cage.get_world_3d().direct_space_state
	# cast_motion does not report initial overlaps, so prove a clean start.
	var clear := space.intersect_shape(q,8).is_empty()
	var travel:=space.cast_motion(q)
	var result: Dictionary={"clear_start":clear,"travel":Array(travel),"contact":[]}
	if travel.size()==2 and travel[1]<1.:
		q.transform.origin=a+(b-a)*minf(1.,travel[1]+.0005)
		q.motion=Vector3.ZERO
		for hit in space.intersect_shape(q,8):
			result.contact.append(String(hit.collider.name))
	return result

func prove_gate(a: Vector3,b: Vector3, allowed: Array, label: String) -> void:
	for rev: bool in [false,true]:
		var z:=sweep(b if rev else a,a if rev else b)
		check(z.clear_start and z.travel.size()==2 and 0.<z.travel[0] and z.travel[1]<1.
			and z.contact.any(func(v:String)->bool:return v in allowed),[label,rev,z])

func run() -> void:
	var path:=OS.get_environment("W402_EAST_GUARD_PLAN")
	if path.is_empty():
		push_error("W402_EAST_GUARD_PLAN is required")
		quit(2)
		return
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("axis_origin") or data.panels.size()!=6:
		push_error("Expected exact W402 test fence plan")
		quit(2)
		return
	axis_a=Vector2(data.axis_origin[0],data.axis_origin[1])
	forward_xz=Vector2(data.forward[0],data.forward[1])
	lateral_xz=Vector2(-forward_xz.y,forward_xz.x)
	cage=Node3D.new()
	root.add_child(cage)
	var extents: Array=[]
	for row: Dictionary in data.panels:
		extents.append(make_panel(row))
	for i in 5: await physics_frame
	for row: Dictionary in data.panels:
		var r:Array=row.bounds
		var ds:float=r[1]-r[0]
		var du:float=r[3]-r[2]
		var slong:=ds>du
		var cs: float=(r[0]+r[1])*.5
		var cu: float=(r[2]+r[3])*.5
		for u_frac:float in [-.25,0.,.25]:
			for elevate:float in [0.,.18]:
				var y:float=row.witness_y+elevate
				var s:float=cs+(u_frac*ds if slong else 0.)
				var u:float=cu+(u_frac*du if not slong else 0.)
				for angle:float in [-.22,0.,.22]:
					var k:=Vector2(angle if slong else .65,.65 if slong else angle)
					var qa:=world(s-k.x,u-k.y,y)
					var qb:=world(s+k.x,u+k.y,y)
					prove_gate(qa,qb,[row.id],"direct "+row.id)
	# Independently challenge the six connected turns, with diagonal motion
	# into/out of candidate hard surface. Expected owners are adjacent arms.
	for row:Dictionary in data.turns:
		var y:float=row.witness_y
		var a:=world(row.a[0],row.a[1],y)
		var b:=world(row.b[0],row.b[1],y)
		prove_gate(a,b,row.adjacent,"turn "+row.id)
	for row: Array in [["StemStop",Vector2(7.35,-6.0),Vector2(8.59,-6.0)],
			["MouthStop",Vector2(12.25,-2.15),Vector2(12.25,-.9)]]:
		var support_height:float=data.panels[0].witness_y
		var a:=world(row[1].x,row[1].y,support_height)
		var b:=world(row[2].x,row[2].y,support_height)
		for rev:bool in [false,true]:
			var z:=sweep(b if rev else a,a if rev else b,[bodies[row[0]].get_rid()])
			check(z.clear_start and z.travel==[1.,1.],["negative closed-panel erased from query",row[0],rev,z])
	print("W402_EAST_GUARD ",JSON.stringify({"checks":checks,"failures":failures,"panels":extents,
		"scope":"isolated panel sweeps only; no terrain, rider, route or opening asserted"}, "",true,true))
	quit(0 if failures.is_empty() else 1)
