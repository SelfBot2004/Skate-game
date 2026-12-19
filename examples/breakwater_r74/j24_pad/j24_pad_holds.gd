extends "res://examples/breakwater_r74/network_holds/network_road_holds.gd"
const CLOSURE_GROUP := "j24_pad_terminal_guard"

func _ready()->void:
	for i:int in 4:await get_tree().physics_frame
	_install()

func _install()->void:
	var terrain:=get_parent().get_node_or_null("R74Terrain")
	if terrain==null or not terrain.j24_pad_ready or closed_ready:return
	var specs:=[]
	var space:=get_world_3d().direct_space_state
	for cap:Dictionary in terrain.j24_terminals:
		var fixed:float=cap.fixed
		var horizontal:bool=cap.axis=="x"
		var a:float=cap.lo
		var b:float=cap.hi
		if a>=b or b-a<6. or b-a>19.:return
		var lowest:=INF
		var highest:=-INF
		for i:int in 35:
			var u:=lerpf(a+.085,b-.085,float(i)/34.)
			var p:=Vector2(u,fixed) if horizontal else Vector2(fixed,u)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,4.,p.y),Vector3(p.x,-1.,p.y),1))
			if hit.is_empty() or not str(hit.collider.get_parent().name).begins_with("J24Pad"):
				push_error("Unverified J24 terminal support at "+str(p))
				return
			lowest=minf(lowest,hit.position.y)
			highest=maxf(highest,hit.position.y)
		if highest-lowest>.20:return
		specs.append({"id":"J24"+str(cap.id)+"Hold","xz":Vector2((a+b)*.5,fixed) if horizontal else Vector2(fixed,(a+b)*.5),"axis":Vector2.RIGHT if horizontal else Vector2.DOWN,
			"bottom":lowest-.14,"width":b-a})
	_material(_metal,Color("#435354"),.51,.71)
	_material(_zinc,Color("#96a4a7"),.61,.59)
	_material(_warning,Color("#cd9c4f"),.06,.73)
	_material(_dark,Color("#303b3c"),.21,.65)
	route="J24"
	native_prefix="j24_pad"
	for spec:Dictionary in specs:
		_network_panel(spec)
		installed[spec.id].body.add_to_group(CLOSURE_GROUP)
	closed_ready=installed.size()==3
