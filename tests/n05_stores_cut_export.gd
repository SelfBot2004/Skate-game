extends SceneTree
## Extract actual generated quads and cap footprints after native checks.
func _initialize()->void:
	var packed:=load("res://examples/breakwater_r74/n05_stores_join/N05StoresJoinQA.tscn") as PackedScene
	var scene:=packed.instantiate()
	var t:=scene.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var result:Dictionary={"cuts":[],"caps":[],"rejected":t.batch_rejected}
	var id:="N05StoresShedContinuous"
	if t._batch_by_id.has(id):
		var row:Dictionary=t._batch_by_id[id]
		t._batch_bins={}
		var draft:Dictionary=t._batch_build(row,Vector2(148.,177.))
		for cut:Dictionary in draft.get("cuts",[]):
			var ring:Array=[]
			for v:Vector3 in cut.verts:ring.append([v.x,v.z])
			result.cuts.append(ring)
		var h:=scene.get_node("RoadBatchHolds")
		for side:float in [-1.,1.]:
			var c:Dictionary=h._cap_spec(t,row,148. if side<0. else 177.,side,id)
			if c.is_empty():continue
			var fp:Array=[]
			for p:Vector2 in c.footprint:fp.append([p.x,p.y])
			result.caps.append(fp)
	print("N05_STORES_CUTS "+JSON.stringify(result))
	scene.free()
	quit(int(not result.rejected.is_empty() or result.cuts.is_empty() or result.caps.size()!=2))
