extends SceneTree

var tested := 0
var failed := 0
var max_error := 0.0

func _initialize() -> void:
	call_deferred("_run")

func _ray(world: World3D, at:Vector3, exclusions:Array[RID]=[]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(at+Vector3.UP*.22,at-Vector3.UP*.22,1,exclusions)
	return world.direct_space_state.intersect_ray(query)

func _world(pos:Vector3, right:Vector2, u:float, height:float) -> Vector3:
	return Vector3(pos.x+right.x*u,height,pos.z+right.y*u)

func _check(ok:bool, detail:String) -> void:
	tested += 1
	if not ok:
		failed += 1
		if failed<12: print("FAIL ",detail)

func _run() -> void:
	var old := (load("res://examples/breakwater_r74/BreakwaterR74P75RoadQA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(old)
	for i in range(7): await physics_frame
	var prior := old.get_node("R74Terrain")
	var probes: Array[Vector3] = []
	var levels: Array[float] = []
	for range_s in [Vector2(265.,278.),Vector2(281.5,286.5),Vector2(347.,387.)]:
		for s in range(int(range_s.x*2.),int(range_s.y*2.)+1):
			var station := s*.5
			var pos: Vector3 = prior.n02_center_at(station)
			var right: Vector2 = prior.n02_right_at(station)
			for u in [-6.,-4.,-2.,0.,2.,4.,6.]:
				var p := _world(pos,right,u,pos.y)
				p.y = prior.macro_y(Vector2(p.x,p.z)) if station>280. else prior.p75_road_surface_y(station,u)
				var hit := _ray(old.get_world_3d(),p)
				if not hit.is_empty():
					probes.append(p)
					levels.append(hit.position.y)
	_check(probes.size()>750,"legacy approach, physical gap and J07 approach held")
	old.queue_free()
	for i in range(5): await physics_frame
	var map := (load("res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(map)
	for i in range(7): await physics_frame
	var terrain := map.get_node("R74Terrain")
	_check(terrain.n02_east_installed and terrain.p75_road_installed and terrain.weighbridge_installed, "new and old parts installed")
	for i in probes.size():
		var hit := _ray(map.get_world_3d(),probes[i])
		_check(not hit.is_empty() and absf(hit.position.y-levels[i])<.0001,"unchanged distant floor")
	var span:Vector2 = terrain.n02_east_span
	for i in int((span.y-span.x)/.172):
		var s:=span.x+.293+i*.172
		if s >= span.y-.2: continue
		var pos:Vector3=terrain.n02_east_center_at(s)
		var right:Vector2=terrain.n02_east_right_at(s)
		for u in [-6.14,-5.7,-4.25,-3.77,-3.4,-2.6,-1.4,-.16,0.,.16,1.4,2.6,3.4,3.77,4.25,5.7,6.14]:
			var y:float=terrain.n02_east_surface_y(s,u)
			var p:=_world(pos,right,u,y)
			var hit := _ray(map.get_world_3d(),p)
			var exact := not hit.is_empty() and String(hit.collider.get_parent().name).begins_with("N02East")
			_check(exact,"native east floor %.3f/%.3f" % [s,u])
			if exact:
				var err:=absf(hit.position.y-y)
				max_error=maxf(max_error,err)
				_check(err < .002,"surface within 2mm")
				_check(_ray(map.get_world_3d(),p,[hit.rid]).is_empty(),"no duplicate floor")
	print("East N02 road %d/%d, %d control floors, worst sampler drift %.3fmm" % [tested-failed,tested,probes.size(),max_error*1000.])
	quit(int(failed>0))
