extends "res://examples/breakwater_r74/p75_approach_holds/p75_approach_holds.gd"

func _install() -> void:
	super._install()
	closed_ready = installed.size() == 3

func _make_panel(spec:Dictionary) -> void:
	if spec.id != "N02P75EastOuterHold":
		super._make_panel(spec)
