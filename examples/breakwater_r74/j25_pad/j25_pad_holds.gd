extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
const CLOSURE_GROUP := "j25_pad_terminal_guard"

func _ready()->void:
	for i:int in 4:await get_tree().physics_frame
	_install()

func _install()->void:
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.j25_pad_ready or closed_ready:return
	var specs:=[]
	var space:=get_world_3d().direct_space_state
	for cap:Dictionary in terrain.j25_terminals:
		var z:float=cap.z
		var a:float=cap.left_x
		var b:float=cap.right_x
		if a>=b or b-a<8. or b-a>19.:return
		var lowest:=INF
		var highest:=-INF
		for i:int in 35:
			var x:=lerpf(a+.075,b-.075,float(i)/34.)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,4.,z),Vector3(x,-1.,z),1))
			if hit.is_empty() or not str(hit.collider.get_parent().name).begins_with("J25Pad"):
				push_error("Unverified J25 terminal support at "+str(Vector2(x,z)))
				return
			lowest=minf(lowest,hit.position.y)
			highest=maxf(highest,hit.position.y)
		if highest-lowest>.20:return
		specs.append({"id":"J25"+str(cap.id)+"Hold","xz":Vector2((a+b)*.5,z),"axis":Vector2.RIGHT,
			"bottom":lowest-.14,"width":b-a})
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	route="J25"
	native_prefix="j25_pad"
	for spec:Dictionary in specs:
		_network_panel(spec)
		installed[spec.id].body.add_to_group(CLOSURE_GROUP)
	closed_ready=installed.size()==int(terrain.junction_terminal_count)
