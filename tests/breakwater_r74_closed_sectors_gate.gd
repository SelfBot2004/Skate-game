extends SceneTree

const ROOT := "res://examples/breakwater_r74/"
const WEST := ROOT + "BreakwaterR74K316NorthQAPreview.tscn"
const YARD := ROOT + "va_y04/Y04ClosedServiceApproach.tscn"
const JOINED := ROOT + "BreakwaterR74ClosedSectorsQA.tscn"
const Y_TOL := 0.0002
var checks := 0
var fails: Array = []
var max_drift := 0.0
var duplicate_columns := 0
var compared := 0
var held_barriers := 0
var approach_rays := 0
var reserved_n04_columns := 0

func _initialize() -> void:
	_run.call_deferred()

func record(good: bool, where: Variant) -> void:
	checks += 1
	if not good and fails.size() < 35:
		fails.append(where)

func load_scene(path: String) -> Node3D:
	var scene := load(path) as PackedScene
	if not scene:
		record(false, "Missing scene " + path)
		return null
	var node := scene.instantiate() as Node3D
	root.add_child(node)
	return node

func settle() -> void:
	await physics_frame
	await physics_frame
	await physics_frame

func drop(scene: Node3D) -> void:
	root.remove_child(scene)
	scene.free()
	await settle()

func filter_art(scene: Node3D) -> void:
	for name in ["WorkshopDressing","Architecture","R71Architecture"]:
		var node := scene.get_node_or_null(name)
		if node == null:
			continue
		for body0 in node.find_children("*","StaticBody3D",true,false):
			var body := body0 as StaticBody3D
			body.collision_layer = 2

func point_cloud() -> Dictionary:
	var west := PackedVector2Array()
	for i in 81:
		for off in [-1.60, -1.18, -.64, .0, .64, 1.18, 1.60]:
			west.append(Vector2(-230.0+off,168.09+.6081*i))
	# Outside the extension as well as original footprint.
	for z in [167.51,167.97,168.01,179.99,180.01,215.78,216.22,217.49,217.51]:
		for off in [-2.11,-1.751,-1.748,-1.60,0.0,1.60,1.748,1.751,2.11]:
			west.append(Vector2(-230.0+off,z))
	# Deterministic mid-map control grid, including below sea-level holes.
	var control := PackedVector2Array()
	for x in [-306.31,-278.53,-249.27,-172.21,-115.13,-74.61,-21.33,17.25]:
		for z in [-48.07,-17.21,8.39,45.33,94.31,131.87,277.18]:
			control.append(Vector2(x,z))
	var yard := PackedVector2Array()
	for i in 47:
		for j in 43:
			yard.append(Vector2(lerpf(-133.985,-89.015,float(i)/46.),lerpf(211.015,252.985,float(j)/42.)))
	for z in [211.113,211.994,215.17,220.375,236.16,252.791]:
		for x in [-134.011,-134.002,-133.998,-133.989,-89.011,-89.002,-88.998,-88.989]:
			yard.append(Vector2(x,z))
	for x in [-133.971,-121.317,-107.987,-89.013]:
		for z in [210.989,210.998,211.002,211.011,252.989,252.998,253.002,253.011]:
			yard.append(Vector2(x,z))
	return {"west":west+control,"yard":yard}

func approach_cloud(outline: PackedVector2Array) -> PackedVector2Array:
	var points := PackedVector2Array()
	for j in 51:
		var t := lerpf(.003,.997,float(j)/50.)
		var p := outline[0].lerp(outline[3],t)
		var q := outline[1].lerp(outline[2],t)
		for i in 23:
			points.append(p.lerp(q,lerpf(.003,.997,float(i)/22.)))
	for k in 4:
		var a := outline[k]
		var b := outline[(k+1)%4]
		var t := (b-a).normalized()
		var n := Vector2(-t.y,t.x)
		for i in 37:
			var p := a.lerp(b,lerpf(.01,.99,float(i)/36.))
			points.append(p+n*.002)
			points.append(p-n*.002)
	return points

func reserved_n04(data: Dictionary) -> PackedVector2Array:
	var p := PackedVector2Array()
	var a := Vector2(data.reserved_n04_baseline[0][0],data.reserved_n04_baseline[0][1])
	var b := Vector2(data.reserved_n04_baseline[1][0],data.reserved_n04_baseline[1][1])
	var t := (b-a).normalized()
	var west := Vector2(-t.y,t.x)
	for i in 27:
		for offset in [0.0,3.5,5.5]:
			p.append(a.lerp(b,lerpf(.1,.3,float(i)/26.))+west*offset)
	return p

func vertical(p: Vector2, mask: int = 1, excluded: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x,6,p.y),Vector3(p.x,-8,p.y),mask,excluded)
	return root.world_3d.direct_space_state.intersect_ray(q)

func sample(points: PackedVector2Array) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for p in points:
		var first := vertical(p)
		if first.is_empty():
			rows.append({})
			continue
		var second := vertical(p,1,[first.rid])
		rows.append({"name": String(first.collider.name),"h":first.position.y,
			"overlap":not second.is_empty() and absf(second.position.y-first.position.y)<.002})
	return rows

func compare(scene: Node3D, points: PackedVector2Array, original: Array[Dictionary], label: String) -> void:
	var current := sample(points)
	for i in current.size():
		var old := original[i]
		var row := current[i]
		if row.is_empty() or old.is_empty():
			record(row.is_empty() == old.is_empty(), [label,"support/void changed",points[i],old,row])
			continue
		var drift := absf(float(row.h)-float(old.h))
		max_drift = maxf(max_drift,drift)
		duplicate_columns += int(row.overlap)
		compared += 1
		record(not row.overlap and drift < Y_TOL and row.name == old.name,
			[label, points[i], old, row, drift])
	record(scene.is_inside_tree(),label+" scene alive")

func closures(scene: Node3D) -> void:
	var terrain := scene.get_node("R74Terrain")
	var workshop := terrain.get_node_or_null("WorkshopApronSurface")
	var approach := terrain.get_node_or_null("VA_Y04HeldApproachSurface")
	record(workshop != null and approach != null,"both local surfaces under shared terrain")
	var macros := 0
	for body in scene.find_children("*","StaticBody3D",true,false):
		if "Macro" in String(body.name):
			macros += 1
	record(macros == 1, ["macro collider count",macros])
	var state := root.world_3d.direct_space_state
	var lock := scene.get_node("WorkshopDressing")
	record(lock.installed,"original workshop props and gate installed")
	for y in [0.8,1.2,1.5,1.9]:
		var a := Vector3(-84,y,215)
		var b := Vector3(-91,y,215)
		var h := state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b))
		record(not h.is_empty() and String(h.collider.name).begins_with("LockedGateLeaf"),["closed workshop",y,h.get("collider")])
		held_barriers += 1
	for z in [170.,177.,181.,197.,216.]:
		for y in [.9,1.25,1.65]:
			var h := state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-227.5,y,z),Vector3(-225.5,y,z)))
			record(not h.is_empty() and String(h.collider.name)=="BowlClosure",["H03 obstruction",y,z,h.get("collider")])
			held_barriers += 1
	var box := BoxShape3D.new()
	box.size = Vector3(4.8,2.1,2.0)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY,Vector3(-83.1,1.4,214.67))
	query.motion = Vector3(-4.2,0,.255)
	query.collision_mask = 1
	var motion := state.cast_motion(query)
	record(motion[0] < .98 and motion[0] > .25,["gate blocks full vehicle shape",motion])
	held_barriers += 1
	# Prove the closure result is tied to lock collision, not a different body.
	var gate_bodies: Array[Dictionary] = []
	for body0 in lock.find_children("LockedGateLeaf*","StaticBody3D",true,false):
		var body := body0 as StaticBody3D
		gate_bodies.append({"body":body,"layer":body.collision_layer})
		body.collision_layer = 0
	record(gate_bodies.size() > 0, "gate removal negative found leaves")
	await settle()
	var no_gate := state.cast_motion(query)
	record(no_gate[0] > .999,["negative removed gate lets test envelope through",no_gate])
	for row in gate_bodies:
		row.body.collision_layer = row.layer
	await settle()

func duplicate_negative(scene: Node3D, at: Vector2) -> void:
	var baseline := vertical(at)
	record(not baseline.is_empty(),"duplicate control baseline")
	if baseline.is_empty():
		return
	var marker := StaticBody3D.new()
	marker.name = "QA_InjectedDuplicate"
	var box := BoxShape3D.new()
	box.size = Vector3(0.15,.04,0.15)
	var shape := CollisionShape3D.new()
	shape.shape=box
	marker.add_child(shape)
	scene.add_child(marker)
	marker.global_position=Vector3(at.x,baseline.position.y-.0205,at.y)
	await settle()
	var found := sample(PackedVector2Array([at]))
	record(not found[0].is_empty() and found[0].overlap,"extra coincident floor is detected")
	marker.queue_free()
	await settle()
	record(not sample(PackedVector2Array([at]))[0].overlap,"valid floor not flagged after removal")

func _run() -> void:
	var points := point_cloud()
	var selected := String(ProjectSettings.get_setting("application/run/main_scene",""))
	record(selected == "res://main.tscn",["launch remains default",selected])
	var west := load_scene(WEST)
	if west == null: quit(1); return
	filter_art(west)
	await settle()
	var west_rows := sample(points.west)
	await drop(west)
	var yard := load_scene(YARD)
	if yard == null: quit(1); return
	filter_art(yard)
	var survey := yard.get_node("Y04Terrain")
	var apron := approach_cloud(survey.outline)
	var reserved := reserved_n04(survey.source)
	points.yard += apron + reserved
	approach_rays = apron.size()
	await settle()
	var yard_rows := sample(points.yard)
	await drop(yard)
	var joined := load_scene(JOINED)
	if joined == null: quit(1); return
	await settle()
	await closures(joined)
	filter_art(joined)
	await settle()
	compare(joined,points.west,west_rows,"K316/H07/E01 and macro control")
	compare(joined,points.yard,yard_rows,"Y04 floor and VA approach")
	for row in sample(reserved):
		record(not row.is_empty() and row.name == "MacroFormationCollision" and not row.overlap,
			["N04 protected setback remains uncut",row])
		reserved_n04_columns += 1
	await duplicate_negative(joined,Vector2(-111.23,218.82))
	print("R74_CLOSED_SECTORS_GATE ",JSON.stringify({"checks":checks,"first_failures":fails,"unique_comparable_columns":compared,
		"duplicate_columns":duplicate_columns,"max_height_drift_mm":max_drift*1000.0,
		"approach_probe_columns":approach_rays,"untouched_n04_columns":reserved_n04_columns,"barrier_probes":held_barriers,"default_opened":false}))
	quit(0 if fails.is_empty() else 1)
