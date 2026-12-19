extends SceneTree
## Replay the actual generator with all existing admission rules, then
## export exact accepted cut quads for independent polygon union checks.
func _initialize()->void:
	var packed:=load("res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn") as PackedScene
	var scene:=packed.instantiate()
	var t:=scene.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var output:Dictionary={}
	for id:String in t.N03_APPROACHES:
		if not t._batch_by_id.has(id):continue
		var row:Dictionary=t._batch_by_id[id]
		var span:Vector2=t.N03_APPROACHES[id][0]
		t._batch_bins={}
		var cuts:Array=t._batch_build(row,span).cuts
		var rings:Array=[]
		for cut:Dictionary in cuts:
			var ring:Array=[]
			for v:Vector3 in cut.verts:ring.append([v.x,v.z])
			rings.append(ring)
		output[id]=rings
	var correct:bool=output.size()==t.N03_APPROACHES.size() and t.batch_rejected.is_empty()
	print("N03_COMPACT_CUTS "+JSON.stringify({"cuts":output,"rejected":t.batch_rejected}))
	scene.free()
	quit(int(not correct))
