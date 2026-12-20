extends "res://examples/breakwater_r74/n03_compact_batch/terrain.gd"
const CANDIDATE := "J08SingleOwnerTrial"
func _batch_center(row:Dictionary,s:float)->Vector3:
	if row.id!=CANDIDATE:
		return super._batch_center(row,s)
	var pinned := row.duplicate()
	pinned.id="N03CompactN12Approach"
	return super._batch_center(pinned,s)
