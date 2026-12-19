extends "res://examples/breakwater_r74/j19_north_join/j19_remaining_holds.gd"
func _install()->void:
	var t:=get_parent().get_node_or_null("R74Terrain")
	if t!=null and t.get("e03_mid_join_installed")==true and t.get("e03_join_installed")==true and t.get("e05_west_installed")==true and t.get("j19_ready")==true:
		return
	super._install()
