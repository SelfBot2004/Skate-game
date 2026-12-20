extends SceneTree
const SOURCE := preload("res://examples/breakwater_r74/n04_va_y04_portals/portal_source.gd")

func _initialize() -> void:
	var rows := SOURCE.read()
	print("N04_VA_Y04_NATIVE_SOURCE " + JSON.stringify(rows))
	quit(int(rows.is_empty()))
