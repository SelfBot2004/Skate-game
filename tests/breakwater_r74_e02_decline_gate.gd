extends SceneTree
## Invalid-span negative controls run against the same native scene as review.
const PREV := "res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn"
const NEW := "res://examples/breakwater_r74/BreakwaterR74E02QA.tscn"

func _initialize()->void:
	run.call_deferred()

func pause() -> void:
	for step in 9:
		await physics_frame
		await process_frame

func face_cache(t: Node3D)->Dictionary:
	var result: Dictionary = {}
	for body in t.find_children("*","StaticBody3D",true,false):
		for child in body.find_children("*","CollisionShape3D",false,false):
			if child.shape is ConcavePolygonShape3D:
				var shape := child.shape as ConcavePolygonShape3D
				result[str(t.get_path_to(body))]=shape.get_faces()
	return result

func run()->void:
	var older:=load(PREV) as PackedScene
	var newer:=load(NEW) as PackedScene
	if older==null or newer==null:quit(2);return
	var old:=older.instantiate()
	root.add_child(old)
	await pause()
	var prior:=face_cache(old.get_node("R74Terrain") as Node3D)
	old.free()
	if prior.is_empty():
		push_error("Cannot fingerprint the previous terrain")
		quit(2)
		return
	var all_good:=true
	var result:Array=[]
	var attempts: Array = [
		["J17", [Vector2(8,52),Vector2(96,145)]],
		["WST15 and other held mid-line reservations",[Vector2(52,145),Vector2(148,149)]],
		["J18",[Vector2(52,79),Vector2(96,160)]]
	]
	for row:Array in attempts:
		var scene:=newer.instantiate()
		var terrain:=scene.get_node("R74Terrain") as Node3D
		var proposed: Array[Vector2] = []
		proposed.assign(row[1])
		terrain.set("e02_spans",proposed)
		root.add_child(scene)
		await pause()
		var matches:=face_cache(terrain)==prior
		var no_road:=not bool(terrain.get("e02_installed"))
		var no_barrier:=scene.get_tree().get_nodes_in_group("e02_terminal_guard").is_empty()
		all_good=all_good and matches and no_road and no_barrier
		result.append({"attempt":row[0],"all_old_concave_faces_exact":matches,"no_road":no_road,"no_gate":no_barrier})
		scene.free()
		await process_frame
	print("E02_DECLINE ",JSON.stringify({"passed":all_good,"prior_concave_bodies":prior.size(),"tested_cases":result}))
	quit(0 if all_good else 1)
