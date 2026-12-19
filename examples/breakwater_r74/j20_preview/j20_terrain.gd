extends "res://examples/breakwater_r74/j19_shared/j19_closed_grade_terrain.gd"
const SOURCE:=preload("res://examples/breakwater_r74/j20_preview/e06_source.gd")
const REVIEW_SPAN:=Vector2(9.75,36.5)
var j20_workshop_installed:=false
var j20_workshop_spans:Array[Vector2]=[REVIEW_SPAN]
var _spur:Node3D
var _spur_checked:=false
var _spur_ok:=false

func _j19_domain()->Rect2:
	return Rect2(-54.,9.,38.,32.)
func _j19_data_path()->String:
	return "res://examples/breakwater_r74/j20_preview/j20-surface.json"
func _j19_accepted_portal_inset(id:String, inset:float)->bool:
	return is_zero_approx(inset) if id=="east" else super._j19_accepted_portal_inset(id,inset)
func cut_additional(polys:Array,cell:Rect2)->Array:
	if not _spur_checked:
		_spur_checked=true
		_spur=SOURCE.new()
		_spur_ok=_spur.prepare_source(grid)
	var out:=super.cut_additional(polys,cell)
	return _spur._r401_central_apply_cuts(out,cell) if _spur_ok else out
func _j19_prepare()->void:
	super._j19_prepare()
	if _j19_parts.is_empty():return
	var p:Dictionary=j19_portals.get("east",{})
	var a:Array=p.get("xz",[])
	var n:Array=p.get("right_xz",[])
	var c:Vector3=j20_workshop_center_at(REVIEW_SPAN.x) if _spur_ok else Vector3.ZERO
	var r:Vector2=j20_workshop_right_at(REVIEW_SPAN.x) if _spur_ok else Vector2.ZERO
	if not _spur_ok or a.size()!=2 or n.size()!=2 or Vector2(c.x,c.z).distance_to(Vector2(a[0],a[1]))>.001 or r.distance_to(Vector2(n[0],n[1]))>.0001:
		_spur_ok=false
		_j19_fail("E06 workshop portal source does not match the surveyed J20 witness")
func _ready()->void:
	super._ready()
	if not generated or not _spur_ok:return
	for part:String in P75_REGIONS:
		var name:="E06Workshop"+part
		_emit_n02_part(name,_spur._r401_central_parts[0][part])
		if part=="Carriageway":get_node(name).material_override=J19_ASPHALT
	j20_workshop_installed=true
func _exit_tree()->void:
	if is_instance_valid(_spur):_spur.free()
func j20_workshop_center_at(s:float)->Vector3:
	return _spur.r401_central_center_at(s)
func j20_workshop_right_at(s:float)->Vector2:
	return _spur.r401_central_right_at(s)
func j20_workshop_surface_y(s:float,u:float)->float:
	return _spur.r401_central_surface_y(s,u)
