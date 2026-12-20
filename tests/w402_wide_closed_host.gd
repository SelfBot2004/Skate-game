extends SceneTree
## Full optional host gate; never opens the cage or old original holds.
const ENTRY := "res://examples/breakwater_r74/west_walk/W402WideClosedQA.tscn"
var checks := 0
var failures: Array[String] = []
var clock := Time.get_ticks_msec()
var floor_only_exclusions: Array[RID]=[]

func _initialize() -> void:
	run.call_deferred()

func fail(label: String, passed: bool) -> void:
	checks+=1
	if not passed: failures.append(label)

func phase(name: String) -> void:
	print("W402_WIDE_HOST_PHASE ",name," +",Time.get_ticks_msec()-clock,"ms")

func xy(p: Array, h: float) -> Vector3:
	return Vector3(p[0],h,p[1])

func row_vec(p: Array) -> Vector3:
	return Vector3(p[0],p[1],p[2])

func ray(a: Vector3,b: Vector3,exclude: Array[RID] = []) -> Dictionary:
	var p:=PhysicsRayQueryParameters3D.create(a,b,1,exclude)
	p.hit_back_faces=true
	return root.world_3d.direct_space_state.intersect_ray(p)

func ground(p: Array) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(xy(p,3.),xy(p,.4))
	q.collision_mask=1
	q.exclude=floor_only_exclusions
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)

func panel_sweep(a: Vector3,b: Vector3) -> bool:
	var cap:=CapsuleShape3D.new()
	cap.radius=.18
	cap.height=1.72
	var s:=PhysicsShapeQueryParameters3D.new()
	s.shape=cap
	s.transform=Transform3D(Basis.IDENTITY,a)
	s.motion=b-a
	s.collision_mask=1
	var safe:=root.world_3d.direct_space_state.cast_motion(s)
	return safe.size()==2 and safe[0]<1.0

func owner(hit: Dictionary) -> String:
	if hit.is_empty():return "MISS"
	return String(hit.collider.name) if hit.collider.name=="MacroFormationCollision" else String(hit.collider.get_parent().name)

func world(axis: Vector2,dir: Vector2,s: float,u: float,h: float) -> Vector3:
	var p:=axis+dir*s+Vector2(-dir.y,dir.x)*u
	return Vector3(p.x,h,p.y)

func finish(rows: Array) -> void:
	var report := {"scope":"CLOSED_OPT_IN_HOST_NO_RELEASE_OR_STOCK_OPENING","checks":checks,"failures":failures,"panels":rows}
	var log_path:=OS.get_environment("W402_WIDE_FULL_REPORT")
	if not log_path.is_empty():
		var file:=FileAccess.open(log_path,FileAccess.WRITE)
		if file!=null:file.store_string(JSON.stringify(report))
	print("W402_WIDE_HOST ",JSON.stringify(report))
	quit(int(not failures.is_empty()))

func run() -> void:
	phase("load")
	var fixture: Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_FIXTURE")))
	var plan: Variant=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("W402_WIDE_CAGE_PLAN")))
	if not fixture is Dictionary or not plan is Dictionary:
		fail("Missing exact fixture or held cage files",false)
		finish([])
		return
	var mount: PackedScene=load(ENTRY)
	if mount==null:
		fail("Missing mounted scene",false)
		finish([])
		return
	var scene: Node3D=mount.instantiate()
	phase("mount")
	root.add_child(scene)
	for i in 36: await physics_frame
	phase("ready")
	var terrain:=scene.get_node("R74Terrain")
	var old_stops:=scene.get_node("WestFootwayHolds")
	fail("Overlay source preflight",terrain.overlay_activated)
	fail("All eight original stops",old_stops.closed_ready and old_stops.installed.size()==8)
	if not failures.is_empty():
		finish([])
		return
	var axis:=Vector2(plan.axis_origin[0],plan.axis_origin[1])
	var dir:=Vector2(plan.forward[0],plan.forward[1])
	var rows: Array=[]
	var immutable_archived: Dictionary={}
	for s: Dictionary in fixture.native.baseline_macro_native_faces:
		immutable_archived[int(s.native_face_index)]=s.xyz
	var macro: PackedVector3Array=terrain.get_node("MacroFormationCollision").get_child(0).shape.get_faces()
	for id: int in immutable_archived:
		if id in terrain.REPLACE_MACRO: continue
		var j: int=terrain.original_to_current[id]
		for k: int in 3:
			fail("Exact immutable face %s/%s"%[id,k],macro[j*3+k]==row_vec(immutable_archived[id][k]))
	for id: String in terrain.installed_guards:
		var r: Dictionary=terrain.installed_guards[id]
		rows.append({"id":id,"footprint_xz":r.footprint_xz})
		floor_only_exclusions.append(r.node.get_rid())
	for cap: Dictionary in fixture.native.original_cap_polygons:
		floor_only_exclusions.append((old_stops.get_node(cap.id) as StaticBody3D).get_rid())
		var q: Dictionary=old_stops.installed[cap.id]
		fail("Exact old cap station "+cap.id,q.station==cap.s)
		fail("Exact old cap points "+cap.id,q.footprint.size()==cap.xz.size())
		for i in q.footprint.size():
			var p: Vector2=q.footprint[i]
			fail("Exact old cap vertex "+cap.id,p==Vector2(cap.xz[i][0],cap.xz[i][1]))
		for sign: float in [-1.,1.]:
			var a:=world(axis,dir,cap.s+sign*.42,0.0,1.96)
			var b:=world(axis,dir,cap.s-sign*.42,0.0,1.96)
			var h:=ray(a,b)
			fail("Original cap native stop ray "+cap.id,not h.is_empty() and String(h.collider.name)==cap.id)
			fail("Original cap native capsule "+cap.id,panel_sweep(a,b))
	var archived:=0
	for witness: Dictionary in fixture.observer:
		if witness.has("old_y"): archived+=1
		if witness.expected=="EXACT_GUARDED_LIP":
			var hi:=ground(witness.xz)
			fail("Guarded riser still has accepted floor",not hi.is_empty())
			continue
		var h:=ground(witness.xz)
		var observed:=owner(h)
		if witness.expected=="EXACT_STEM_SEAM":
			fail("Stem literal seam hit",observed in ["MacroFormationCollision","W402WideMouth"])
		elif witness.expected in ["Untouched","WideTerrain"]:
			fail("Terrain-only expected",observed=="MacroFormationCollision")
			if not h.is_empty() and witness.has("old_y"):
				fail("Retained old height",absf(h.position.y-witness.old_y)<.000002)
		elif witness.expected=="Mouth":
			fail("Mouth-only expected",observed=="W402WideMouth")
		else:
			fail("Unknown expected native roof",false)
	fail("All 156 legacy controls visited",archived==156)
	for t: Dictionary in plan.turns:
		var a:=world(axis,dir,t.a[0],t.a[1],t.witness_y+.18)
		var b:=world(axis,dir,t.b[0],t.b[1],t.witness_y+.18)
		for i: int in 2:
			var origin:=a if i==0 else b
			var target:=b if i==0 else a
			var h:=ray(origin,target)
			fail("Closed relocated cage corner "+t.id,not h.is_empty() and String(h.collider.name) in t.adjacent)
			fail("Closed relocated cage capsule "+t.id,panel_sweep(origin,target))
	for pair: Array in [["MouthStop",15.75,-2.10,15.75,-1.20],["StemStop",8.40,-6.00,7.50,-6.00]]:
		var a:=world(axis,dir,pair[1],pair[2],1.98)
		var b:=world(axis,dir,pair[3],pair[4],1.98)
		for reverse: bool in [false,true]:
			var begin:=b if reverse else a
			var end:=a if reverse else b
			var barrier:=ray(begin,end)
			fail("Named direct closed guard "+pair[0],not barrier.is_empty() and String(barrier.collider.name)==pair[0])
			fail("Named direct closed capsule "+pair[0],panel_sweep(begin,end))
	# Continuous inward/outward stock-sized clearance within the cage, with actual support;
	# do not cross MouthStop or run the stock rider while the approvals are held.
	for s: float in [14.85,15.75,16.65]:
		var previous := Vector3.INF
		# True interior centreline: 220mm from the inward OuterFence edge,
		# leaving 40mm for the unchanged 180mm collision radius.
		var guard_clear := world(axis,dir,s,-7.10,1.915)
		var guard_touch := world(axis,dir,s,-7.15,1.915)
		fail("OuterFence exact reverse contact control s=%.2f"%s,panel_sweep(guard_clear,guard_touch))
		for j: int in 104:
			var u: float=-7.10+j*.05
			var at:=world(axis,dir,s,u,2.0)
			var h:=ground([at.x,at.z])
			fail("Supported raised stem to guarded floor",not h.is_empty() and owner(h) in ["MacroFormationCollision","W402WideMouth"])
			if h.is_empty(): continue
			var current:=Vector3(at.x,h.position.y+.94,at.z)
			if previous.is_finite():
				var inward := panel_sweep(previous,current)
				var outward := panel_sweep(current,previous)
				fail("Clear inward/outward native board room s=%.2f u=%.2f..%.2f inward=%s outward=%s"%[s,u-.05,u,inward,outward],not inward and not outward)
			previous=current
	phase("audited")
	finish(rows)
