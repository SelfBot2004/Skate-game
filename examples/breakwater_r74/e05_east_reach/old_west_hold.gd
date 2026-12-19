extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if closed_ready or not t.reach_ready:return
	var exact:Array[Vector2]=t.e05_west_spans
	t.e05_west_spans=approved_spans
	super._install()
	t.e05_west_spans=exact
	closed_ready=installed.size()==1 and installed.has("E05Section01StartHold")

func _network_panel(spec:Dictionary)->void:
	if spec.id=="E05Section01StartHold":super._network_panel(spec)
