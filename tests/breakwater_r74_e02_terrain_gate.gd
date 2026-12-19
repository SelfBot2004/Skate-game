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
	var old := (load("res://examples/breakwater_r74/BreakwaterR74N02EastQA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(old)
	for i in range(7): await physics_frame
	var prior := old.get_node("R74Terrain")
	var probes: Array[Vector3] = []
	var levels: Array[float] = []
	# Native controls include WST15, the three held junctions,
	# both north crossing sockets and the original N02 east span.
	for zone in [Rect2(28.,47.,8.,10.),Rect2(37.,2.,9.,10.),Rect2(71.,110.,11.,11.),
		Rect2(74.,123.,14.,17.),Rect2(-20.,136.,48.,13.)]:
		for ix in range(int(zone.size.x)*2):
			for iz in range(int(zone.size.y)*2):
				var xz: Vector2 = zone.position + Vector2(ix*.5+.23,iz*.5+.27)
				var p := Vector3(xz.x,prior.macro_y(xz),xz.y)
				var hit := _ray(old.get_world_3d(),p)
				if not hit.is_empty():
					probes.append(p)
					levels.append(hit.position.y)
	_check(probes.size()>2000,"actual held or closed CP19 control floor samples")
	old.queue_free()
	for i in range(5): await physics_frame
	var map := (load("res://examples/breakwater_r74/BreakwaterR74E02QA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(map)
	for i in range(7): await physics_frame
	var terrain := map.get_node("R74Terrain")
	_check(terrain.e02_installed and terrain.n02_east_installed and terrain.p75_road_installed,"all previous roads and two new E02 arms installed")
	for i in probes.size():
		var hit := _ray(map.get_world_3d(),probes[i])
		_check(not hit.is_empty() and absf(hit.position.y-levels[i])<.0001,"unchanged hold or earlier road")
	for lane in terrain.e02_spans.size():
		var span:Vector2 = terrain.e02_spans[lane]
		var owner := "E02South" if lane==0 else "E02North"
		for i in int((span.y-span.x)/.172):
			var s:=span.x+.293+i*.172
			if s >= span.y-.2: continue
			var pos:Vector3=terrain.e02_center_at(s)
			var right:Vector2=terrain.e02_right_at(s)
			for u in [-6.14,-5.7,-4.25,-3.77,-3.4,-2.6,-1.4,-.16,0.,.16,1.4,2.6,3.4,3.77,4.25,5.7,6.14]:
				var y:float=terrain.e02_surface_y(s,u)
				var p:=_world(pos,right,u,y)
				var hit := _ray(map.get_world_3d(),p)
				var exact := not hit.is_empty() and String(hit.collider.get_parent().name).begins_with(owner)
				_check(exact,"native E02 floor %.3f/%.3f" % [s,u])
				if exact:
					var err:=absf(hit.position.y-y)
					max_error=maxf(max_error,err)
					_check(err < .006,"surface within 6mm under carved geometry")
					_check(_ray(map.get_world_3d(),p,[hit.rid]).is_empty(),"no duplicate floor")
	print("E02 road %d/%d, %d control floors, worst sampler drift %.3fmm" % [tested-failed,tested,probes.size(),max_error*1000.])
	quit(int(failed>0))
