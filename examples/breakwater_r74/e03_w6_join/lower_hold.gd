extends "res://examples/breakwater_r74/network_holds/e03_j17_approach_holds.gd"

func _network_panel(spec:Dictionary)->void:
	if spec.id=="E03Section01EndHold" and get_parent().get_node("R74Terrain").wide_link_ready:return
	super._network_panel(spec)
