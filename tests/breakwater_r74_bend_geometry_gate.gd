extends SceneTree
## Native shots across the rounded turn, the legacy weld, and unmodified land.
const QA := "res://examples/breakwater_r74/"
var checks := 0
var fails := 0
var bad: Array = []
var duplicate := 0
var max_y_drift_m := 0.0
var max_crossfall_pct := 0.0
var max_long_grade_pct := 0.0
var max_center_y_error_m := 0.0
var max_weld_m := 0.0
var bend_columns := 0
var control_columns := 0
var outer_columns := 0
var max_edge_extent_m := 0.0

func _initialize() -> void:
	_run.call_deferred()

func ck(good: bool, label: Variant) -> void:
	checks += 1
	if not good:
		fails += 1
		if bad.size() < 20: bad.append(label)

func scene(path: String) -> Node3D:
	var pack := load(path) as PackedScene
	if pack == null: return null
	var result := pack.instantiate() as Node3D
	root.add_child(result)
	return result

func settle() -> void:
	await physics_frame
	await physics_frame
	await physics_frame

func ray(at: Vector2, exclusions: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(at.x,3.5,at.y),Vector3(at.x,-4.0,at.y),1,exclusions)
	return root.world_3d.direct_space_state.intersect_ray(q)

func ray2(q: Vector2, hit: Dictionary) -> Dictionary:
	return ray(q,[hit.rid]) if not hit.is_empty() else {}

func near_duplicate(at: Vector2, first: Dictionary) -> bool:
	var after := ray2(at,first)
	return not after.is_empty() and absf(after.position.y-first.position.y) < 0.002

func key(hit: Dictionary) -> String:
	return String(hit.collider.name) if not hit.is_empty() else ""

func xz(p: Vector3) -> Vector2:
	return Vector2(p.x,p.z)

func read_rows(points: PackedVector2Array) -> Array:
	var rows: Array = []
	for at in points:
		var hit := ray(at)
		rows.append([key(hit),hit.position.y] if not hit.is_empty() else [])
	return rows

func old_control() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 27:
		for x in [-232.26,-231.706,-230.764,-230.0,-229.237,-228.289,-227.73]:
			points.append(Vector2(x,169.31+float(i)*1.81))
	# Control samples on E01/H07/Y04 and well outside the new works.
	for x in [-306.31,-278.53,-249.27,-172.21,-115.13,-74.61,-21.33,17.25]:
		for z in [-48.07,-17.21,8.39,45.33,94.31,131.87,277.18]:
			points.append(Vector2(x,z))
	for z in [210.983,211.016,213.577,214.848,217.078,217.635,234.719,252.984,253.018]:
		for x in [-134.012,-133.956,-126.83,-112.795,-89.024,-88.979,-82.442,-77.778]:
			points.append(Vector2(x,z))
	return points

func closeness(terrain: Node3D, body: CollisionObject3D) -> void:
	var length: float = terrain.bend_length_m
	var prev := Vector3.ZERO
	for i in range(1,140):
		var s := length*float(i)/140.0
		var a: Vector3 = terrain.bend_center_at(maxf(0.0,s-.014))
		var b: Vector3 = terrain.bend_center_at(minf(length,s+.014))
		var g: Vector3 = terrain.bend_center_at(s)
		var t := (xz(b)-xz(a)).normalized()
		var n := Vector2(-t.y,t.x)
		var centre := ray(xz(g))
		ck(not centre.is_empty(),["centre hit",s])
		if not centre.is_empty():
			max_center_y_error_m=maxf(max_center_y_error_m,absf(centre.position.y-g.y))
			ck(absf(centre.position.y-g.y) < .002,["centre align",s,g,centre.position])
			if i > 1:
				var horizontal := xz(centre.position).distance_to(xz(prev))
				var grade :=100.0 * absf(centre.position.y-prev.y)/horizontal
				max_long_grade_pct=maxf(max_long_grade_pct,grade)
				ck(grade<=3.0,["long grade exceeds 3%",s,grade])
			prev=centre.position
		var edges := []
		for off: float in [-1.701,-1.35,-.8,-.32,0.0,.32,.8,1.35,1.701]:
			# Near the two bevel caps, neighbouring spokes can straddle the end plane.
			if s<.12 or s>length-.12: continue
			var at := xz(g)+n*off
			var h := ray(at)
			var extra := near_duplicate(at,h)
			duplicate+=int(extra)
			bend_columns+=1
			ck(not h.is_empty() and h.rid==body.get_rid() and h.normal.y>.999 and not extra,
				["unique 3.5m strip",s,off,at,key(h),extra])
			if not h.is_empty() and absf(off) > 1.7: edges.append(h.position.y)
		if edges.size()==2:
			var grade:=100.0*absf(edges[1]-edges[0])/3.402
			max_crossfall_pct=maxf(max_crossfall_pct,grade)
			ck(grade <= 2.15,["walkable crossfall",s,grade])
		# No expanded paved collision across the surveyed clear width.
		if s>.65 and s<length-.65:
			for off: float in [-1.805,1.805,-2.351,2.351]:
				var at := xz(g)+n*off
				var h := ray(at)
				var extra := near_duplicate(at,h)
				duplicate+=int(extra)
				outer_columns+=1
				ck(not h.is_empty() and h.rid!=body.get_rid() and not extra,["separate feather",s,off,at,key(h),extra])

func seam(terrain: Node3D, body: CollisionObject3D) -> void:
	var c: Vector3 = terrain.bend_center_at(0.0)
	ck(xz(c).distance_to(Vector2(-230,168)) < 0.002,["survey start",c])
	for i in 61:
		var x := c.x+lerpf(-1.70,1.70,float(i)/60.0)
		var a0 := Vector2(x,c.z+.004)
		var b0 := Vector2(x,c.z-.004)
		var a := ray(a0)
		var b := ray(b0)
		var single := not near_duplicate(a0,a) and not near_duplicate(b0,b)
		if a.is_empty() or b.is_empty():
			ck(false,["weld gap",x,key(a),key(b)])
			continue
		var step := absf(a.position.y-b.position.y)
		max_weld_m=maxf(max_weld_m,step)
		ck(a.rid!=body.get_rid() and b.rid==body.get_rid() and step<.002 and single,
			["exclusive Z168 paired weld",x,key(a),key(b),step,single])

func shape_faces(body: CollisionObject3D) -> Array:
	if body == null: return []
	var col: CollisionShape3D
	for n in body.get_children():
		if n is CollisionShape3D: col = n; break
	var shape := col.shape as ConcavePolygonShape3D if col else null
	if shape == null: return []
	var buffer: Array = []
	for vert in shape.get_faces():
		var at := col.to_global(vert)
		buffer.append([at.x,at.y,at.z])
	return buffer

func dump_shapes(joined: Node3D, body: CollisionObject3D, arg: String) -> void:
	var output := FileAccess.open(arg,FileAccess.WRITE)
	if output == null:
		ck(false,"cannot export actual concave faces")
		return
	var pave := shape_faces(body)
	var finish := shape_faces(joined.get_node_or_null("StageK316/BendFeather/Collision") as CollisionObject3D)
	ck(not pave.is_empty() and not finish.is_empty(),"true engine pavement + feather colliders")
	output.store_string(JSON.stringify({"pave":pave,"feather":finish}))

func closures(joined: Node3D) -> void:
	var count := 0
	for body in joined.find_children("*","StaticBody3D",true,false):
		count += int("MacroFormationCollision"==String(body.name))
	ck(count == 1,["single macro formation owner",count])
	for name in ["WorkshopApronSurface","VA_Y04HeldApproachSurface"]:
		ck(joined.get_node_or_null("R74Terrain/"+name) is StaticBody3D,["inherited workshop surfaces",name])
	var state := root.world_3d.direct_space_state
	for pt in [Vector3(-84,1.5,215),Vector3(-84,1.25,215)]:
		var h := state.intersect_ray(PhysicsRayQueryParameters3D.create(pt,pt-Vector3.RIGHT*7))
		ck(not h.is_empty() and key(h).begins_with("LockedGateLeaf"),["Y04 closed entry",key(h)])
	for y in [.9,1.25,1.65]:
		var h := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-227.5,y,216),Vector3(-225.5,y,216)))
		ck(key(h) == "BowlClosure",["HA-H03-2 old guard",y,key(h)])
	ck(String(ProjectSettings.get_setting("application/run/main_scene","")) == "res://main.tscn","unchanged default scene")

func _run() -> void:
	var sample := old_control()
	var baseline := scene(QA+"BreakwaterR74ClosedSectorsQA.tscn")
	if baseline == null: quit(2); return
	await settle()
	var previous := read_rows(sample)
	root.remove_child(baseline)
	baseline.free()
	await settle()
	var joined := scene(QA+"BreakwaterR74BendQA.tscn")
	if joined == null: quit(2); return
	await settle()
	var terrain := joined.get_node_or_null("R74Terrain")
	var body0 := joined.get_node_or_null("StageK316/BendPavement/Collision")
	var body := body0 as CollisionObject3D
	if body == null and body0 is CollisionShape3D: body=body0.get_parent() as CollisionObject3D
	if body == null or terrain == null or not terrain.has_method("bend_center_at"):
		printerr("Incomplete bend scene: missing agreed terrain or collider")
		quit(2)
		return
	ck(terrain.bend_length_m > 23.0 and terrain.bend_length_m <= 25.1,["surveyed bend length",terrain.bend_length_m])
	var end: Vector3 = terrain.bend_center_at(terrain.bend_length_m)
	ck(xz(end).distance_to(Vector2(-211.3,153.8))<.03,["ends short of PC12",end])
	closures(joined)
	for i in sample.size():
		var hit := ray(sample[i])
		var record: Array = previous[i]
		if record.is_empty() or hit.is_empty():
			ck(hit.is_empty()==record.is_empty(),["old control support",sample[i],record,key(hit)])
			continue
		var h := absf(hit.position.y-float(record[1]))
		max_y_drift_m=maxf(max_y_drift_m,h)
		control_columns += 1
		ck(h<=.0001 and key(hit)==record[0],["retain old collision outside weld",sample[i],record,key(hit),h])
	seam(terrain,body)
	closeness(terrain,body)
	var arg := OS.get_cmdline_user_args()
	if arg.size()>0: dump_shapes(joined,body,arg[0])
	print("R74_BEND_GEOMETRY ",JSON.stringify({"checks":checks,"failures":fails,"first_errors":bad,
		"native_bend_columns":bend_columns,"native_outside_columns":outer_columns,
		"unchanged_control_columns":control_columns,"duplicate_near_ground_columns":duplicate,
		"max_weld_step_mm":max_weld_m*1000.,"max_control_height_drift_mm":max_y_drift_m*1000.,
		"crossfall_pct":max_crossfall_pct,"longitudinal_pct":max_long_grade_pct,"max_center_geometry_error_mm":max_center_y_error_m*1000.,
		"length_m":terrain.bend_length_m,"body":str(body.get_path())}))
	quit(0 if fails==0 else 1)
