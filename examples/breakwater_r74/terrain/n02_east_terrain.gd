extends "res://examples/breakwater_r74/terrain/p75_court_terrain.gd"
## Closed east N02 geometry from CP18's verified profile and ribbon assembler.
## The intervening ground, the K3-20 reservation and J07 are not connected.
var n02_east_span := Vector2(288.,345.)
var n02_east_installed := false
var _n02_east_examined := false
var _n02_east_cuts: Array[Dictionary] = []
var _n02_east_parts: Dictionary = {}
var _n02_east_bounds := Rect2()

func _ready() -> void:
	super._ready()
	if not generated or _n02_east_parts.is_empty() or _n02_east_cuts.is_empty():
		return
	for part: String in P75_REGIONS:
		_emit_n02_part("N02East"+part,_n02_east_parts[part])
		if part == "Carriageway":
			get_node("N02East"+part).material_override = preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
	stats["n02_east_closed_span_m"] = n02_east_span.y - n02_east_span.x
	n02_east_installed = true

func n02_east_center_at(s: float) -> Vector3:
	return n02_center_at(s)

func n02_east_right_at(s: float) -> Vector2:
	return n02_right_at(s)

func n02_east_surface_y(s: float, u: float) -> float:
	return _p75_road_surface_span(s,u,n02_east_span)

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _n02_east_examined:
		_n02_east_examined = true
		var skate := _east_read_reservation()
		if skate.size() > 1:
			var proposal := _p75_road_build(n02_east_span)
			if not proposal.is_empty() and _east_preserves_skate_reservation(proposal.cuts,skate):
				_n02_east_cuts = proposal.cuts
				_n02_east_parts = proposal.parts
				_n02_east_bounds = _n02_east_cuts[0].bounds
				for each: Dictionary in _n02_east_cuts:
					_n02_east_bounds = _n02_east_bounds.merge(each.bounds)
	return _east_apply_cuts(out,cell)

func _east_read_reservation() -> PackedVector2Array:
	var out := PackedVector2Array()
	if _p75_road_cuts.is_empty() or not is_equal_approx(n02_half_width_m,3.65) or n02_east_span.x >= n02_east_span.y:
		return out
	# Keep at least five metres of unmodified formation between the existing and new tie-ins.
	if n02_east_span.x - N02_CAP_M - (p75_road_spans[1].y + N02_CAP_M) < 5.0:
		return out
	var intersection := false
	for rec in load_json(P75_TRAFFIC).get("junctions",[]):
		if rec.get("id") == "J07" and rec.get("point_xz") == [84.,137.] and rec.get("roads",[]) == ["N02","E02"]:
			intersection = true
	if not intersection or n02_east_span.y + N02_CAP_M > 365.0:
		return out
	for item in load_json(PLAN).get("items",[]):
		if item.id == "K3-20" and is_equal_approx(float(item.get("width",0)),3.5):
			for point: Array in item.get("points",[]):
				out.append(Vector2(point[0],point[1]))
			return out
	return out

func _east_preserves_skate_reservation(cuts: Array[Dictionary], skate: PackedVector2Array) -> bool:
	# Buffer by half the 3.5m line plus 0.5m unclaimed margin; independent exact GIS tests complement this.
	var bands := Geometry2D.offset_polyline(skate,2.25,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
	if bands.is_empty():
		return false
	for cell: Dictionary in cuts:
		var shape := PackedVector2Array()
		for p: Vector3 in cell.verts:
			shape.append(Vector2(p.x,p.z))
		for band: PackedVector2Array in bands:
			if not Geometry2D.intersect_polygons(shape,band).is_empty():
				return false
	return true

func _east_apply_cuts(polys:Array,cell:Rect2)->Array:
	if _n02_east_cuts.is_empty() or not _n02_east_bounds.intersects(cell,true):
		return polys
	var out := polys
	for data in _n02_east_cuts:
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
