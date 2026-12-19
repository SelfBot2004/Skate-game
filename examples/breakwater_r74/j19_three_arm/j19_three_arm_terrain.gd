extends "res://examples/breakwater_r74/j19_north_join/j19_north_join_terrain.gd"
const THREE_ARM_DATA:="res://examples/breakwater_r74/j19_three_arm/j19-three-arm-surface.json"
const MID_SOURCE:=preload("res://examples/breakwater_r74/j19_three_arm/e03_mid_source.gd")
const MID_SPAN:=Vector2(89.5,123.25)
var e03_mid_join_accepted:=false
var e03_mid_join_installed:=false
var e03_mid_join_spans:Array[Vector2]=[MID_SPAN]
var _south_source:Node3D
var _south_attempted:=false

func _j19_data_path()->String:
	return THREE_ARM_DATA

func _j19_accepted_portal_inset(id:String,inset:float)->bool:
	return is_zero_approx(inset) if id=="south" else super._j19_accepted_portal_inset(id,inset)

func cut_additional(polys:Array,cell:Rect2)->Array:
	if not _south_attempted:
		_south_attempted=true
		_south_source=MID_SOURCE.new()
		e03_mid_join_accepted=_south_source.prepare_source(grid)
	var out:=super.cut_additional(polys,cell)
	return _south_source._e03_central_apply_cuts(out,cell) if e03_mid_join_accepted else out

func _j19_prepare()->void:
	super._j19_prepare()
	if _j19_parts.is_empty():return
	var portal:Dictionary=j19_portals.get("south",{})
	var a:Array=portal.get("xz",[])
	var n:Array=portal.get("right_xz",[])
	var c:Vector3=e03_mid_join_center_at(MID_SPAN.x) if e03_mid_join_accepted else Vector3.ZERO
	var r:Vector2=e03_mid_join_right_at(MID_SPAN.x) if e03_mid_join_accepted else Vector2.ZERO
	if not e03_mid_join_accepted or a.size()!=2 or n.size()!=2 or Vector2(c.x,c.z).distance_to(Vector2(a[0],a[1]))>.001 or r.distance_to(Vector2(n[0],n[1]))>.0001:
		e03_mid_join_accepted=false
		_j19_fail("retained E03 south portal no longer matches source; keeping staged holds")

func _ready()->void:
	super._ready()
	if not e03_mid_join_accepted or not generated:return
	for part:String in P75_REGIONS:
		var key:="E03MidJoin"+part
		_emit_n02_part(key,_south_source._e03_central_parts[0][part])
		if part=="Carriageway":get_node(key).material_override=J19_ASPHALT
	e03_mid_join_installed=true

func _exit_tree()->void:
	if is_instance_valid(_south_source):_south_source.free()
	super._exit_tree()

func e03_mid_join_center_at(s:float)->Vector3:
	return _south_source.e03_central_center_at(s)

func e03_mid_join_right_at(s:float)->Vector2:
	return _south_source.e03_central_right_at(s)

func e03_mid_join_surface_y(s:float,u:float)->float:
	return _south_source.e03_central_surface_y(s,u)
