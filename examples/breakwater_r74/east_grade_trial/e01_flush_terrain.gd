extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
## Temporary sealed-lane trial: no change to the base road profile, reserved
## paths, buildings or connections. Only the approved E01 candidate varies.
const KEY := "E01FlushTest"
const FLUSH_EDGE := .13
const CAMBER := .02

func _batch_center(row: Dictionary, s: float) -> Vector3:
	var center := super._batch_center(row,s)
	if row.id!=KEY: return center
	var old_dir := super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	var right := Vector3(-old_dir.z,0.,old_dir.x).normalized()
	var shift := .08+.08*exp(-.5*pow((s-77.6)/2.8,2.))
	return center+right*shift

func _batch_y(row: Dictionary, s: float, u: float, span: Vector2) -> float:
	if row.id!=KEY: return super._batch_y(row,s,u,span)
	var w := _batch_half(row)
	var at := _batch_xz(row,s,u)
	var ground := macro_y(at)
	if absf(u)>=w: return ground
	var minus := macro_y(_batch_xz(row,s,-w))
	var plus := macro_y(_batch_xz(row,s,w))
	var crown := .5*(minus+plus)+w*CAMBER
	var paved := lerpf(crown,plus if u>=0. else minus,absf(u)/w)
	var end_blend := smoothstep(0.,N02_CAP_M,maxf(span.x-s,s-span.y))
	return lerpf(paved,ground,end_blend)

func _batch_build(row: Dictionary, span: Vector2) -> Dictionary:
	if row.id!=KEY: return super._batch_build(row,span)
	if row.road!="E01" or not span.is_equal_approx(Vector2(68.5,87.75)) or not is_equal_approx(float(row.width_m),7.30):
		return {}
	var w := _batch_half(row)
	# A 130 mm flush material transition on each side, with native Y at
	# every edge vertex. These regions are NOT kerbs or pedestrian ways.
	row.left_pave_m = w+FLUSH_EDGE
	row.right_pave_m = w+FLUSH_EDGE
	row.left_cut_m = w+FLUSH_EDGE
	row.right_cut_m = w+FLUSH_EDGE
	var offsets: Array[float] = [-w-FLUSH_EDGE,-w-.10,-w-.07,-w-.035,-w,-w*.5,-.24,0.,.24,w*.5,w,w+.035,w+.07,w+.10,w+FLUSH_EDGE]
	var layers: Array[int] = [0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	var rows := _batch_stations(row,span)
	var regions := {}
	var cuts: Array[Dictionary] = []
	for name: String in P75_REGIONS:
		regions[name] = {"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	for i in range(1,rows.size()):
		var a := rows[i-1]
		var b := rows[i]
		var ring: Array = [_batch_xyz(row,a,w+FLUSH_EDGE,span),_batch_xyz(row,a,-w-FLUSH_EDGE,span),
			_batch_xyz(row,b,-w-FLUSH_EDGE,span),_batch_xyz(row,b,w+FLUSH_EDGE,span)]
		if not _is_convex(ring):
			ring.reverse()
			if not _is_convex(ring): return {}
		var outline := PackedVector2Array()
		for pt: Vector3 in ring: outline.append(Vector2(pt.x,pt.z))
		var bounds := _poly_box(ring)
		if not _batch_cut_clear("E01",bounds,outline): return {}
		cuts.append({"verts":ring,"bounds":bounds})
		for j in offsets.size()-1:
			var u := offsets[j]
			var v := offsets[j+1]
			var p := _batch_xyz(row,a,u,span)
			var q := _batch_xyz(row,b,u,span)
			var r := _batch_xyz(row,b,v,span)
			var z := _batch_xyz(row,a,v,span)
			var region := 7 if a<span.x or b>span.y else layers[j]
			var data: Dictionary = regions[P75_REGIONS[region]]
			if (r-p).cross(q-p).y>0.:
				data.faces.append_array([p,q,r,p,r,z])
				data.coords.append_array([Vector2(a,u),Vector2(b,u),Vector2(b,v),Vector2(a,u),Vector2(b,v),Vector2(a,v)])
			else:
				data.faces.append_array([p,r,q,p,z,r])
				data.coords.append_array([Vector2(a,u),Vector2(b,v),Vector2(b,u),Vector2(a,u),Vector2(a,v),Vector2(b,v)])
	return {"parts":regions,"cuts":cuts}
