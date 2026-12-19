extends SceneTree
## Invalid-span negative controls run against the same native scene as review.
const PREV := "res://examples/breakwater_r74/BreakwaterR74E02QA.tscn"
const NEW := "res://examples/breakwater_r74/BreakwaterR74N03QA.tscn"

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
	var defaults: Array[Vector2] = [Vector2(42,107),Vector2(118,132),Vector2(195,247),Vector2(348,384),Vector2(429,496)]
	var crosses_pc47:=defaults.duplicate()
	crosses_pc47[0]=Vector2(42,114)
	var infringes_p03:=defaults.duplicate()
	infringes_p03[2]=Vector2(195,300)
	var into_j04:=defaults.duplicate()
	into_j04[0]=Vector2(2,107)
	var attempts: Array = [["reserved PC47",crosses_pc47],["P03 and skate corridor",infringes_p03],["J04",into_j04]]
	for row:Array in attempts:
		var scene:=newer.instantiate()
		var terrain:=scene.get_node("R74Terrain") as Node3D
		var proposed: Array[Vector2] = []
		proposed.assign(row[1])
		terrain.set("n03_spans",proposed)
		root.add_child(scene)
		await pause()
		var matches:=face_cache(terrain)==prior
		var no_road:=not bool(terrain.get("n03_installed"))
		var no_barrier:=scene.get_tree().get_nodes_in_group("n03_terminal_guard").is_empty()
		all_good=all_good and matches and no_road and no_barrier
		result.append({"attempt":row[0],"all_old_concave_faces_exact":matches,"no_road":no_road,"no_gate":no_barrier})
		scene.free()
		await process_frame
	print("N03_DECLINE ",JSON.stringify({"passed":all_good,"prior_concave_bodies":prior.size(),"tested_cases":result}))
	quit(0 if all_good else 1)
