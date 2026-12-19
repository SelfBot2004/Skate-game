extends "res://examples/breakwater_r74/terrain/n03_perimeter_terrain.gd"
## Reusable measured ribbon generator; a work lane supplies its exact register and spans.
## The upstream CP20 macro/road geometries are never restaged here.
var _basin_road_installed := false
var _basin_examined := false
var _basin_profile: Array = []
var _basin_reservations: Array[Dictionary] = []
var _basin_cuts: Array[Dictionary] = []
var _basin_bounds := Rect2()
var _basin_cell_bins: Dictionary = {}
var _basin_parts: Array[Dictionary] = []
var _basin_spans: Array[Vector2] = []
var _basin_prefixes: Array = []
var _basin_width := 0.0

func _basin_road_configuration() -> Dictionary:
	return {}

func _ready() -> void:
	super._ready()
	if not generated or _basin_parts.is_empty() or _basin_cuts.is_empty():
		return
	var length := 0.0
	for i in _basin_parts.size():
		length += _basin_spans[i].y-_basin_spans[i].x
		for part: String in P75_REGIONS:
			var key: String = _basin_prefixes[i]+part
			_emit_n02_part(key,_basin_parts[i][part])
			if part == "Carriageway":
				get_node(key).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["extra_basin_road_span_m"] = length
	_basin_road_installed = true

func basin_road_y_at(s:float,u:float)->float:
	for span: Vector2 in _basin_spans:
		if s >= span.x-N02_CAP_M and s <= span.y+N02_CAP_M:
			return _basin_surface_span(s,u,span)
	return macro_y(_basin_xz(s,u))

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _basin_examined:
		_basin_examined = true
		if _basin_prepare(_basin_road_configuration()):
			var accepted: Array[Dictionary] = []
			var cuts: Array[Dictionary] = []
			for span: Vector2 in _basin_spans:
				var proposal := _basin_build(span)
				if proposal.is_empty():
					break
				accepted.append(proposal.parts)
				cuts.append_array(proposal.cuts)
			if accepted.size() == _basin_spans.size() and not cuts.is_empty():
				_basin_cuts = cuts
				_basin_parts = accepted
				_basin_bounds = cuts[0].bounds
				for each: Dictionary in cuts: _basin_bounds = _basin_bounds.merge(each.bounds)
				_index_basin_cuts(cuts)
	return _basin_apply_cuts(out,cell)

func _basin_prepare(config: Dictionary) -> bool:
	if config.is_empty() or config.spans.is_empty() or config.spans.size()!=config.prefixes.size():
		return false
	_basin_spans.assign(config.spans)
	_basin_prefixes = config.prefixes
	_basin_width = float(config.width)
	if _basin_width < 6.8:
		return false
	var traffic := load_json(P75_TRAFFIC)
	var holds: Array[Vector2] = []
	var matches := {}
	for rec: Dictionary in traffic.get("junctions",[]):
		if rec.id in config.junctions and rec.get("roads",[]).has(config.id): matches[rec.id] = true
	for rec: Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.id in config.crossings and rec.get("road") == config.id: matches[rec.id] = true
	for rec: Dictionary in traffic.get("roads",[]):
		if rec.road != config.id or not is_equal_approx(float(rec.width_m),_basin_width): continue
		for section: Dictionary in rec.sections:
			if section.type == "hold": holds.append(Vector2(section.from_m,section.to_m))
	if matches.size()!=config.junctions.size()+config.crossings.size() or holds.size()!=config.hold_count:
		return false
	var previous := 0.0
	for span: Vector2 in _basin_spans:
		if span.x>=span.y or span.x-N02_CAP_M<=previous or span.y+N02_CAP_M>=float(config.length):
			return false
		for hold: Vector2 in holds:
			if span.x-N02_CAP_M<hold.y and span.y+N02_CAP_M>hold.x: return false
		previous = span.y+N02_CAP_M
	for rec: Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id == config.id: _basin_profile = rec.stations_m_x_z_y
	for rec: Dictionary in load_json(OVERLAY).get("terrain_profile_overrides",[]):
		if rec.id == config.id: _basin_profile = rec.stations_m_x_z_y
	if _basin_profile.size()<2:
		return false
	previous = -INF
	for row: Array in _basin_profile:
		if row.size()!=4 or float(row[0]) <= previous:
			return false
		for v in row:
			if not is_finite(float(v)): return false
		previous = float(row[0])
	var plan := load_json(PLAN)
	matches.clear()
	for item: Dictionary in plan.get("items",[]):
		if item.id not in config.reservations: continue
		var b: Array = item.get("bounds",[])
		if b.size()==4:
			_basin_add_exclusion(PackedVector2Array([Vector2(b[0],b[1]),Vector2(b[2],b[1]),Vector2(b[2],b[3]),Vector2(b[0],b[3])]))
			matches[item.id] = true
			continue
		if item.get("geometry",{}).get("type")=="Polygon":
			var coords: Array = item.geometry.coordinates[0]
			var ring := PackedVector2Array()
			for i in range(coords.size()-1): ring.append(Vector2(coords[i][0],coords[i][1]))
			_basin_add_exclusion(ring)
			matches[item.id] = true
			continue
		var line := PackedVector2Array()
		for p: Array in item.get("points",[]): line.append(Vector2(p[0],p[1]))
		if line.size()<2: return false
		for shape: PackedVector2Array in Geometry2D.offset_polyline(line,float(item.get("width",.02))*.5,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
			_basin_add_exclusion(shape)
			matches[item.id] = true
	return matches.size()==config.reservations.size() and _basin_external_reservations()

func _basin_external_reservations() -> bool:
	return true

func _basin_add_exclusion(points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p: Vector2 in points: bounds = bounds.expand(p)
	_basin_reservations.append({"points":points,"bounds":bounds})

func _basin_half()->float:
	return _basin_width*.5

func _basin_pave(_s:float,_side:float)->float:
	return _basin_half()+N02_KERB_M+N02_FOOTWAY_M

func _basin_cut(s:float,side:float)->float:
	return _basin_pave(s,side)+N02_FEATHER_M

func basin_road_center_at(s:float) -> Vector3:
	if _basin_profile.size()<2:
		return Vector3.ZERO
	for i in range(1,_basin_profile.size()):
		var a:Array = _basin_profile[i-1]
		var b:Array = _basin_profile[i]
		if s<=float(b[0]) or i==_basin_profile.size()-1:
			var span := float(b[0])-float(a[0])
			var t:=clampf((s-float(a[0]))/span,0.,1.)
			var p:=Vector2(a[1],a[2])
			var q:=Vector2(b[1],b[2])
			var prev: Array=_basin_profile[maxi(0,i-2)]
			var next: Array=_basin_profile[mini(i+1,_basin_profile.size()-1)]
			var da: Vector2=(q-Vector2(prev[1],prev[2]))*span/(float(b[0])-float(prev[0]))
			var db: Vector2=(Vector2(next[1],next[2])-p)*span/(float(next[0])-float(a[0]))
			var v: Vector2 = (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*da+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*db
			return Vector3(v.x,lerpf(float(a[3]),float(b[3]),t),v.y)
	return Vector3.ZERO

func basin_road_right_at(s:float)->Vector2:
	var v := basin_road_center_at(s+.12)-basin_road_center_at(s-.12)
	return Vector2(-v.z,v.x).normalized()

func _basin_xz(s:float,u:float)->Vector2:
	var c:=basin_road_center_at(s)
	return Vector2(c.x,c.z)+basin_road_right_at(s)*u

func _basin_surface_span(s:float,u:float,span:Vector2)->float:
	var a:=absf(u)
	var edge:=basin_road_center_at(s).y-_n02_crown_at(_basin_half())
	var apron:=_basin_pave(s,signf(u))
	var at:=_basin_xz(s,u)
	var floor_y:=0.
	if a <= _basin_half():
		floor_y=basin_road_center_at(s).y-_n02_crown_at(a)
	elif a<=_basin_half()+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-_basin_half())/N02_TOE_M
	elif a<=_basin_half()+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-_basin_half()-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-_basin_half()-N02_KERB_M)*N02_SUPELEV
		var extent:=_basin_cut(s,signf(u))
		floor_y=lerpf(apron_y,macro_y(_basin_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(span.x-s,s-span.y)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _basin_stations(span:Vector2) -> Array[float]:
	var breaks: Array[float]=[]
	var lo:=span.x-N02_CAP_M
	var hi:=span.y+N02_CAP_M
	var list: Array[float]=[lo,span.x,span.y,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for row:Array in _basin_profile:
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
			var p:=_basin_xz(a,side*_basin_cut(a,side))
			var q:=_basin_xz(b,side*_basin_cut(b,side))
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

func _basin_xyz(s:float,u:float,span:Vector2)->Vector3:
	var p:=_basin_xz(s,u)
	return Vector3(p.x,_basin_surface_span(s,u,span),p.y)

func _basin_build(span:Vector2) -> Dictionary:
	var breaks := _basin_stations(span)
	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=_basin_half()
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=_basin_cut(a,1.)
		var cb:=_basin_cut(b,1.)
		var ap:=_basin_pave(a,1.)
		var bp:=_basin_pave(b,1.)
		var ax: Array[float]=[-_basin_cut(a,-1.),-_basin_pave(a,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-w*.5,-.24,0.,.24,w*.5,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-_basin_cut(b,-1.),-_basin_pave(b,-1.),-w-N02_KERB_M,-w-N02_TOE_M,-w,-w*.5,-.24,0.,.24,w*.5,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_basin_xyz(a,ca,span),_basin_xyz(a,ax[0],span),_basin_xyz(b,bx[0],span),_basin_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut: contour.append(Vector2(point.x,point.z))
		var bounds := _poly_box(cut)
		for protected: Dictionary in _basin_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				return {}
		cuts.append({"verts":cut,"bounds":bounds})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_basin_xyz(a,au0,span)
			var pb:=_basin_xyz(b,bu0,span)
			var pc:=_basin_xyz(b,bu1,span)
			var pd:=_basin_xyz(a,au1,span)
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

func _index_basin_cuts(cuts: Array[Dictionary]) -> void:
	var step := float(grid.step)
	var origin := Vector2(grid.x_origin,grid.z_origin)
	for data: Dictionary in cuts:
		var bound: Rect2 = data.bounds.grow(.0005)
		var min_cell := ((bound.position-origin)/step).floor()
		var max_cell := ((bound.end-origin)/step).floor()
		for x in range(int(min_cell.x),int(max_cell.x)+1):
			for z in range(int(min_cell.y),int(max_cell.y)+1):
				var key := Vector2i(x,z)
				if not _basin_cell_bins.has(key):
					_basin_cell_bins[key] = []
				_basin_cell_bins[key].append(data)

func _basin_apply_cuts(polys:Array,cell:Rect2)->Array:
	if _basin_cuts.is_empty() or not _basin_bounds.intersects(cell,true):
		return polys
	var out := polys
	var key := Vector2i(((cell.position-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)).round())
	for data in _basin_cell_bins.get(key,[]):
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
