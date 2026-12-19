extends "res://examples/breakwater_r74/n02_east_holds/n02_east_road_holds.gd"

func _install()->void:
	if closed_ready:return
	super._install()
	var t:=get_parent().get_node("R74Terrain")
	if t.lamp12_ready and installed.has("N02EastEastEndStop"):
		var inner:StaticBody3D=installed["N02EastEastEndStop"].body
		remove_child(inner)
		inner.queue_free()
		installed.erase("N02EastEastEndStop")
		closed_ready=installed.size()==1
