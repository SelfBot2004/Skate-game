extends "res://examples/breakwater_r74/n05_welfare_bounded/terrain.gd"
## Exact independent compact road sections; yard/path/crossing reserves retained.
const DISTRICT_MANIFEST := "res://examples/breakwater_r74/district_extra_roads/spans.json"
const DISTRICT_RULES := {
	"N04BasinNorthOffset":{"road":"N04","bounds":Vector2(113.,122.),"width":7.,"offset":2.15,"pos":.54,"neg":.40},
}
func _batch_sources() -> PackedStringArray:
	var paths:=super._batch_sources()
	paths.append(DISTRICT_MANIFEST)
	return paths

func _batch_center(row:Dictionary,s:float)->Vector3:
	var c:=super._batch_center(row,s)
	if not DISTRICT_RULES.has(row.id):return c
	var f:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	var d:float=DISTRICT_RULES[row.id].offset
	return c+Vector3(-f.z,0.,f.x).normalized()*d

func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if DISTRICT_RULES.has(row.id):
		var a:Dictionary=DISTRICT_RULES[row.id]
		if row.road!=a.road or span!=a.bounds or row.section!="maintenance" or not is_equal_approx(float(row.width_m),float(a.width)):
			return {}
		if not is_equal_approx(float(row.offset_m),float(a.offset)) or not is_equal_approx(float(row.positive_edge_m),float(a.pos)) or not is_equal_approx(float(row.negative_edge_m),float(a.neg)):
			return {}
		row["left_cut_m"]=float(row.width_m)*.5+float(a.pos)
		row["right_cut_m"]=float(row.width_m)*.5+float(a.neg)
	return super._batch_build(row,span)
