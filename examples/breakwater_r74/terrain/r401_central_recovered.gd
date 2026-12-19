extends "res://examples/breakwater_r74/terrain/n04_basin_terrain.gd"
## Closed central industrial spine; uses survey profile and keeps adjacent holds.
const R401Central_PREFIXES := ["R401Central"]
var r401_central_spans: Array[Vector2] = [Vector2(220.25,231.75)]
var r401_central_installed := false
var _r401_central_profile: Array = []
var _r401_central_examined := false
var _r401_central_cuts: Array[Dictionary] = []
var _r401_central_bounds := Rect2()
var _r401_central_parts: Array[Dictionary] = []
var _r401_central_reservations: Array[Dictionary] = []

func _closed_half_width() -> float:
	return n02_half_width_m

func _closed_pave_half() -> float:
	return n02_pave_half_m

func _closed_cut_half() -> float:
	return n02_cut_half_m

# A join preview can preserve one half of the road formation while
# independently pinching the other side around a fixed obstruction.
func _closed_pave_half_at(_s:float,_side:float) -> float:
	return _closed_pave_half()

func _closed_cut_half_at(_s:float,_side:float) -> float:
	return _closed_cut_half()

func _closed_paving_prefix(i:int) -> String:
	return R401Central_PREFIXES[i]

func _ready() -> void:
	super._ready()
	if not generated or _r401_central_parts.size() != 1 or _r401_central_cuts.is_empty():
		return
	for i in _r401_central_parts.size():
		for part: String in P75_REGIONS:
			var name: String = _closed_paving_prefix(i)+part
			_emit_n02_part(name,_r401_central_parts[i][part])
			if part == "Carriageway":
				get_node(name).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["r401_central_closed_span_m"] = 11.5
	r401_central_installed = true

func r401_central_surface_y(s:float,u:float)->float:
	if _r401_central_profile.is_empty() or r401_central_spans.is_empty():
		return macro_y(_r401_central_xz(s,u))
	var span := r401_central_spans[0]
	for candidate: Vector2 in r401_central_spans:
		if absf(s-(candidate.x+candidate.y)*.5) < absf(s-(span.x+span.y)*.5):
			span = candidate
	return _r401_central_surface_span(s,u,span)

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _r401_central_examined:
		_r401_central_examined = true
		if _r401_central_prepare():
			var temporary: Array[Dictionary] = []
			var cuts: Array[Dictionary] = []
			for span: Vector2 in r401_central_spans:
				var proposal := _r401_central_build(span)
				if proposal.is_empty():
					break
				temporary.append(proposal.parts)
				cuts.append_array(proposal.cuts)
			if temporary.size() == r401_central_spans.size() and not cuts.is_empty():
				_r401_central_parts = temporary
				_r401_central_cuts = cuts
				_r401_central_bounds = cuts[0].bounds
				for each: Dictionary in cuts:
					_r401_central_bounds = _r401_central_bounds.merge(each.bounds)
	return _r401_central_apply_cuts(out,cell)

func _r401_central_prepare() -> bool:
	if r401_central_spans != [Vector2(220.25,231.75)] or not is_equal_approx(_closed_half_width(),3.65) or not is_equal_approx(_closed_cut_half(),6.26):
		return false
	var planned := false
	var route_guards := 0
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id=="R401":
			planned=is_equal_approx(float(rec.width),7.3)
		if rec.id not in ["K5-03","K5-04","R403"]:continue
		var points := PackedVector2Array()
		for xy:Array in rec.points:
			points.append(Vector2(xy[0],xy[1]))
		var offset := Geometry2D.offset_polyline(points,float(rec.width)*.5+.25,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
		if offset.is_empty():return false
		for p:PackedVector2Array in offset:
			_r401_central_add_exclusion(p)
		route_guards+=1
	if not planned or route_guards!=3:return false
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="R401": _r401_central_profile=rec.stations_m_x_z_y
	if _r401_central_profile.size()<2:return false
	var traffic:=load_json(P75_TRAFFIC)
	var hold_witnesses := 0
	var crossing_witness := false
	for rec:Dictionary in traffic.get("roads",[]):
		if rec.road!="R401" or not is_equal_approx(float(rec.width_m),7.3):continue
		for sec:Dictionary in rec.sections:
			if sec.type!="hold":continue
			var lo:=float(sec.from_m)
			var hi:=float(sec.to_m)
			if lo<233. and hi>219.:return false
			if (hi>212. and hi<214.) or (lo>234. and lo<236.):hold_witnesses+=1
	for rec:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.road!="R401" or rec.id!="PC41":continue
		if rec.ends.is_empty():return false
		for line:Array in rec.ends:
			var pts:=PackedVector2Array()
			for p:Array in line:pts.append(Vector2(p[0],p[1]))
			var offset:=Geometry2D.offset_polyline(pts,6.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
			if offset.is_empty():return false
			for p:PackedVector2Array in offset:_r401_central_add_exclusion(p)
		crossing_witness=true
	return hold_witnesses==2 and crossing_witness

func _r401_central_add_exclusion(points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p: Vector2 in points: bounds = bounds.expand(p)
	_r401_central_reservations.append({"points":points,"bounds":bounds})

func r401_central_center_at(s:float) -> Vector3:
	if _r401_central_profile.size()<2:
		return Vector3.ZERO
	for i in range(1,_r401_central_profile.size()):
		var a:Array = _r401_central_profile[i-1]
		var b:Array = _r401_central_profile[i]
		if s<=float(b[0]) or i==_r401_central_profile.size()-1:
			var span := float(b[0])-float(a[0])
			var t:=clampf((s-float(a[0]))/span,0.,1.)
			var p:=Vector2(a[1],a[2])
			var q:=Vector2(b[1],b[2])
			var prev: Array=_r401_central_profile[maxi(0,i-2)]
			var next: Array=_r401_central_profile[mini(i+1,_r401_central_profile.size()-1)]
			var da: Vector2=(q-Vector2(prev[1],prev[2]))*span/(float(b[0])-float(prev[0]))
			var db: Vector2=(Vector2(next[1],next[2])-p)*span/(float(next[0])-float(a[0]))
			var v: Vector2 = (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*da+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*db
			return Vector3(v.x,lerpf(float(a[3]),float(b[3]),t),v.y)
	return Vector3.ZERO

func r401_central_right_at(s:float)->Vector2:
	var v := r401_central_center_at(s+.12)-r401_central_center_at(s-.12)
	return Vector2(-v.z,v.x).normalized()

func _r401_central_xz(s:float,u:float)->Vector2:
	var c:=r401_central_center_at(s)
	return Vector2(c.x,c.z)+r401_central_right_at(s)*u

func _r401_central_surface_span(s:float,u:float,span:Vector2)->float:
	var a:=absf(u)
	var edge:=r401_central_center_at(s).y-_n02_crown_at(_closed_half_width())
	var apron:=_closed_pave_half_at(s,signf(u))
	var at:=_r401_central_xz(s,u)
	var floor_y:=0.
	if a <= _closed_half_width():
		floor_y=r401_central_center_at(s).y-_n02_crown_at(a)
	elif a<=_closed_half_width()+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-_closed_half_width())/N02_TOE_M
	elif a<=_closed_half_width()+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-_closed_half_width()-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-_closed_half_width()-N02_KERB_M)*N02_SUPELEV
		var extent:=_closed_cut_half_at(s,signf(u))
		floor_y=lerpf(apron_y,macro_y(_r401_central_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(span.x-s,s-span.y)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _r401_central_stations(span:Vector2) -> Array[float]:
	var breaks: Array[float]=[]
	var lo:=span.x-N02_CAP_M
	var hi:=span.y+N02_CAP_M
	var list: Array[float]=[lo,span.x,span.y,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for i in range(1,10):
		list.append(lo+float(i)*.125)
		list.append(hi-float(i)*.125)
	for row:Array in _r401_central_profile:
		var at:=float(row[0])
		if lo<at and at<hi: list.append(at)
	list.sort()
	for s in list:
		if breaks.is_empty() or s-breaks[-1]>.0001: breaks.append(s)
	var raster_breaks: Array[float]=[]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		for side:float in [-1.,1.]:
			var p:=_r401_central_xz(a,side*_closed_cut_half_at(a,side))
			var q:=_r401_central_xz(b,side*_closed_cut_half_at(b,side))
			for triple in [[p.x,q.x,grid.x_origin],[p.y,q.y,grid.z_origin],[p.x+p.y,q.x+q.y,grid.x_origin+grid.z_origin]]:
				var x0:=float(triple[0])
				var x1:=float(triple[1])
				var o:=float(triple[2])
				var step:=float(grid.step)
				if absf(x1-x0)<.00001: continue
				for i0 in range(floori((minf(x0,x1)-o)/step)+1,ceili((maxf(x0,x1)-o)/step)):
					raster_breaks.append(lerpf(a,b,inverse_lerp(x0,x1,o+float(i0)*step)))
	# Preserve nominal ends, centre grade pins and regular paving rows,
	# then add edge raster breaks unless they form a sub-10mm needle.
	# An almost coincident break causes poor concave ray conditioning
	# on otherwise metre-wide longitudinal triangles.
	for s in raster_breaks:
		var too_close := false
		for prior in breaks:
			if absf(prior-s)<.010:
				too_close = true
				break
		if not too_close: breaks.append(s)
	breaks.sort()
	return breaks

func _r401_central_xyz(s:float,u:float,span:Vector2)->Vector3:
	var p:=_r401_central_xz(s,u)
	return Vector3(p.x,_r401_central_surface_span(s,u,span),p.y)

func _r401_central_build(span:Vector2) -> Dictionary:
	var breaks := _r401_central_stations(span)
	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=_closed_half_width()
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=_closed_cut_half_at(a,1.)
		var cb:=_closed_cut_half_at(b,1.)
		var ap:=_closed_pave_half_at(a,1.)
		var bp:=_closed_pave_half_at(b,1.)
		var left_a:=_closed_cut_half_at(a,-1.)
		var left_b:=_closed_cut_half_at(b,-1.)
		var ax: Array[float]=[-left_a,-_closed_pave_half_at(a,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-left_b,-_closed_pave_half_at(b,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_r401_central_xyz(a,ca,span),_r401_central_xyz(a,-left_a,span),_r401_central_xyz(b,-left_b,span),_r401_central_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut: contour.append(Vector2(point.x,point.z))
		var bounds := _poly_box(cut)
		for protected: Dictionary in _r401_central_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				return {}
		cuts.append({"verts":cut,"bounds":bounds})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_r401_central_xyz(a,au0,span)
			var pb:=_r401_central_xyz(b,bu0,span)
			var pc:=_r401_central_xyz(b,bu1,span)
			var pd:=_r401_central_xyz(a,au1,span)
			var qa:=Vector2(a,au0)
			var qb:=Vector2(b,bu0)
			var qc:=Vector2(b,bu1)
			var qd:=Vector2(a,au1)
			if (pc-pa).cross(pb-pa).y>0.:
				part.faces.append_array([pa,pb,pc,pa,pc,pd])
				part.coords.append_array([qa,qb,qc,qa,qc,qd])
			else:
				part.faces.append_array([pa,pc,pb,pa,pd,pc])
				part.coords.append_array([qa,qc,qb,qa,qd,qc])
	return {"parts":pieces,"cuts":cuts}

func _r401_central_apply_cuts(polys:Array,cell:Rect2)->Array:
	if _r401_central_cuts.is_empty() or not _r401_central_bounds.intersects(cell,true):
		return polys
	var out := polys
	for data in _r401_central_cuts:
		var bounds:Rect2 = data.bounds
		if not bounds.intersects(cell,true): continue
		var next: Array=[]
		for poly in out:
			if poly.size()<3 or not bounds.intersects(_poly_box(poly)):
				next.append(poly)
				continue
			var inside: Array=poly
			var outside: Array=[]
			for k in 4:
				var a:Vector3=data.verts[k]
				var b:Vector3=data.verts[(k+1)%4]
				var extra:=_clip_line(inside,a,b,-1.)
				if _has_area(extra): outside.append(extra)
				inside=_clip_line(inside,a,b,1.)
				if inside.size()<3: break
			if _has_area(inside): next.append_array(outside)
			else: next.append(poly)
		out=next
	return out
