extends "res://examples/breakwater_r74/terrain/r401_long_closed.gd"
## Independent terminal approach before the N03 junction hold.
const FAR_SPAN := Vector2(412.5,452.75)

func _closed_span() -> Vector2:
	return FAR_SPAN

func _closed_path_guards() -> Array:
	return ["N03"]

func _closed_stat_key() -> String:
	return "r401_far_closed_span_m"

func _covered_by_marking_sections(sections:Array,lo:float,hi:float) -> bool:
	# 1008 and 1004 are contiguous markings, not a break in the pavement.
	var cursor:=lo
	for row:Dictionary in sections:
		if float(row.to_m)<=cursor:continue
		if float(row.from_m)>cursor or str(row.type) not in ["1008","1004"]:return false
		cursor=float(row.to_m)
		if cursor>=hi:return true
	return false

func _circle(at:Vector2,radius:float) -> void:
	var ring:=PackedVector2Array()
	for i in 96:
		ring.append(at+radius*Vector2.from_angle(TAU*float(i)/96.))
	_r401_central_add_exclusion(ring)

func _r401_central_prepare() -> bool:
	if not super._r401_central_prepare():return false
	var lamp:=false
	for row:Dictionary in load_json(PLAN).get("items",[]):
		if row.id=="L-N03-05":
			_circle(Vector2(row.point[0],row.point[1]),.65)
			lamp=true
	var junctions:=0
	for row:Dictionary in load_json(P75_TRAFFIC).get("junctions",[]):
		if "R401" in row.roads:
			_circle(Vector2(row.point_xz[0],row.point_xz[1]),8.)
			junctions+=1
	return lamp and junctions>0
