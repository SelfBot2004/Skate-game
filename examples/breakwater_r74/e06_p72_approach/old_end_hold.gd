extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"

func _install()->void:
	var t:=get_parent().get_node("R74Terrain")
	if not t.extension_ready or closed_ready:return
	# Reuse the exact old western stop controls synchronously, not a second
	# terrain owner. The old interior stop has only been removed in this scene.
	var current:Array[Vector2]=t.r401_central_spans
	t.r401_central_spans=approved_spans
	super._install()
	t.r401_central_spans=current
	closed_ready=installed.size()==1 and installed.has("E06Section01StartHold")

func _network_panel(spec:Dictionary)->void:
	if spec.id!="E06Section01StartHold":return
	super._network_panel(spec)
