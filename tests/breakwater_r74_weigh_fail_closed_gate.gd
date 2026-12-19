extends SceneTree
const Old := preload("res://examples/breakwater_r74/BreakwaterR74N02QA.tscn")
const Bad := preload("res://tests/ForceInvalidWeighQA.tscn")
func _initialize()->void: run.call_deferred()
func run()->void:
	var old := Old.instantiate()
	root.add_child(old)
	for i in 5: await physics_frame
	var exact: PackedVector3Array = old.get_node("R74Terrain").faces.duplicate()
	old.queue_free()
	for i in 2: await physics_frame
	var q := Bad.instantiate()
	root.add_child(q)
	for i in 5: await physics_frame
	var t := q.get_node("R74Terrain")
	var ok:bool=t.generated and t.n02_installed and not t.weighbridge_installed and t.faces==exact
	print(JSON.stringify({"same_old_macro":ok,"macro_triangles":exact.size()/3,"failed_yard_did_not_emit":t.get_node_or_null("Y08WeighDeck")==null}))
	quit(0 if ok else 1)
