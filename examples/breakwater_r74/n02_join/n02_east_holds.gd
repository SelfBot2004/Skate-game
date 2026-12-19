extends "res://examples/breakwater_r74/n02_east_holds/n02_east_road_holds.gd"

func _install() -> void:
	super._install()
	if installed.has("N02EastWestEndStop"):
		var inner:StaticBody3D=installed["N02EastWestEndStop"].body
		remove_child(inner)
		inner.queue_free()
		installed.erase("N02EastWestEndStop")
	closed_ready = installed.size() == 1
