extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
func _install()->void:
	super._install()
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if not closed_ready or terrain==null or terrain.get("e03_mid_join_installed")!=true or terrain.get("j19_ready")!=true:return
	var key:=route+"Section01StartHold"
	var cap:=installed.get(key,{}).get("body") as StaticBody3D
	if cap==null:return
	remove_child(cap)
	cap.queue_free()
	installed.erase(key)
