extends SceneTree
## Invalid-span negative controls run against the same native scene as review.
const PREV := "res://examples/breakwater_r74/BreakwaterR74N03QA.tscn"
const NEW := "res://examples/breakwater_r74/BreakwaterR74N04QA.tscn"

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
	var defaults: Array[Vector2] = [Vector2(17,26),Vector2(35,65),Vector2(76,110),Vector2(139,165)]
	var crosses_pc20:=defaults.duplicate()
	crosses_pc20[0]=Vector2(7,26)
	var infringes_y05:=defaults.duplicate()
	infringes_y05[2]=Vector2(76,127)
	var into_j08:=defaults.duplicate()
	into_j08[3]=Vector2(139,178)
	var attempts: Array = [["PC20/PC30",crosses_pc20],["Y05 side and WST reservations",infringes_y05],["J08",into_j08]]
	for row:Array in attempts:
		var scene:=newer.instantiate()
		var terrain:=scene.get_node("R74Terrain") as Node3D
		var proposed: Array[Vector2] = []
		proposed.assign(row[1])
		terrain.set("n04_spans",proposed)
		root.add_child(scene)
		await pause()
		var matches:=face_cache(terrain)==prior
		var no_road:=not bool(terrain.get("n04_installed"))
		var no_barrier:=scene.get_tree().get_nodes_in_group("n04_terminal_guard").is_empty()
		all_good=all_good and matches and no_road and no_barrier
		result.append({"attempt":row[0],"all_old_concave_faces_exact":matches,"no_road":no_road,"no_gate":no_barrier})
		scene.free()
		await process_frame
	print("N04_DECLINE ",JSON.stringify({"passed":all_good,"prior_concave_bodies":prior.size(),"tested_cases":result}))
	quit(0 if all_good else 1)
