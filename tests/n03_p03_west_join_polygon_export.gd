extends SceneTree
const OLD:="res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn"
const NEW:="res://examples/breakwater_r74/n03_p03_west_join/N03P03WestJoinQA.tscn"
func accepted_cuts(path:String,ids:PackedStringArray)->Dictionary:
	var scene:Node=(load(path) as PackedScene).instantiate()
	var t:=scene.get_node("R74Terrain")
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var output:Dictionary={}
	for id:String in ids:
		if not t._batch_by_id.has(id):continue
		var row:Dictionary=t._batch_by_id[id]
		t._batch_bins={}
		var result:Dictionary=t._batch_build(row,Vector2(row.start_m,row.end_m))
		if not result.has("cuts"):continue
		var rings:Array=[]
		for c:Dictionary in result.cuts:
			var ring:Array=[]
			for q:Vector3 in c.verts:ring.append([q.x,q.z])
			rings.append(ring)
		output[id]=rings
	var full:= {"cuts":output,"rejected":t.batch_rejected}
	scene.free()
	return full

func _initialize()->void:
	var known:=accepted_cuts(OLD,PackedStringArray(["NorthServiceN03S27775","N03CompactP03Approach"]))
	var new:=accepted_cuts(NEW,PackedStringArray(["N03P03WestJoin"]))
	print("N03_P03_WEST_JOIN_CUTS "+JSON.stringify({"old":known,"new":new}))
	quit(0 if known.cuts.size()==2 and new.cuts.size()==1 and known.rejected.is_empty() and new.rejected.is_empty() else 1)
