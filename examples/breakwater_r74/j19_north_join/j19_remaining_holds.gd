extends "res://examples/breakwater_r74/j19_pad/j19_pad_holds.gd"
func _install()->void:
	var t:=get_parent().get_node_or_null("R74Terrain")
	active_portal_ids=PackedStringArray(["south"]) if t!=null and t.get("e03_join_installed")==true else PackedStringArray(["north","south"])
	super._install()
