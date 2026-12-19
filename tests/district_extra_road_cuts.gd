extends SceneTree
const RoadTerrain:=preload("res://examples/breakwater_r74/district_extra_roads/extra_roads_terrain.gd")
func _initialize()->void:
	# Use the exact terrain implementation and mounted manifest order without
	# instantiating unrelated decorative/collision scene parts for cut export.
	var t:=RoadTerrain.new()
	t.batch_allows=PackedStringArray([
		"res://examples/breakwater_r74/road_batch/connectors_spans.json",
		"res://examples/breakwater_r74/road_batch/east_spans.json",
		"res://examples/breakwater_r74/road_batch/industrial_spans.json",
		"res://examples/breakwater_r74/road_batch/north_spans.json",
		"res://examples/breakwater_r74/road_batch/south_spans.json",
		"res://examples/breakwater_r74/road_batch/north_service_phase2.json",
		"res://examples/breakwater_r74/road_batch_followup/east_spans.json",
	])
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var rings:Dictionary={}
	for id:String in t.DISTRICT_RULES:
		if not t._batch_by_id.has(id):continue
		var row:Dictionary=t._batch_by_id[id]
		var span:Vector2=t.DISTRICT_RULES[id].bounds
		t._batch_bins={}
		var hit:Dictionary=t._batch_build(row,span)
		if hit.is_empty():continue
		var all:Array=[]
		for cut:Dictionary in hit.cuts:
			var p:Array=[]
			for v:Vector3 in cut.verts:p.append([v.x,v.z])
			all.append(p)
		rings[id]=all
	var ok:bool=rings.size()==t.DISTRICT_RULES.size() and t.batch_rejected.is_empty()
	print("DISTRICT_EXTRA_CUTS "+JSON.stringify({"cuts":rings,"retained_approved":t._batch_by_id.size()-rings.size(),
		"new_approved":rings.size(),"rejected":t.batch_rejected,"pass":ok}))
	t.free()
	quit(0 if ok else 1)
