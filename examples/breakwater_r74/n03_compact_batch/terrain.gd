extends "res://examples/breakwater_r74/n06_reprofile/n06_reprofile_terrain.gd"
## Only these bounded N03 approaches receive the exact protected lateral fit.
## 7.30m asphalt retained, compact kerb/apron only; no walk/route opening.
const N03_SPANS:="res://examples/breakwater_r74/n03_compact_batch/spans.json"
const N03_APPROACHES:={
	"N03CompactP03Approach":[Vector2(289.5,296.5),1.5],
	"N03CompactN12Approach":[Vector2(386.75,394.25),2.],
	"N03CompactShipOutApproach":[Vector2(531.,539.5),-1.],
}
func _batch_sources()->PackedStringArray:
	var paths:=super._batch_sources().duplicate()
	if not paths.has(N03_SPANS):paths.append(N03_SPANS)
	return paths
func _batch_center(row:Dictionary,s:float)->Vector3:
	var c:=super._batch_center(row,s)
	if not N03_APPROACHES.has(row.id):return c
	var d:=super._batch_center(row,s+.12)-super._batch_center(row,s-.12)
	return c+Vector3(-d.z,0.,d.x).normalized()*float(N03_APPROACHES[row.id][1])
func _batch_build(row:Dictionary,span:Vector2)->Dictionary:
	if N03_APPROACHES.has(row.id):
		var approved:Array=N03_APPROACHES[row.id]
		if row.road!="N03" or span!=approved[0] or row.section!="maintenance" or not is_equal_approx(float(row.width_m),7.3) or not is_equal_approx(float(row.get("lateral_m",INF)),float(approved[1])):
			return {}
		row["left_cut_m"]=4.19
		row["right_cut_m"]=4.19
	return super._batch_build(row,span)
