extends "res://examples/breakwater_r74/j19_shared/j19_closed_grade_terrain.gd"
## Separate experiment. Replace only the E05 internal 11–12.25m feather,
## never the existing hard road or its far construction cap.
const JOIN_DATA := "res://examples/breakwater_r74/j19_connection/j19-east-joined-surface.json"
const PORTAL_STATION := 12.25
var east_join_accepted := false

func _j19_data_path() -> String:
	return JOIN_DATA

func _j19_accepted_portal_inset(id:String, inset:float) -> bool:
	return is_zero_approx(inset) if id=="east" else super._j19_accepted_portal_inset(id,inset)

func cut_additional(polys:Array,cell:Rect2)->Array:
	# Validate the new patch before _e05_west_build asks for its endpoint.
	if not _j19_loaded:
		_j19_loaded=true
		_j19_prepare()
	return super.cut_additional(polys,cell)

func _e05_west_stations(span:Vector2)->Array[float]:
	var original:=super._e05_west_stations(span)
	if not is_equal_approx(span.x,PORTAL_STATION) or _j19_parts.is_empty():
		return original
	var east:Dictionary=j19_portals.get("east",{})
	var d:Array=east.get("xz",[])
	var n:Array=east.get("right_xz",[])
	var c:=e05_west_center_at(span.x)
	var right:=e05_west_right_at(span.x)
	if d.size()!=2 or n.size()!=2 or Vector2(c.x,c.z).distance_to(Vector2(d[0],d[1]))>.001 or right.distance_to(Vector2(n[0],n[1]))>.0001:
		_j19_fail("live E05 boundary no longer matches exact splice witness")
		return original
	var trimmed:Array[float]=[]
	for t:float in original:
		if t>=span.x:trimmed.append(t)
	if trimmed.is_empty() or not is_equal_approx(trimmed[0],span.x):
		_j19_fail("live E05 exact portal station missing")
		return original
	east_join_accepted=true
	return trimmed
