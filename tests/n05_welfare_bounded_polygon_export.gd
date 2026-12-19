extends SceneTree
## Export exact emitted cut vertices before macro tessellation; no gameplay claims.
func _initialize()->void:
	var p:=load("res://examples/breakwater_r74/n05_welfare_bounded/BreakwaterN05WelfareBoundedQA.tscn") as PackedScene
	var scene:=p.instantiate()
	var t:=scene.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var result:Dictionary={}
	for id:String in t.CANDIDATES:
		if not t._batch_by_id.has(id):continue
		var row:Dictionary=t._batch_by_id[id]
		var span:Vector2=t.CANDIDATES[id]
		# Regenerate only this already accepted cut, without collision against
		# the original occupied cut cells, to export its actual quads.
		t._batch_bins={}
		var cuts:Array=t._batch_build(row,span).cuts
		var rings:Array=[]
		for cut:Dictionary in cuts:
			var ring:Array=[]
			for v:Vector3 in cut.verts:ring.append([v.x,v.z])
			rings.append(ring)
		result[id]=rings
	print("N05_CUTS "+JSON.stringify({"cuts":result,"rejected":t.batch_rejected}))
	var ok:bool = result.size() == t.CANDIDATES.size()
	scene.free()
	quit(int(not ok))
