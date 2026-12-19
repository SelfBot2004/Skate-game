extends "res://examples/breakwater_r74/terrain/e06_workshop_closed.gd"
## Extended capped E06 approach. Follow the surveyed vertical profile while
## limiting the P72 side to a raised maintenance verge before the reserve.
const APPROACH := Vector2(9.75,45.5)
const E06_NEW_START := 36.5
const P72_SHIFT := .55
var extension_ready := false

func _closed_span()->Vector2:return APPROACH
func _closed_stat_key()->String:return "e06_p72_closed_span_m"

func _ease(a:float,b:float,s:float)->float:
	var q:=clampf(inverse_lerp(a,b,s),0.,1.)
	return q*q*q*(10.+q*(-15.+6.*q))

func _closed_pave_half_at(s:float,side:float)->float:
	if side<0.:return _closed_pave_half()
	return lerpf(_closed_pave_half(),3.02,_ease(35.,38.5,s))

func _closed_cut_half_at(s:float,side:float)->float:
	if side<0.:return _closed_cut_half()
	return lerpf(_closed_cut_half(),3.21,_ease(35.,38.5,s))

func r401_central_center_at(s:float)->Vector3:
	var base:=super.r401_central_center_at(s)
	if s<=33.5:return base
	var vec:=super.r401_central_center_at(s+.12)-super.r401_central_center_at(s-.12)
	var side:=Vector3(-vec.z,0.,vec.x).normalized()
	return base-side*P72_SHIFT*_ease(33.5,39.,s)

func _r401_central_prepare()->bool:
	if not super._r401_central_prepare():return false
	var reserve_found:=false
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id!="P72-D":continue
		var p:=PackedVector2Array()
		for xy:Array in row.points:p.append(Vector2(xy[0],xy[1]))
		if p.size()!=2:return false
		var rings:=Geometry2D.offset_polyline(p,float(row.width)*.5+.4,Geometry2D.JOIN_ROUND,Geometry2D.END_ROUND)
		if rings.size()!=1:return false
		_r401_central_add_exclusion(rings[0])
		reserve_found=true
	return reserve_found

func _ready()->void:
	super._ready()
	extension_ready=r401_central_installed and r401_central_spans==[APPROACH]

func batch_center_at(_id:String,s:float)->Vector3:return r401_central_center_at(s)
func batch_right_at(_id:String,s:float)->Vector2:return r401_central_right_at(s)
func batch_surface_y(_id:String,s:float,u:float)->float:return r401_central_surface_y(s,u)
