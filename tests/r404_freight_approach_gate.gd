extends SceneTree
const ENTRY := preload("res://examples/breakwater_r74/r404_freight_approach/R404FreightApproachQA.tscn")
const ROAD := "R404FreightOffsetApproach"
var checks := 0
var errors := []
var max_drift := 0.
var floor_rays := 0
var guard_rays := 0
var guard_sweeps := 0

func _initialize() -> void:
	if "--cut-only" in OS.get_cmdline_user_args():
		cut_only.call_deferred()
	else:
		run.call_deferred()
func check(value: bool, description: Variant) -> void:
	checks += 1
	if not value: errors.append(description)
func ray(a: Vector3,b: Vector3,ignore: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a,b,1,ignore)
	q.hit_back_faces = false
	return root.world_3d.direct_space_state.intersect_ray(q)
func pack(points: PackedVector2Array) -> Array:
	var out := []
	for p: Vector2 in points: out.append([p.x,p.y])
	return out
func test_cap(spec: Dictionary) -> void:
	var axis: Vector2 = spec.axis
	var along := Vector2(axis.y,-axis.x)
	var shape := CapsuleShape3D.new()
	shape.radius=.19
	shape.height=.50
	var m := CharacterBody3D.new()
	m.collision_layer=0
	m.collision_mask=1
	var node := CollisionShape3D.new()
	node.shape=shape
	m.add_child(node)
	root.add_child(m)
	for ratio: float in [-.46,-.30,0.,.30,.46]:
		var q: Vector2 = spec.xz + axis * float(spec.width) * ratio
		for side: float in [-1.,1.]:
			var p:=Vector3(q.x,spec.bottom+.52,q.y)
			var step:=Vector3(along.x,0.,along.y)*side
			var hit:=ray(p+step*.35,p-step*.35)
			var ok: bool = not hit.is_empty() and hit.collider==spec.body
			guard_rays+=int(ok)
			check(ok,["actual panel ray",spec.id,ratio,side])
			var start:=p+step*.93
			var y:=-INF
			for shift: float in [-.185,0.,.185]:
				for at: float in [.18,.30,.53,.73,.93,1.05]:
					var floor:=Vector3(q.x+axis.x*shift,p.y,q.y+axis.y*shift)+step*at
					var support:=ray(floor+Vector3.UP*5.,floor-Vector3.UP*4.,[spec.body.get_rid()])
					if not support.is_empty(): y=maxf(y,support.position.y)
			start.y=y+.265
			var collision:=KinematicCollision3D.new()
			var stop:=is_finite(y) and m.test_move(Transform3D(Basis.IDENTITY,start),-step*1.86,collision,.001)
			var valid: bool = stop and collision.get_collider()==spec.body and collision.get_travel().length()<.9
			guard_sweeps+=int(valid)
			check(valid,["bidirectional cap sweep",spec.id,ratio,side])
	m.queue_free()
# For replaying the separate plan audit without emitting the full map. The
# script runs the same clipper, registry, manifest order and guard spec builders.
func cut_only() -> void:
	var scene:=ENTRY.instantiate()
	var terrain:=scene.get_node("R74Terrain")
	var holds:=scene.get_node("RoadBatchHolds")
	terrain.grid=terrain.load_json(terrain.TERRAIN).grid
	terrain._batch_load()
	var stops:Array=[]
	check(terrain.batch_rejected.is_empty(),terrain.batch_rejected)
	check(terrain._batch_by_id.size()==44 and terrain._batch_by_id.has(ROAD),"entry and all prior road rows accepted")
	if errors.is_empty():
		var row:Dictionary=terrain._batch_by_id[ROAD]
		for side:float in [-1.,1.]:
			var terminal:float = row.start_m if side < 0.0 else row.end_m
			var spec:Dictionary=holds._cap_spec(terrain,row,terminal,side,ROAD)
			check(not spec.is_empty(),"valid native cap polygon")
			if not spec.is_empty():stops.append(pack(spec.footprint))
		if errors.is_empty():write_witness(terrain,stops)
	print("R404_FREIGHT_CUT_ONLY ",JSON.stringify({"accepted_rows":terrain._batch_by_id.size(),"checks":checks,"errors":errors}))
	scene.free()
	quit(int(not errors.is_empty()))

func write_witness(terrain:Node,stops:Array) -> int:
	var cut_witness:Array=[]
	for cut:Dictionary in terrain.freight_approach_cuts:
		var ring:Array=[]
		for v:Vector3 in cut.verts: ring.append([v.x,v.z])
		cut_witness.append(ring)
	var asphalt:Array=[]
	for item:Dictionary in terrain._batch_parts:
		if item.row.id!=ROAD:continue
		var faces:PackedVector3Array=item.parts.Carriageway.faces
		for j in range(0,faces.size(),3):
			var tri:Array=[]
			for k in 3:tri.append([faces[j+k].x,faces[j+k].z])
			asphalt.append(tri)
	var witness_path:=OS.get_environment("R404_FREIGHT_SHAPES")
	if not witness_path.is_empty():
		var file:=FileAccess.open(witness_path,FileAccess.WRITE)
		if file!=null:file.store_string(JSON.stringify({"road_cut":cut_witness,"physical_caps":stops,"asphalt":asphalt}))

	return cut_witness.size()

func run() -> void:
	var scene := ENTRY.instantiate()
	root.add_child(scene)
	for i in range(3): await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var holds := scene.get_node("RoadBatchHolds")
	check(terrain.batch_rejected.is_empty(),terrain.batch_rejected)
	check(terrain.road_rows.size()==44 and absf(terrain.stats.get("batch_length_m",0.)-649.45)<.001,"645m baseline plus 4.45m")
	check(holds.closed_ready and holds.installed.size()==88,"86 inherited and two exact new caps")
	check(terrain._batch_by_id.has(ROAD),"exact authored row")
	if not errors.is_empty():
		print("R404_FREIGHT ",JSON.stringify({"checks":checks,"errors":errors}))
		quit(1)
		return
	var row:Dictionary=terrain._batch_by_id[ROAD]
	check(is_equal_approx(row.width_m,7.),"unchanged 7m survey width")
	for i in 21:
		var s:=lerpf(22.85,26.60,(i+.234)/21.)
		var c:Vector3=terrain.batch_center_at(ROAD,s)
		var axis:Vector2=terrain.batch_right_at(ROAD,s)
		for u:float in [-4.10,-3.68,-3.48,-2.13,-1.33,.10,.35,1.22,2.68,3.48,3.68,4.10]:
			var expect:float=terrain.batch_surface_y(ROAD,s,u)
			var p:=Vector3(c.x+axis.x*u,expect,c.z+axis.y*u)
			var hit:=ray(p+Vector3.UP*.049,p-Vector3.UP*.034)
			var delta:=absf(hit.position.y-expect) if not hit.is_empty() else INF
			var ok: bool = not hit.is_empty() and str(hit.collider.get_parent().name).begins_with(ROAD) and delta<=.008
			check(ok,["road owner and analytic grade",s,u,delta if is_finite(delta) else null])
			floor_rays+=int(ok)
			if is_finite(delta):max_drift=maxf(max_drift,delta)
	var stops: Array=[]
	for ending: String in ["StartHold","EndHold"]:
		var spec:Dictionary=holds.installed[ROAD+ending]
		test_cap(spec)
		stops.append(pack(spec.footprint))
	var cut_quads:=write_witness(terrain,stops)
	var summary:={"new_surveyed_s_m":[22.5,26.95],"new_hard_m":4.45,"checks":checks,"errors":errors,"floor_rays":floor_rays,"physical_cap_rays":guard_rays,"physical_cap_sweeps":guard_sweeps,"max_surface_delta_mm":max_drift*1000.,"cut_quads":cut_quads,"retained_hard_m":645.}
	print("R404_FREIGHT ",JSON.stringify(summary))
	quit(int(not errors.is_empty()))
