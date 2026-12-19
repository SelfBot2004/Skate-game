extends "res://examples/breakwater_r74/j19_pad/j19_pad_holds.gd"
func _install()->void:
	if closed_ready:return
	var p:=get_parent().get_node_or_null("R74Terrain")
	if p==null or p.get("j19_ready")!=true or p.get("j20_workshop_installed")!=true:return
	var specs:Array[Dictionary]=[]
	for key:String in ["north","south"]:
		var spec:=_portal_spec(key,p.j19_portals[key],p.j19_formation_xz,get_world_3d().direct_space_state)
		if spec.is_empty():return
		spec.id="J20"+key.capitalize()+"E03Hold"
		specs.append(spec)
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	route="J20"
	native_prefix="j20"
	for spec:Dictionary in specs:_network_panel(spec)
	closed_ready=installed.size()==2
