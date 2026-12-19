extends "res://examples/breakwater_r74/p75_approach_holds/p75_approach_holds.gd"

func _make_panel(spec:Dictionary)->void:
	var t:=get_parent().get_node("R74Terrain")
	if t.k319_ready and spec.id=="N02P75WestOuterHold":return
	super._make_panel(spec)

func _install()->void:
	if closed_ready:return
	super._install()
	var t:=get_parent().get_node("R74Terrain")
	if t.k319_ready:
		closed_ready=installed.size()==3 and installed.has("N02P75WestJ05Hold") and installed.has("N02P75EastJ05Hold") and installed.has("N02P75EastOuterHold")
