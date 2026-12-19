extends SceneTree
## Exact published formation footprint only. No scene is mounted and no old
## empty native floor is inferred from the geometry.
func _initialize()->void:
	var packed:=load("res://examples/breakwater_r74/n05_stores_join/N05StoresJoinQA.tscn") as PackedScene
	var world:=packed.instantiate()
	var t:=world.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var evidence:Dictionary={}
	for k:Vector2i in t._batch_bins:
		for cut:Dictionary in t._batch_bins[k]:
			var unique_id:=str(cut.verts)
			if evidence.has(unique_id):continue
			var ring:Array=[]
			for v:Vector3 in cut.verts:ring.append([v.x,v.z])
			evidence[unique_id]=ring
	var selected:Dictionary={}
	for id:String in ["N05CampusVerge","N05StoresShedContinuous"]:
		if not t._batch_by_id.has(id):continue
		var row:Dictionary=t._batch_by_id[id]
		t._batch_bins={}
		var made:Dictionary=t._batch_build(row,Vector2(row.start_m,row.end_m))
		var real:Array=[]
		for cut:Dictionary in made.get("cuts",[]):
			# Every exported target polygon must be from the actual old cut
			# registry; re-evaluating the own row is only for attribution.
			if not evidence.has(str(cut.verts)):
				printerr("Published cut disagrees for ",id)
				world.free()
				quit(1)
				return
			real.append(evidence[str(cut.verts)])
		selected[id]=real
	print("N05_B03_OLD_CUTS "+JSON.stringify({"rejected":t.batch_rejected,"cuts_by_id":selected}))
	var code:=int(not t.batch_rejected.is_empty() or selected.size()!=2)
	world.free()
	quit(code)
