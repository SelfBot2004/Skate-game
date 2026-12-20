extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1:
		push_error("Supply the export file path after --")
		quit(2)
		return
	print("E06_LOADING")
	var p := load("res://examples/breakwater_r74/BreakwaterR74E06WorkshopClosedQA.tscn") as PackedScene
	var scene := p.instantiate()
	root.add_child(scene)
	for tick in 8:
		await physics_frame
	var terra := scene.get_node("R74Terrain")
	var space := root.world_3d.direct_space_state
	var stations := [10.,15.,20.,25.,30.,35.,36.25]
	var rows := []
	var surveys := []
	for s:float in stations:
		var p0:Vector3=terra.r401_central_center_at(s)
		var p1:Vector3=terra.r401_central_center_at(s+.10)
		var pn:Vector3=terra.r401_central_center_at(s-.10)
		var d:Vector3=(p1-pn).normalized()
		surveys.append([s,p0.x,p0.y,p0.z,d.x,d.y,d.z])
	for i:int in 49:
		var s:float=10.5+i*.5
		var c:Vector3=terra.r401_central_center_at(s)
		var r:Vector2=terra.r401_central_right_at(s)
		for u:float in [-4.,-2.70,-1.85,-.24,0.,.24,1.85,2.70,4.]:
			var at:=Vector3(c.x+r.x*u,c.y,c.z+r.y*u)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*2.,at-Vector3.UP*3.,1))
			if hit.is_empty() or not str(hit.collider.get_parent().name).begins_with("E06Workshop"):
				push_error("Unexpected stock floor owner at %s / %s" % [s,u])
				quit(1)
				return
			rows.append([s,u,at.x,at.z,hit.position.y,str(hit.collider.get_parent().name)])
	var data:=FileAccess.open(args[0], FileAccess.WRITE)
	if data==null:
		quit(2)
		return
	data.store_string(JSON.stringify({"stations":surveys,"samples":rows,"width":5.5,"closed_span_m":26.75}))
	print("E06_EXPORTED ", rows.size())
	quit()
