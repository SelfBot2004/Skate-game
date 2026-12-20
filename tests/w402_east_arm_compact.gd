extends SceneTree
## Original sampled atlas planes, controlled isolated floor/fence witness only.
const PLAN := "res://docs/breakwater-docks/qa/w402-east-macro-arm.json"
const TERRAIN := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"
var failures: Array[String] = []
var checks := 0
var worst := 0.
var grid: Dictionary
var rows: Array
var origin: Vector2
var step: float

func _initialize() -> void:
	run.call_deferred()

func read(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func vec(p: Array) -> Vector3:
	return Vector3(p[0],p[1],p[2])

func check(ok: bool, label: String) -> void:
	checks+=1
	if not ok: failures.append(label)

func raster_point(i: int, j: int) -> Vector3:
	return Vector3(origin.x+i*step,rows[j][i],origin.y+j*step)

func height(xz: Vector2) -> float:
	var p: Vector2=(xz-origin)/step
	var i:=floori(p.x)
	var j:=floori(p.y)
	var u:=p.x-i
	var w:=p.y-j
	var a:=raster_point(i,j).y
	var b:=raster_point(i+1,j).y
	var c:=raster_point(i,j+1).y
	var d:=raster_point(i+1,j+1).y
	return a+(b-a)*u+(c-a)*w if u+w<=1. else d+(c-d)*(1.-u)+(b-d)*(1.-w)

func body(s: Shape3D, at: Transform3D) -> StaticBody3D:
	var b:=StaticBody3D.new()
	var n:=CollisionShape3D.new()
	n.shape=s
	b.add_child(n)
	b.transform=at
	root.add_child(b)
	return b

func ray(p: Vector3, omit: Array[RID]=[]) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(p+.2*Vector3.UP,p-.2*Vector3.UP,1,omit)
	return root.world_3d.direct_space_state.intersect_ray(q)

func floor_point(p: Vector3, b: StaticBody3D) -> void:
	var h:=ray(p)
	check(not h.is_empty() and h.collider==b,"retained macro support")
	if not h.is_empty():
		var d:=absf(p.y-h.position.y)
		worst=maxf(worst,d)
		check(d<.00003,"source pin height")
	check(ray(p,[b.get_rid()]).is_empty(),"no competing floor")

func clearance(p: Vector3, delta: Vector3) -> PackedFloat32Array:
	var s:=CapsuleShape3D.new()
	s.radius=.22
	s.height=1.49
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=s
	q.transform=Transform3D(Basis.IDENTITY,p+.79*Vector3.UP)
	q.motion=delta
	q.collision_mask=1
	return root.world_3d.direct_space_state.cast_motion(q)

func at_xz(p: Vector3) -> Vector3:
	return Vector3(p.x,height(Vector2(p.x,p.z)),p.z)

func run() -> void:
	var d:=read(PLAN)
	grid=read(TERRAIN).grid
	rows=grid.rows_z_cols_x
	origin=Vector2(grid.x_origin,grid.z_origin)
	step=grid.step
	var source_cells := {}
	var faces:=PackedVector3Array()
	for f: Dictionary in d.arm_faces:
		var i:=int(f.source_cell[0])
		var j:=int(f.source_cell[1])
		var key:=Vector2i(i,j)
		if source_cells.has(key): continue
		source_cells[key]=true
		var a:=raster_point(i,j)
		var b:=raster_point(i+1,j)
		var c:=raster_point(i,j+1)
		var e:=raster_point(i+1,j+1)
		faces.append_array([a,b,c,b,e,c])
	var terr:=ConcavePolygonShape3D.new()
	terr.set_faces(faces)
	var old:=body(terr,Transform3D.IDENTITY)
	for i in 3: await physics_frame
	var p0:=vec(d.candidate_stop_span_xyz[1])
	var across:=vec(d.candidate_stop_span_xyz[2])-vec(d.candidate_stop_span_xyz[0])
	across.y=0.
	across=across.normalized()
	var stem:=Vector3(across.z,0.,-across.x)
	var outer:=vec(d.exact_mouth_outer_rings_xyz[-1])
	if (outer-p0).dot(stem)<0.: stem=-stem
	# No traversing a proposed mouth or disabling an original panel.
	var stem_probes:=0
	for s in 29:
		var offset:float=lerpf(-1.22,5.78,s/28.)
		for u:float in [-1.499,-1.2,0.,1.2,1.499]:
			floor_point(at_xz(p0+stem*offset+across*u),old)
			stem_probes+=1
	var edge_points: Array=d.exact_mouth_outer_rings_xyz+d.extra_macro_plane_boundary_pins_xyz
	for p: Array in edge_points: floor_point(vec(p),old)
	# Low-mass diagnostic barriers; don't claim these are the authored closure.
	for side:float in [-1.,1.]:
		var box:=BoxShape3D.new()
		box.size=Vector3(.24,1.6,5.3)
		var at:=at_xz(p0+stem*2.65+across*side*1.62)
		var frame:=Basis(across,Vector3.UP,stem)
		if frame.determinant()<0.: frame.x=-across
		body(box,Transform3D(frame,at+.8*Vector3.UP))
	for i in 3: await physics_frame
	for u:float in [-1.2,0.,1.2]:
		for side:float in [-1.,1.]:
			var p:=at_xz(p0+stem*(.25 if side>0. else 4.75)+across*u)
			var result:=clearance(p,stem*side*4.5)
			check(result.size()==2 and result[0]==1. and result[1]==1.,"stock corridor clearance")
	for side:float in [-1.,1.]:
		var p:=at_xz(p0+stem*2.5)
		var hit:=clearance(p,across*side*2.1)
		check(hit.size()==2 and hit[0]>.5 and hit[0]<.75,"sidewall negative control")
	# Deliberately add a competing overlaid floor. Check that both owners
	# can be distinguished, then remove the overlay and recheck the original.
	var sample:=at_xz(p0+stem*2.5)
	var overlay_shape:=BoxShape3D.new()
	overlay_shape.size=Vector3(.4,.012,.4)
	var overlay:=body(overlay_shape,Transform3D(Basis.IDENTITY,sample+.01*Vector3.UP))
	for i in 3: await physics_frame
	var both_new:=ray(sample)
	var both_old:=ray(sample,[overlay.get_rid()])
	check(not both_new.is_empty() and both_new.collider==overlay,"overlay negative control visible")
	check(not both_old.is_empty() and both_old.collider==old,"old owner remains independently observable")
	overlay.free()
	for i in 3: await physics_frame
	floor_point(sample,old)
	print("W402_ARM_COMPACT "+ JSON.stringify({"scope":"isolated original raster faces; no replacement floor, mounted map, closed end, route or rider certification","checks":checks,"failures":failures,"overlay_negative_controls":2,"atlas_cells":source_cells.size(),"atlas_faces":faces.size()/3,"sampled_stem_points":stem_probes,"exact_mouth_edge_points":edge_points.size(),"max_height_error_mm":worst*1000.,"capsule_axial_sweeps":6,"blocked_side_sweeps":2}))
	quit(int(not failures.is_empty()))
