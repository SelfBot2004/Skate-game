extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
const SRC_BATCH=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func _network_panel(spec:Dictionary)->void:
	if not spec.id.ends_with("EndHold"):
		super._network_panel(spec)
		return
	var t:=get_parent().get_node("R74Terrain")
	var batch:=SRC_BATCH.new()
	var original:Dictionary=batch._cap_spec(t,t.old_north_row(),211.,1.,"NorthN01S19550EndHold")
	batch.free()
	if original.is_empty():
		push_error("N01 North join requires original approved s211 outer panel")
		return
	super._network_panel(original)

func _install()->void:
	super._install()
	closed_ready=installed.has("N01Section01StartHold") and installed.has("NorthN01S19550EndHold") and installed.size()==2
