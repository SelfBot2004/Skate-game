extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
## In the distinct prototype only, retain E05 far hold and omit the internal
## portal obstruction after both native mesh owners were generated.
func _install() -> void:
	super._install()
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if not closed_ready or terrain==null or terrain.get("east_join_accepted")!=true or terrain.get("j19_ready")!=true:
		return
	var name_of_inner := route+"Section01StartHold"
	var spec:Dictionary=installed.get(name_of_inner,{})
	var cap:=spec.get("body") as StaticBody3D
	if cap==null:return
	remove_child(cap)
	cap.queue_free()
	installed.erase(name_of_inner)
