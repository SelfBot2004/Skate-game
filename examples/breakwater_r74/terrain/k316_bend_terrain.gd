extends "res://examples/breakwater_r74/terrain/closed_sectors_terrain.gd"
## Closed north advance: edit only the part of the old cap under the new strip.
const BEND_POINTS := [Vector2(-230,168),Vector2(-227.5,162.5),Vector2(-215,157.5),Vector2(-211.3,153.8)]
const BEND_DIRS := [Vector2(0,-1),Vector2(.78,-.6245),Vector2(.85,-.5268),Vector2(.7071068,-.7071068)]
const HALF := 1.75
const EDGE := 2.35
var bend_length_m := 0.0
var bend_generated := false
var _bend_stations: Array[Dictionary] = []
var _bend_cuts: Array[Dictionary] = []
var _bend_floor := PackedVector3Array()
var _bend_feather := PackedVector3Array()
var _old_cap := PackedVector3Array()
var _fold := false

func _ready() -> void:
	super._ready()
	if not k316_generated or _bend_floor.is_empty() or _bend_cuts.is_empty() or _fold:
		return
	_attach_k316("BendPavement",_bend_floor,Color("#777f81"))
	var paving := k316_site.get_node("BendPavement") as MeshInstance3D
	paving.material_override = preload("res://examples/breakwater_r74/streets/bend/K316BendPaving.tres")
	_attach_k316("BendFeather",_bend_feather,Color("#7b8b80"))
	stats["k316_bend_metres"] = bend_length_m
	stats["k316_combined_metres"] = paved_bounds.size.y + bend_length_m
	bend_generated = true

func _build_surface_input() -> void:
	super._build_surface_input()
	if not extend_k316_north_qa or not _bend_alignment_is_current():
		return
	for i in range(0,_verge_faces.size(),3):
		if minf(_verge_faces[i].z,minf(_verge_faces[i+1].z,_verge_faces[i+2].z)) < NORTH_END_Z-.0001:
			_old_cap.append_array(_verge_faces.slice(i,i+3))
	var original_cap := _old_cap.duplicate()
	for i in range(3):
		var a: Vector2 = BEND_POINTS[i]
		var d: Vector2 = BEND_POINTS[i+1]
		var b: Vector2 = a+BEND_DIRS[i]*(a.distance_to(d)*.31)
		var c: Vector2 = d-BEND_DIRS[i+1]*(a.distance_to(d)*.31)
		var count := maxi(3,ceili(a.distance_to(d)/.45))
		for j in range(count+1):
			if i>0 and j==0: continue
			var t := float(j)/count
			var r := 1.0-t
			var p := r*r*r*a+3*r*r*t*b+3*r*t*t*c+t*t*t*d
			var dir := (r*r*(b-a)+2*r*t*(c-b)+t*t*(d-c)).normalized()
			_station(p,dir)
	if _fold or sampler_failed:
		_bend_cuts.clear()
		return
	bend_length_m = _bend_stations[-1].s
	var cap: Dictionary = _bend_stations[-1]
	_station(cap.p+cap.dir*.6,cap.dir,true)
	if _fold or sampler_failed:
		_bend_cuts.clear()
		return
	# Restore pieces of the old north cap not replaced by the physical bend.
	# The other old verge triangles and all existing pavement remain exact.
	var remaining := PackedVector3Array()
	for i in range(0,_verge_faces.size(),3):
		var triangle: Array = Array(_verge_faces.slice(i,i+3))
		var p: Vector3 = triangle[0]
		var q: Vector3 = triangle[1]
		var r: Vector3 = triangle[2]
		if minf(p.z,minf(q.z,r.z)) >= NORTH_END_Z-.0001:
			remaining.append_array(triangle)
			continue
		for piece in _bend_clip([triangle],_poly_box(triangle)):
			for j in range(1,piece.size()-1):
				if (piece[j]-piece[0]).cross(piece[j+1]-piece[0]).length_squared() > 1e-12:
					remaining.append_array([piece[0],piece[j],piece[j+1]])
	if _bend_floor.is_empty() or original_cap.is_empty():
		_bend_cuts.clear()
		return
	_verge_faces = remaining

func _bend_alignment_is_current() -> bool:
	for row in load_json(PLAN).get("items",[]):
		if row.id != "K3-16": continue
		if not is_equal_approx(float(row.width),3.5): return false
		var expected := [Vector2(-230,167.5),BEND_POINTS[1],BEND_POINTS[2],Vector2(-209.27854688395718,151.77854688395718)]
		for j in range(row.points.size()-3):
			var match_all := true
			for i in 4:
				var a: Array = row.points[j+i]
				match_all = match_all and Vector2(a[0],a[1]).is_equal_approx(expected[i])
			if match_all: return true
	return false

func _station(p:Vector2,dir:Vector2,end_cap:bool=false) -> void:
	var first := _bend_stations.is_empty()
	var s := 0.0
	if not first:
		s = float(_bend_stations[-1].s)+p.distance_to(_bend_stations[-1].p)
	var right := Vector2(-dir.y,dir.x)
	var cy := _tip_y if first else lerpf(_tip_y,macro_y(p),smoothstep(0.0,5.0,s))
	var points: Array[Vector3] = []
	for offset: float in [-EDGE,-HALF,HALF,EDGE]:
		var xz := p+right*offset
		var y := _skin_y(xz) if absf(offset)>HALF or end_cap else cy+offset*.015
		points.append(Vector3(xz.x,y,xz.y))
	var next := {"s":s,"p":p,"dir":dir,"y":cy,"verts":points}
	if not first:
		var prev: Array = _bend_stations[-1].verts
		var cut := [prev[3],prev[0],points[0],points[3]]
		# Every segment is a local convex prism in plan, with the same edge
		# vertices as the rendered and physical strip.
		if not _is_convex(cut):
			_fold = true
			return
		_bend_cuts.append({"verts":cut,"bounds":_poly_box(cut)})
		_add(_bend_feather,prev[0],points[0],points[1],prev[1])
		_add(_bend_feather,prev[2],points[2],points[3],prev[3])
		_add(_bend_feather if end_cap else _bend_floor,prev[1],points[1],points[2],prev[2])
	_bend_stations.append(next)

func _skin_y(p:Vector2) -> float:
	# Where the bend replaces old cap, match the original cap surface
	# rather than sampling hidden macro ground underneath it.
	for i in range(0,_old_cap.size(),3):
		var va := _old_cap[i]
		var vb := _old_cap[i+1]
		var vc := _old_cap[i+2]
		var a := Vector2(va.x,va.z)
		var u := Vector2(vb.x,vb.z)-a
		var v := Vector2(vc.x,vc.z)-a
		var w := p-a
		var det := u.cross(v)
		if absf(det)<1e-7: continue
		var t := w.cross(v)/det
		var z := u.cross(w)/det
		if t>=-1e-5 and z>=-1e-5 and t+z<=1.00001:
			return va.y+(vb.y-va.y)*t+(vc.y-va.y)*z
	return macro_y(p)

func bend_center_at(s:float) -> Vector3:
	if s <= 0.0:
		return Vector3(-230,path_y(-230,NORTH_END_Z-s),NORTH_END_Z-s)
	for i in range(1,_bend_stations.size()):
		var a := _bend_stations[i-1]
		var b := _bend_stations[i]
		if s <= float(b.s):
			var t := inverse_lerp(float(a.s),float(b.s),s)
			var p: Vector2 = a.p.lerp(b.p,t)
			return Vector3(p.x,lerpf(float(a.y),float(b.y),t),p.y)
	var q: Dictionary = _bend_stations[-1] if not _bend_stations.is_empty() else {"p":BEND_POINTS[0],"y":_tip_y}
	return Vector3(q.p.x,q.y,q.p.y)

func cut_additional(polys:Array,cell:Rect2) -> Array:
	return _bend_clip(super.cut_additional(polys,cell),cell) if not _bend_cuts.is_empty() and not _fold else super.cut_additional(polys,cell)

func _bend_clip(polys:Array,cell:Rect2) -> Array:
	var out := polys
	for item in _bend_cuts:
		var bounds: Rect2 = item.bounds
		if not bounds.intersects(cell,true): continue
		var trimmed: Array = []
		for poly in out:
			if poly.size()<3: continue
			# Reject touching-only polygons; otherwise a shared edge is
			# deliberately represented by each adjacent polygon once.
			if not bounds.intersects(_poly_box(poly)):
				trimmed.append(poly)
				continue
			var inside: Array = poly
			var candidate: Array = []
			for j in 4:
				var a: Vector3 = item.verts[j]
				var b: Vector3 = item.verts[(j+1)%4]
				var outside := _clip_line(inside,a,b,-1.0)
				if _has_area(outside): candidate.append(outside)
				inside = _clip_line(inside,a,b,1.0)
				if inside.size()<3: break
			if _has_area(inside): trimmed.append_array(candidate)
			else: trimmed.append(poly)
		out = trimmed
	return out

func _clip_line(poly:Array,a:Vector3,b:Vector3,sign0:float) -> Array:
	var out: Array = []
	if poly.is_empty(): return out
	var edge := Vector2(b.x-a.x,b.z-a.z)
	var last: Vector3 = poly[-1]
	var d0 := sign0*edge.cross(Vector2(last.x-a.x,last.z-a.z))
	for next: Vector3 in poly:
		var d1 := sign0*edge.cross(Vector2(next.x-a.x,next.z-a.z))
		if (d0>=0.0) != (d1>=0.0):
			out.append(last.lerp(next,d0/(d0-d1)))
		if d1>=0.0: out.append(next)
		last = next
		d0 = d1
	return out

func _has_area(poly:Array) -> bool:
	if poly.size()<3: return false
	var a:Vector3 = poly[0]
	var area := 0.0
	for i in range(1,poly.size()-1):
		var b:Vector3 = poly[i]-a
		var c:Vector3 = poly[i+1]-a
		area += b.x*c.z-b.z*c.x
	return absf(area)>1e-9

func _poly_box(poly:Array) -> Rect2:
	var a:Vector3 = poly[0]
	var out := Rect2(Vector2(a.x,a.z),Vector2.ZERO)
	for p:Vector3 in poly: out = out.expand(Vector2(p.x,p.z))
	return out

func _is_convex(corners:Array) -> bool:
	for i in 4:
		var a:Vector3 = corners[i]
		var b:Vector3 = corners[(i+1)%4]
		var c:Vector3 = corners[(i+2)%4]
		if Vector2(b.x-a.x,b.z-a.z).cross(Vector2(c.x-b.x,c.z-b.z))<=0.0: return false
	return true
