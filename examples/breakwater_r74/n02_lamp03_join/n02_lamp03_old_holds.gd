extends "res://examples/breakwater_r74/n02_protections/n02_closed_protections.gd"

func _ready()->void:
	super._ready()
	var terrain:=get_node(terrain_path)
	if generated and terrain.lamp03_ready and installed.has("N02WestEndStop"):
		var panel:StaticBody3D=installed["N02WestEndStop"].body
		installed.erase("N02WestEndStop")
		panel.queue_free()
