extends "res://tests/n05_welfare_bounded_gate.gd"
## Same exact loaded baseline twice; no alternate terrain or geometry changes.
func candidate_scene()->String:
	return baseline_scene()

func retained_span_ids()->Dictionary:
	return {}

func test_manifest_paths()->PackedStringArray:
	return PackedStringArray()

func run()->void:
	var input:=load(baseline_scene()) as PackedScene
	var all_digests:Array[Dictionary]=[]
	for _i:int in 2:
		var scene:=input.instantiate() as Node3D
		root.add_child(scene)
		for _j:int in 12:await physics_frame
		all_digests.append(geometry(scene))
		scene.free()
	var before:=all_digests[0]
	var after:=all_digests[1]
	for key:String in before:
		check(after.has(key) and before[key]==after[key],["repeat baseline exact collider unchanged",key])
	check(before.size()==after.size(),"baseline control inventory cardinality")
	print("N05_REPEAT_BASELINE ",JSON.stringify({"shapes":before.size(),"checks":checks,"errors":errors}))
	quit(int(not errors.is_empty()))
