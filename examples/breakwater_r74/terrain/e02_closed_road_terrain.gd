extends "res://examples/breakwater_r74/terrain/n02_east_terrain.gd"
## Staged freight spine. E02 profile is separate; inherited N02 sampling/data remain untouched.
const E02_PREFIXES := ["E02South","E02North"]
var e02_spans: Array[Vector2] = [Vector2(52.,79.),Vector2(96.,145.)]
var e02_installed := false
var _e02_profile: Array = []
var _e02_examined := false
var _e02_cuts: Array[Dictionary] = []
var _e02_bounds := Rect2()
var _e02_parts: Array[Dictionary] = []
var _e02_reservations: Array[Dictionary] = []

func _e02_prefixes() -> Array:
	return E02_PREFIXES

func _e02_trial_single() -> bool:
	return false

func _ready() -> void:
	super._ready()
	if not generated or _e02_parts.size() != _e02_prefixes().size() or _e02_cuts.is_empty():
		return
	for i in _e02_parts.size():
		for part: String in P75_REGIONS:
			var name: String = str(_e02_prefixes()[i])+part
			_emit_n02_part(name,_e02_parts[i][part])
			if part == "Carriageway":
				get_node(name).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["e02_closed_span_m"] = _e02_span_length()
	e02_installed = true

func _e02_span_length() -> float:
	var distance := 0.
	for span: Vector2 in e02_spans:
		distance += span.y-span.x
	return distance

func e02_surface_y(s:float,u:float)->float:
	if _e02_profile.is_empty() or e02_spans.is_empty():
		return macro_y(_e02_xz(s,u))
	var span := e02_spans[0]
	for candidate: Vector2 in e02_spans:
		if absf(s-(candidate.x+candidate.y)*.5) < absf(s-(span.x+span.y)*.5):
			span = candidate
	return _e02_surface_span(s,u,span)

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _e02_examined:
		_e02_examined = true
		if _e02_prepare():
			var temporary: Array[Dictionary] = []
			var cuts: Array[Dictionary] = []
			for span: Vector2 in e02_spans:
				var proposal := _e02_build(span)
				if proposal.is_empty():
					break
				temporary.append(proposal.parts)
				cuts.append_array(proposal.cuts)
			if temporary.size() == e02_spans.size() and not cuts.is_empty():
				_e02_parts = temporary
				_e02_cuts = cuts
				_e02_bounds = cuts[0].bounds
				for each: Dictionary in cuts:
					_e02_bounds = _e02_bounds.merge(each.bounds)
	return _e02_apply_cuts(out,cell)

func _e02_prepare() -> bool:
	if (e02_spans != [Vector2(52.,145.)] if _e02_trial_single() else e02_spans.size() != 2) or not is_equal_approx(n02_half_width_m,3.65):
		return false
	var traffic := load_json(P75_TRAFFIC)
	var matches := {}
	var holds: Array[Vector2] = []
	for rec: Dictionary in traffic.get("junctions",[]):
		if rec.id in ["J07","J17","J18"] and rec.get("roads",[]).has("E02"):
			matches[rec.id] = true
	for rec: Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.id in ["PC03","PC35"] and rec.get("road") == "E02":
			matches[rec.id] = true
			if _e02_trial_single():
				for seg: Array in rec.ends:
					var endpoints := PackedVector2Array()
					for xy: Array in seg: endpoints.append(Vector2(xy[0],xy[1]))
					for ring: PackedVector2Array in Geometry2D.offset_polyline(endpoints,6.,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
						_e02_add_exclusion(ring)
	for rec: Dictionary in traffic.get("roads",[]):
		if rec.road == "E02" and is_equal_approx(float(rec.width_m),7.3):
			for part: Dictionary in rec.sections:
				if part.type == "hold":
					holds.append(Vector2(part.from_m,part.to_m))
	if matches.size() != 5 or holds.size() != 4:
		return false
	# Both proposed welds must stay wholly inside the open register interval between junction holds.
	for span: Vector2 in e02_spans:
		if span.x >= span.y or span.x-N02_CAP_M <= 49.063 or span.y+N02_CAP_M >= 153.68:
			return false
		for hold: Vector2 in holds:
			if span.x-N02_CAP_M < hold.y and span.y+N02_CAP_M > hold.x:
				return false
	if not _e02_trial_single() and e02_spans[0].y+N02_CAP_M >= e02_spans[1].x-N02_CAP_M:
		return false
	for rec: Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id == "E02":
			_e02_profile = rec.stations_m_x_z_y
	for rec: Dictionary in load_json(OVERLAY).get("terrain_profile_overrides",[]):
		if rec.id == "E02":
			_e02_profile = rec.stations_m_x_z_y
	if _e02_profile.size() < 2:
		return false
	var previous := -INF
	for row: Array in _e02_profile:
		if row.size() != 4 or float(row[0]) <= previous:
			return false
		for v in row:
			if not is_finite(float(v)): return false
		previous = float(row[0])
	var witnessed := {}
	for rec: Dictionary in load_json(PLAN).get("items",[]):
		if rec.id == "WST15" and rec.get("bounds") == [28.,47.,34.,56.]:
			var r := PackedVector2Array([Vector2(28,47),Vector2(34,47),Vector2(34,56),Vector2(28,56)])
			_e02_add_exclusion(r)
			witnessed.WST15 = true
		if rec.id in ["E03","E05","ENV-RT15","ENV-RT24"]:
			var path := PackedVector2Array()
			for p: Array in rec.get("points",[]): path.append(Vector2(p[0],p[1]))
			if path.size()<2: return false
			for outline: PackedVector2Array in Geometry2D.offset_polyline(path,float(rec.width)*.5,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
				_e02_add_exclusion(outline)
				witnessed[rec.id] = true
	return witnessed.size() == 5

func _e02_add_exclusion(points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p: Vector2 in points: bounds = bounds.expand(p)
	_e02_reservations.append({"points":points,"bounds":bounds})

func e02_center_at(s:float) -> Vector3:
	if _e02_profile.size()<2:
		return Vector3.ZERO
	for i in range(1,_e02_profile.size()):
		var a:Array = _e02_profile[i-1]
		var b:Array = _e02_profile[i]
		if s<=float(b[0]) or i==_e02_profile.size()-1:
			var span := float(b[0])-float(a[0])
			var t:=clampf((s-float(a[0]))/span,0.,1.)
			var p:=Vector2(a[1],a[2])
			var q:=Vector2(b[1],b[2])
			var prev: Array=_e02_profile[maxi(0,i-2)]
			var next: Array=_e02_profile[mini(i+1,_e02_profile.size()-1)]
			var da: Vector2=(q-Vector2(prev[1],prev[2]))*span/(float(b[0])-float(prev[0]))
			var db: Vector2=(Vector2(next[1],next[2])-p)*span/(float(next[0])-float(a[0]))
			var v: Vector2 = (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*da+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*db
			return Vector3(v.x,lerpf(float(a[3]),float(b[3]),t),v.y)
	return Vector3.ZERO

func e02_right_at(s:float)->Vector2:
	var v := e02_center_at(s+.12)-e02_center_at(s-.12)
	return Vector2(-v.z,v.x).normalized()

func _e02_xz(s:float,u:float)->Vector2:
	var c:=e02_center_at(s)
	return Vector2(c.x,c.z)+e02_right_at(s)*u

func _e02_surface_span(s:float,u:float,span:Vector2)->float:
	var a:=absf(u)
	var edge:=e02_center_at(s).y-_n02_crown_at(n02_half_width_m)
	var apron:=n02_pave_half_m
	var at:=_e02_xz(s,u)
	var floor_y:=0.
	if a <= n02_half_width_m:
		floor_y=e02_center_at(s).y-_n02_crown_at(a)
	elif a<=n02_half_width_m+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-n02_half_width_m)/N02_TOE_M
	elif a<=n02_half_width_m+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
		var extent:=n02_cut_half_m
		floor_y=lerpf(apron_y,macro_y(_e02_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(span.x-s,s-span.y)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _e02_stations(span:Vector2) -> Array[float]:
	var breaks: Array[float]=[]
	var lo:=span.x-N02_CAP_M
	var hi:=span.y+N02_CAP_M
	var list: Array[float]=[lo,span.x,span.y,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for row:Array in _e02_profile:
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
			var p:=_e02_xz(a,side*n02_cut_half_m)
			var q:=_e02_xz(b,side*n02_cut_half_m)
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

func _e02_xyz(s:float,u:float,span:Vector2)->Vector3:
	var p:=_e02_xz(s,u)
	return Vector3(p.x,_e02_surface_span(s,u,span),p.y)

func _e02_build(span:Vector2) -> Dictionary:
	var breaks := _e02_stations(span)
	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=n02_half_width_m
	var p:=n02_pave_half_m
	var c:=n02_cut_half_m
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=n02_cut_half_m
		var cb:=n02_cut_half_m
		var ap:=n02_pave_half_m
		var bp:=n02_pave_half_m
		var ax: Array[float]=[-c,-p,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-c,-p,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_e02_xyz(a,ca,span),_e02_xyz(a,-c,span),_e02_xyz(b,-c,span),_e02_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut: contour.append(Vector2(point.x,point.z))
		var bounds := _poly_box(cut)
		for protected: Dictionary in _e02_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				return {}
		cuts.append({"verts":cut,"bounds":bounds})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_e02_xyz(a,au0,span)
			var pb:=_e02_xyz(b,bu0,span)
			var pc:=_e02_xyz(b,bu1,span)
			var pd:=_e02_xyz(a,au1,span)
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

func _e02_apply_cuts(polys:Array,cell:Rect2)->Array:
	if _e02_cuts.is_empty() or not _e02_bounds.intersects(cell,true):
		return polys
	var out := polys
	for data in _e02_cuts:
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
