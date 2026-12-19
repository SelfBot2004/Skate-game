extends "res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd"
## Two independent closed pavement pieces. Never replace W6-B03 crossing support.
const SPANS := "res://examples/breakwater_r74/n05_welfare_bounded/spans.json"
const CANDIDATES := {
	"N05WelfareBoundedEast": Vector2(160.75,166.25),
}
const OFFSET:=.75

func _batch_sources() -> PackedStringArray:
	var result:=super._batch_sources()
	result.append(SPANS)
	return result

func _batch_center(row:Dictionary,s:float)->Vector3:
	var center:=super._batch_center(row,s)
	if not CANDIDATES.has(row.id):return center
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return center+OFFSET*Vector3(-d.z,0.,d.x).normalized()

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if CANDIDATES.has(row.id):
		if row.road!="N05" or span!=CANDIDATES[row.id] or row.section!="maintenance" or not is_equal_approx(float(row.width_m),5.5):return {}
		row["left_cut_m"]=3.29
		row["right_cut_m"]=3.29
	return super._batch_build(row,span)
