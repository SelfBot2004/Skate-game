extends SceneTree
## Verify the N04 basin's unchanged reservation prevents joining its middle arms.
const Terrain := preload("res://examples/breakwater_r74/terrain/n04_basin_terrain.gd")
const JOIN := Vector2(35.,110.)
func _initialize() -> void:
	run.call_deferred()

func prep():
	var n := Terrain.new()
	n.grid=n.load_json(n.TERRAIN).grid
	return n

func run() -> void:
	var old=prep()
	var original_ok:bool=old._basin_prepare(old._basin_road_configuration())
	var accepted:Array[bool]=[]
	for span:Vector2 in old.n04_spans:
		accepted.append(not old._basin_build(span).is_empty())
	old.free()
	var n=prep()
	n.n04_spans.assign([Vector2(17.,26.),JOIN,Vector2(139.,165.)])
	var config:Dictionary=n._basin_road_configuration()
	# An isolated input, not alternate runtime geometry or production config.
	config.prefixes=["N04Arm1","N04TestJoin","N04Arm4"]
	var prepare_ok:bool=n._basin_prepare(config)
	var branch_declines:bool=n._basin_build(JOIN).is_empty()
	var access:Array=[]
	for group in n.load_json(n.N04_ACCESS).values():
		if not group is Array:continue
		for item in group:
			if item is Dictionary and item.get("id")=="VA-Y04":
				access=item.points
	if access.size()!=2:quit(2);return
	var line:=PackedVector2Array()
	for xy:Array in access:line.append(Vector2(xy[0],xy[1]))
	var exact := Geometry2D.offset_polyline(line,3.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)[0]
	var breaks:Array[float]=n._basin_stations(JOIN)
	var hit:=Vector2.ZERO
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var slab:=PackedVector2Array([
			n._basin_xz(a,n._basin_cut(a,1.)),n._basin_xz(a,-n._basin_cut(a,-1.)),
			n._basin_xz(b,-n._basin_cut(b,-1.)),n._basin_xz(b,n._basin_cut(b,1.))])
		if not Geometry2D.intersect_polygons(slab,exact).is_empty():
			hit=Vector2(a,b)
			break
	n.free()
	var ok:=original_ok and not accepted.has(false) and prepare_ok and branch_declines and absf(hit.x-67.)<.001
	print("N04_MIDDLE_JOIN_DECLINED ", JSON.stringify({
		"passed":ok,"original_spans_build":accepted,"accepted_register":prepare_ok,
		"join_rejected":branch_declines,"protected_corridor":"VA-Y04",
		"first_cut_overlapping_access_s":[hit.x,hit.y]}))
	quit(0 if ok else 2)
