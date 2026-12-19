extends "res://examples/breakwater_r74/e06_p72_approach/e06_p72_terrain.gd"
## Held driveway throat preflight. The expressly shared P72-D pavement is
## separate from the reserved parking polygon and retains a physical gate.
const SHARED_SPAN:=Vector2(9.75,55.75)
const ROAD_ONLY_A:=Vector2(45.50,47.00)
const ROAD_ONLY_B:=Vector2(53.00,55.75)
const HELD_SHARED:=Vector2(47.00,53.00)
const ORIGIN:=Vector2(-19.342320991308416,68.21570379140195)
const PAD0:=Vector2(-22.772677875592155,60.4661778932294)
const PAD1:=Vector2(-23.405462155217318,75.65300060423314)
var throat_plan:=PackedVector2Array()
var p72_park_guard:=PackedVector2Array()
var shared_ready:=false

func _closed_span()->Vector2:return SHARED_SPAN
func _closed_stat_key()->String:return "e06_p72_shared_grade_span_m"

func _flatten(s:float)->float:
	return _ease(46.5,47.45,s)*(1.-_ease(52.55,53.5,s))

func _apron_weight(s:float)->float:
	return _ease(47.25,47.58,s)*(1.-_ease(52.42,52.75,s))

func parking_edge_at(s:float)->float:
	var c:=r401_central_center_at(s)
	var n:=r401_central_right_at(s)
	var m:=(PAD1.x-PAD0.x)/(PAD1.y-PAD0.y)
	var boundary_x:=PAD0.x+m*(c.z-PAD0.y)+.025
	return (boundary_x-c.x)/(n.x-m*n.y)

func _closed_cut_half_at(s:float,side:float)->float:
	var stock:=super._closed_cut_half_at(s,side)
	if side<0. or s<=47.25 or s>=52.75:return stock
	return lerpf(stock,parking_edge_at(s),_apron_weight(s))

func _closed_pave_half_at(s:float,side:float)->float:
	var stock:=super._closed_pave_half_at(s,side)
	if side<0. or s<=47.25 or s>=52.75:return stock
	return lerpf(stock,_closed_cut_half_at(s,side)-.12,_apron_weight(s))

func _r401_central_surface_span(s:float,u:float,span:Vector2)->float:
	var y:=super._r401_central_surface_span(s,u,span)
	var weight:=_flatten(s)
	if weight==0. or u<=0.:return y
	var c:=r401_central_center_at(s)
	var edge:=_closed_cut_half_at(s,1.)
	var threshold:=macro_y(_r401_central_xz(s,edge))
	var flat_landing:=lerpf(c.y,threshold,clampf(u/edge,0.,1.))
	return lerpf(y,flat_landing,weight)

func _r401_central_prepare()->bool:
	if not super._r401_central_prepare():return false
	# Superclass places the P72-D buffer last. Remove only its exact matched
	# witness for the intentional shared throat; P72/J20/J21 remain guards.
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id=="P72":
			for p:Array in row.geometry.coordinates[0]:p72_park_guard.append(Vector2(p[0],p[1]))
			if p72_park_guard.size()!=5:return false
			if p72_park_guard[0]!=p72_park_guard[-1]:return false
			p72_park_guard.resize(4)
		if row.id=="P72-D":
			if row.points.size()!=2 or not is_equal_approx(float(row.width),5.):return false
			var a:=Vector2(row.points[0][0],row.points[0][1])
			var b:=Vector2(row.points[1][0],row.points[1][1])
			if a.distance_to(ORIGIN)>.0001:return false
			var rings:=Geometry2D.offset_polyline(PackedVector2Array([a,b]),float(row.width)*.5+.4,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
			if rings.size()!=1:return false
			throat_plan=rings[0]
	if p72_park_guard.is_empty() or throat_plan.is_empty() or _r401_central_reservations.is_empty():return false
	if _r401_central_reservations[-1].points!=throat_plan:return false
	_r401_central_reservations.pop_back()
	return true

func _r401_central_stations(span:Vector2)->Array[float]:
	var original:=super._r401_central_stations(span)
	var needed:Array[float]=[45.5,46.5,47.25,47.45,47.58,52.42,52.55,52.75,53.50]
	for i in range(372,430):needed.append(i/8.)
	for s:float in needed:
		if original.all(func(other:float):return absf(s-other)>.012):original.append(s)
	original.sort()
	return original

func _ready()->void:
	super._ready()
	shared_ready=r401_central_installed and r401_central_spans==[SHARED_SPAN] and not throat_plan.is_empty()
	extension_ready=shared_ready
