extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"

func _network_panel(spec:Dictionary)->void:
	var t:=get_parent().get_node("R74Terrain")
	if t.lamp12_ready and spec.id=="NorthServiceN02S34750StartHold":return
	super._network_panel(spec)

func _install()->void:
	if closed_ready:return
	super._install()
	var t:=get_parent().get_node("R74Terrain")
	if t.lamp12_ready:
		closed_ready=installed.size()==t.road_rows.size()*2-1 and installed.has("NorthServiceN02S34750EndHold")
