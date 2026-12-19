extends SceneTree
const T:=preload("res://examples/breakwater_r74/n06_j14_approach/n06_j14_terrain.gd")
const H:=preload("res://examples/breakwater_r74/n06_j14_approach/n06_j14_caps.gd")
const FILE:="res://examples/breakwater_r74/n06_j14_approach/N06J14WestApproachQA.tscn"
func ring(points:Variant)->Array:
	var a:Array=[]
	for p in points:
		if p is Vector3:a.append([p.x,p.z])
		else:a.append([p.x,p.y])
	return a
func _initialize()->void:
	var t:=T.new()
	var sc:=load(FILE) as PackedScene
	var cfg:=sc.get_state()
	for i in cfg.get_node_count():
		for j in cfg.get_node_property_count(i):
			if cfg.get_node_property_name(i,j)==&"batch_allows":
				t.batch_allows=cfg.get_node_property_value(i,j)
	t.grid=t.load_json(t.TERRAIN).grid
	t._batch_load()
	var row:Dictionary=t._batch_by_id.get(T.TARGET,{})
	var payload:Dictionary={"native_rejections":t.batch_rejected,"row_count":t._batch_by_id.size(),"cut_rings":[],"caps":[]}
	if row.is_empty() or not t.batch_rejected.is_empty():
		print("N06_PLAN_NATIVE "+JSON.stringify(payload))
		t.free();quit(1);return
	t._batch_bins={}
	var p:=t._batch_build(row,Vector2(row.start_m,row.end_m))
	var caps:=H.new()
	for tile in p.get("cuts",[]):payload.cut_rings.append(ring(tile.verts))
	for side:float in [-1.,1.]:
		var stop:=caps._cap_spec(t,row,row.start_m if side<0. else row.end_m,side,T.TARGET)
		if not stop.is_empty():
			payload.caps.append(ring(stop.footprint))
	print("N06_PLAN_NATIVE "+JSON.stringify(payload))
	var ok:bool=payload.caps.size()==2 and not payload.cut_rings.is_empty()
	caps.free();t.free()
	quit(0 if ok else 1)
