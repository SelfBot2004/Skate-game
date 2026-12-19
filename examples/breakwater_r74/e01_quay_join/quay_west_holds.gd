extends "res://examples/breakwater_r74/road_batch/road_batch_holds.gd"

func _network_panel(spec:Dictionary)->void:
	var terrain:=get_parent().get_node("R74Terrain")
	if terrain.quay_bridge_ready and spec.id=="E01CustomsLinkEndHold":return
	super._network_panel(spec)

func _install()->void:
	if closed_ready:return
	super._install()
	var terrain:=get_parent().get_node("R74Terrain")
	if terrain.quay_bridge_ready:
		closed_ready=installed.size()==terrain.road_rows.size()*2-1 and installed.has("E01CustomsLinkStartHold")
