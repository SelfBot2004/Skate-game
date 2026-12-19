extends "res://examples/breakwater_r74/terrain/n04_basin_terrain.gd"
## Staged freight spine. E03J17Approach profile is separate; inherited N02 sampling/data remain untouched.
const E03_HALF:=3.5
const E03_PAVE:=5.46
const E03_CUT:=6.11
const E03_CLAMP_PAVE:=4.08
const E03_CLAMP_CUT:=4.33
const E03J17Approach_PREFIXES := ["E03J17Approach"]
var e03_j17_approach_spans: Array[Vector2] = [Vector2(198.75,223.25)]
var e03_j17_approach_installed := false
var _e03_j17_approach_profile: Array = []
var _e03_j17_approach_examined := false
var _e03_j17_approach_cuts: Array[Dictionary] = []
var _e03_j17_approach_bounds := Rect2()
var _e03_j17_approach_parts: Array[Dictionary] = []
var _e03_j17_approach_reservations: Array[Dictionary] = []

func _ready() -> void:
	super._ready()
	if not generated or _e03_j17_approach_parts.size() != 1 or _e03_j17_approach_cuts.is_empty():
		return
	for i in _e03_j17_approach_parts.size():
		for part: String in P75_REGIONS:
			var name: String = E03J17Approach_PREFIXES[i]+part
			_emit_n02_part(name,_e03_j17_approach_parts[i][part])
			if part == "Carriageway":
				get_node(name).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["e03_j17_approach_closed_span_m"] = 24.5
	e03_j17_approach_installed = true

func e03_j17_approach_surface_y(s:float,u:float)->float:
	if _e03_j17_approach_profile.is_empty() or e03_j17_approach_spans.is_empty():
		return macro_y(_e03_j17_approach_xz(s,u))
	var span := e03_j17_approach_spans[0]
	for candidate: Vector2 in e03_j17_approach_spans:
		if absf(s-(candidate.x+candidate.y)*.5) < absf(s-(span.x+span.y)*.5):
			span = candidate
	return _e03_j17_approach_surface_span(s,u,span)

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _e03_j17_approach_examined:
		_e03_j17_approach_examined = true
		if _e03_j17_approach_prepare():
			var temporary: Array[Dictionary] = []
			var cuts: Array[Dictionary] = []
			for span: Vector2 in e03_j17_approach_spans:
				var proposal := _e03_j17_approach_build(span)
				if proposal.is_empty():
					break
				temporary.append(proposal.parts)
				cuts.append_array(proposal.cuts)
			if temporary.size() == e03_j17_approach_spans.size() and not cuts.is_empty():
				_e03_j17_approach_parts = temporary
				_e03_j17_approach_cuts = cuts
				_e03_j17_approach_bounds = cuts[0].bounds
				for each: Dictionary in cuts:
					_e03_j17_approach_bounds = _e03_j17_approach_bounds.merge(each.bounds)
	return _e03_j17_approach_apply_cuts(out,cell)

func _e03_j17_approach_prepare() -> bool:
	if e03_j17_approach_spans != [Vector2(198.75,223.25)]:
		return false
	for rec:Dictionary in load_json(TERRAIN).get("road_profiles",[]):
		if rec.id=="E03": _e03_j17_approach_profile=rec.stations_m_x_z_y
	if _e03_j17_approach_profile.size()<2: return false
	var traffic:=load_json(P75_TRAFFIC)
	var road_ok:=false
	for rec:Dictionary in traffic.get("roads",[]):
		if rec.road!="E03" or not is_equal_approx(float(rec.width_m),7.): continue
		for section:Dictionary in rec.sections:
			if section.type=="hold":
				if float(section.from_m)<224.5 and float(section.to_m)>197.5: return false
		road_ok=true
	var crossing_count:=0
	for rec:Dictionary in traffic.get("physical_crossing_candidates",[]):
		if rec.road!="E03" or rec.id not in ["PC05","PC33"]:continue
		for endpoints:Array in rec.ends:
			var crossing:=PackedVector2Array()
			for pt:Array in endpoints:crossing.append(Vector2(pt[0],pt[1]))
			if crossing.size()!=2:return false
			for p:PackedVector2Array in Geometry2D.offset_polyline(crossing,2.5,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
				_e03_j17_approach_add_exclusion(p)
		crossing_count+=1
	var route_count:=0
	for rec:Dictionary in load_json(PLAN).get("items",[]):
		if rec.id not in ["K3-08","W3-09","W6-B21","ENV-CV24","ACC-B21"]:continue
		var route:=PackedVector2Array()
		for point:Array in rec.points:route.append(Vector2(point[0],point[1]))
		if route.size()<2:return false
		for q:PackedVector2Array in Geometry2D.offset_polyline(route,float(rec.width)*.5+.55,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND):
			_e03_j17_approach_add_exclusion(q)
		route_count+=1
	var stunt_count:=0
	for rec:Dictionary in load_json(OVERLAY).get("ground_stunt_assembly_register",[]):
		if rec.id!="CV24":continue
		var p:=PackedVector2Array()
		for pt:Array in rec.envelope_polygon_xz:p.append(Vector2(pt[0],pt[1]))
		if p.size()<4:return false
		if p[0]==p[-1]:p.remove_at(p.size()-1)
		for q:PackedVector2Array in Geometry2D.offset_polygon(p,.55,Geometry2D.JOIN_ROUND):_e03_j17_approach_add_exclusion(q)
		stunt_count+=1
	return road_ok and crossing_count==2 and route_count==5 and stunt_count==1

func _e03_j17_approach_add_exclusion(points: PackedVector2Array) -> void:
	var bounds := Rect2(points[0],Vector2.ZERO)
	for p: Vector2 in points: bounds = bounds.expand(p)
	_e03_j17_approach_reservations.append({"points":points,"bounds":bounds})

func e03_j17_approach_center_at(s:float) -> Vector3:
	if _e03_j17_approach_profile.size()<2:
		return Vector3.ZERO
	for i in range(1,_e03_j17_approach_profile.size()):
		var a:Array = _e03_j17_approach_profile[i-1]
		var b:Array = _e03_j17_approach_profile[i]
		if s<=float(b[0]) or i==_e03_j17_approach_profile.size()-1:
			var span := float(b[0])-float(a[0])
			var t:=clampf((s-float(a[0]))/span,0.,1.)
			var p:=Vector2(a[1],a[2])
			var q:=Vector2(b[1],b[2])
			var prev: Array=_e03_j17_approach_profile[maxi(0,i-2)]
			var next: Array=_e03_j17_approach_profile[mini(i+1,_e03_j17_approach_profile.size()-1)]
			var da: Vector2=(q-Vector2(prev[1],prev[2]))*span/(float(b[0])-float(prev[0]))
			var db: Vector2=(Vector2(next[1],next[2])-p)*span/(float(next[0])-float(a[0]))
			var v: Vector2 = (2.*t*t*t-3.*t*t+1.)*p+(t*t*t-2.*t*t+t)*da+(-2.*t*t*t+3.*t*t)*q+(t*t*t-t*t)*db
			return Vector3(v.x,lerpf(float(a[3]),float(b[3]),t),v.y)
	return Vector3.ZERO

func e03_j17_approach_right_at(s:float)->Vector2:
	var v := e03_j17_approach_center_at(s+.12)-e03_j17_approach_center_at(s-.12)
	return Vector2(-v.z,v.x).normalized()

func _e03_j17_approach_xz(s:float,u:float)->Vector2:
	var c:=e03_j17_approach_center_at(s)
	return Vector2(c.x,c.z)+e03_j17_approach_right_at(s)*u

func _e03_j17_approach_surface_span(s:float,u:float,span:Vector2)->float:
	var a:=absf(u)
	var edge:=e03_j17_approach_center_at(s).y-_n02_crown_at(E03_HALF)
	var apron:=E03_CLAMP_PAVE if u<0. else E03_PAVE
	var at:=_e03_j17_approach_xz(s,u)
	var floor_y:=0.
	if a <= E03_HALF:
		floor_y=e03_j17_approach_center_at(s).y-_n02_crown_at(a)
	elif a<=E03_HALF+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-E03_HALF)/N02_TOE_M
	elif a<=E03_HALF+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-E03_HALF-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-E03_HALF-N02_KERB_M)*N02_SUPELEV
		var extent:=E03_CLAMP_CUT if u<0. else E03_CUT
		floor_y=lerpf(apron_y,macro_y(_e03_j17_approach_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(span.x-s,s-span.y)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _e03_j17_approach_stations(span:Vector2) -> Array[float]:
	var breaks: Array[float]=[]
	var lo:=span.x-N02_CAP_M
	var hi:=span.y+N02_CAP_M
	var list: Array[float]=[lo,span.x,span.y,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for i in range(1,10):
		list.append(lo+float(i)*.125)
		list.append(hi-float(i)*.125)
	for row:Array in _e03_j17_approach_profile:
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
			var p:=_e03_j17_approach_xz(a,side*(E03_CLAMP_CUT if side<0. else E03_CUT))
			var q:=_e03_j17_approach_xz(b,side*(E03_CLAMP_CUT if side<0. else E03_CUT))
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

func _e03_j17_approach_xyz(s:float,u:float,span:Vector2)->Vector3:
	var p:=_e03_j17_approach_xz(s,u)
	return Vector3(p.x,_e03_j17_approach_surface_span(s,u,span),p.y)

func _e03_j17_approach_build(span:Vector2) -> Dictionary:
	var breaks := _e03_j17_approach_stations(span)
	var pieces: Dictionary = {}
	var cuts: Array[Dictionary] = []
	for name:String in P75_REGIONS:
		pieces[name]={"faces":PackedVector3Array(),"coords":PackedVector2Array()}
	var w:=E03_HALF
	var regions: Array[int]=[0,1,2,2,3,3,3,3,3,3,4,4,5,6]
	for i in range(1,breaks.size()):
		var a:=breaks[i-1]
		var b:=breaks[i]
		var ca:=E03_CUT
		var cb:=E03_CUT
		var ap:=E03_PAVE
		var bp:=E03_PAVE
		var ax: Array[float]=[-E03_CLAMP_CUT,-E03_CLAMP_PAVE,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,ap,ca]
		var bx: Array[float]=[-E03_CLAMP_CUT,-E03_CLAMP_PAVE,-w-N02_KERB_M,-w-N02_TOE_M,-w,-1.85,-.24,0.,.24,1.85,w,w+N02_TOE_M,w+N02_KERB_M,bp,cb]
		var cut: Array=[_e03_j17_approach_xyz(a,ca,span),_e03_j17_approach_xyz(a,-E03_CLAMP_CUT,span),_e03_j17_approach_xyz(b,-E03_CLAMP_CUT,span),_e03_j17_approach_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut: contour.append(Vector2(point.x,point.z))
		var bounds := _poly_box(cut)
		for protected: Dictionary in _e03_j17_approach_reservations:
			if bounds.intersects(protected.bounds,true) and not Geometry2D.intersect_polygons(contour,protected.points).is_empty():
				return {}
		cuts.append({"verts":cut,"bounds":bounds})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_e03_j17_approach_xyz(a,au0,span)
			var pb:=_e03_j17_approach_xyz(b,bu0,span)
			var pc:=_e03_j17_approach_xyz(b,bu1,span)
			var pd:=_e03_j17_approach_xyz(a,au1,span)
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

func _e03_j17_approach_apply_cuts(polys:Array,cell:Rect2)->Array:
	if _e03_j17_approach_cuts.is_empty() or not _e03_j17_approach_bounds.intersects(cell,true):
		return polys
	var out := polys
	for data in _e03_j17_approach_cuts:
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
