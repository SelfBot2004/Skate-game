extends "res://examples/breakwater_r74/terrain/weighbridge_frontage_terrain.gd"
## Two separate Native N02 approaches. No junction, driveway, or through operation.
const P75_TRAFFIC := "res://docs/breakwater-docks/R7.1/R7_2_Traffic_and_Detail_Register.json"
const P75_REGIONS := ["LeftFeather","LeftFootway","LeftKerb","Carriageway",
	"RightKerb","RightFootway","RightFeather","TieInCaps"]
const P75_PREFIXES := ["P75RoadWest","P75RoadEast"]
var p75_road_spans := [Vector2(220.,239.),Vector2(263.,280.)]
var p75_road_installed := false
var _p75_road_cuts: Array[Dictionary] = []
var _p75_road_batch: Array[Dictionary] = []
var _p75_road_examined := false
var _p75_court_outline := PackedVector2Array()

func _ready() -> void:
	super._ready()
	if not generated or _p75_road_batch.size() != 2 or _p75_road_cuts.is_empty():
		return
	for i in range(_p75_road_batch.size()):
		for name: String in P75_REGIONS:
			_emit_n02_part(P75_PREFIXES[i]+name,_p75_road_batch[i][name])
			if name == "Carriageway":
				get_node(P75_PREFIXES[i]+name).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["p75_road_approach_count"] = _p75_road_batch.size()
	stats["p75_road_approach_m"] = 36.0
	p75_road_installed = true

func p75_road_center_at(s: float) -> Vector3:
	return n02_center_at(s)

func p75_road_right_at(s: float) -> Vector2:
	return n02_right_at(s)

func p75_road_pave_extent_at(_s: float, _side: float) -> float:
	return n02_pave_half_m

func p75_road_cut_extent_at(_s: float, _side: float) -> float:
	return n02_cut_half_m

func p75_road_surface_y(s: float, u: float) -> float:
	var span: Vector2 = p75_road_spans[0] if s < 250.0 else p75_road_spans[1]
	return _p75_road_surface_span(s,u,span)

func _p75_road_record_check() -> bool:
	var t := load_json(P75_TRAFFIC)
	if p75_road_spans.size() != 2:
		return false
	var west: Vector2 = p75_road_spans[0]
	var east: Vector2 = p75_road_spans[1]
	if west.x >= west.y or east.x >= east.y or west.x-N02_CAP_M < 202.0 or west.y+N02_CAP_M >= 241.699 or east.x-N02_CAP_M <= 257.699 or east.y+N02_CAP_M >= 394.01:
		return false
	var hold := false
	var junction := false
	for key in t:
		if not t[key] is Array: continue
		for rec in t[key]:
			if not rec is Dictionary: continue
			if rec.get("id") == "J05" and rec.get("point_xz") == [-60.,146.] and rec.get("roads",[]).has("N04"):
				junction = true
			if rec.get("road") != "N02": continue
			for part in rec.get("sections",[]):
				if part.type == "hold" and absf(float(part.from_m)-241.699)<.0001 and absf(float(part.to_m)-257.699)<.0001:
					hold = true
	if not hold or not junction or not is_equal_approx(n02_half_width_m,3.65):
		return false
	var driveway := false
	for item in load_json(PLAN).get("items",[]):
		if item.id=="P75" and item.get("geometry",{}).get("type")=="Polygon":
			var polygon: Array = item.geometry.coordinates[0]
			for i in range(polygon.size()-1):
				_p75_court_outline.append(Vector2(polygon[i][0],polygon[i][1]))
		if item.id == "P75-D" and item.get("status") == "engineering required" and is_equal_approx(float(item.get("width",0)),5.0):
			driveway = true
	return driveway and _p75_court_outline.size() == 4

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _p75_road_examined:
		_p75_road_examined = true
		if _p75_road_record_check():
			for span: Vector2 in p75_road_spans:
				var entry := _p75_road_build(span)
				if entry.is_empty():
					_p75_road_batch.clear()
					_p75_road_cuts.clear()
					break
				_p75_road_batch.append(entry.parts)
				_p75_road_cuts.append_array(entry.cuts)
	return _p75_road_apply_cuts(out,cell)

func _p75_road_surface_span(s:float,u:float,span:Vector2)->float:
	var a:=absf(u)
	var edge:=n02_center_at(s).y-_n02_crown_at(n02_half_width_m)
	var apron:=n02_pave_half_m
	var at:=_n02_xz(s,u)
	var floor_y:=0.
	if a <= n02_half_width_m:
		floor_y=n02_center_at(s).y-_n02_crown_at(a)
	elif a<=n02_half_width_m+N02_TOE_M:
		floor_y=edge+N02_UPSTAND_M*(a-n02_half_width_m)/N02_TOE_M
	elif a<=n02_half_width_m+N02_KERB_M:
		floor_y=edge+N02_UPSTAND_M
	elif a<=apron:
		floor_y=edge+N02_UPSTAND_M+(a-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
	else:
		var apron_y:=edge+N02_UPSTAND_M+(apron-n02_half_width_m-N02_KERB_M)*N02_SUPELEV
		var extent:=n02_cut_half_m
		floor_y=lerpf(apron_y,macro_y(_n02_xz(s,signf(u)*extent)),clampf(inverse_lerp(apron,extent,a),0.,1.))
	var excess := maxf(span.x-s,s-span.y)
	if excess>0.:
		floor_y=lerpf(floor_y,macro_y(at),smoothstep(0.,N02_CAP_M,excess))
	return floor_y

func _p75_road_stations(span:Vector2) -> Array[float]:
	var breaks: Array[float]=[]
	var lo:=span.x-N02_CAP_M
	var hi:=span.y+N02_CAP_M
	var list: Array[float]=[lo,span.x,span.y,hi]
	for i in range(ceili(lo*2.),floori(hi*2.)+1):
		list.append(float(i)*.5)
	for row:Array in _n02_profile:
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
			var p:=_n02_xz(a,side*n02_cut_half_m)
			var q:=_n02_xz(b,side*n02_cut_half_m)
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

func _p75_road_xyz(s:float,u:float,span:Vector2)->Vector3:
	var p:=_n02_xz(s,u)
	return Vector3(p.x,_p75_road_surface_span(s,u,span),p.y)

func _p75_road_build(span:Vector2) -> Dictionary:
	var breaks := _p75_road_stations(span)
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
		var cut: Array=[_p75_road_xyz(a,ca,span),_p75_road_xyz(a,-c,span),_p75_road_xyz(b,-c,span),_p75_road_xyz(b,cb,span)]
		if not _is_convex(cut):
			cut.reverse()
			if not _is_convex(cut):
				return {}
		var contour := PackedVector2Array()
		for point: Vector3 in cut:
			contour.append(Vector2(point.x,point.z))
		if not Geometry2D.intersect_polygons(contour,_p75_court_outline).is_empty():
			return {}
		cuts.append({"verts":cut,"bounds":_poly_box(cut)})
		for j in range(ax.size()-1):
			var au0 := ax[j]
			var au1 := ax[j+1]
			var bu0 := bx[j]
			var bu1 := bx[j+1]
			var part: Dictionary = pieces[P75_REGIONS[7 if a<span.x or b>span.y else regions[j]]]
			var pa:=_p75_road_xyz(a,au0,span)
			var pb:=_p75_road_xyz(b,bu0,span)
			var pc:=_p75_road_xyz(b,bu1,span)
			var pd:=_p75_road_xyz(a,au1,span)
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

func _p75_road_apply_cuts(polys:Array,cell:Rect2)->Array:
	var out := polys
	for data in _p75_road_cuts:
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
