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
	var old := (load("res://examples/breakwater_r74/BreakwaterR74N03QA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(old)
	for i in range(7): await physics_frame
	var prior := old.get_node("R74Terrain")
	var probes: Array[Vector3] = []
	var levels: Array[float] = []
	# Actual prior CP21 physics: J05, VA-Y04, Y05, WST05, all PCs and J08.
	for zone in [Rect2(-70.,142.,20.,21.),Rect2(-88.,209.,16.,11.),Rect2(-66.,173.,15.,104.),
		Rect2(-88.,224.,9.,15.),Rect2(-73.,267.,13.,15.),Rect2(-77.,316.,18.,13.)]:
		for ix in range(int(zone.size.x)*2):
			for iz in range(int(zone.size.y)*2):
				var xz: Vector2 = zone.position+Vector2(ix*.5+.23,iz*.5+.27)
				var p := Vector3(xz.x,prior.macro_y(xz),xz.y)
				var hit := _ray(old.get_world_3d(),p)
				if not hit.is_empty():
					probes.append(p)
					levels.append(hit.position.y)
	_check(probes.size()>6000,"N04 physical hold, parcel and prior floor samples")
	old.queue_free()
	for i in range(5): await physics_frame
	var map := (load("res://examples/breakwater_r74/BreakwaterR74N04QA.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(map)
	for i in range(7): await physics_frame
	var terrain := map.get_node("R74Terrain")
	_check(terrain.n04_installed and terrain.n03_installed and terrain.e02_installed,"all previous roads and four new N04 arms installed")
	var n04_cuts: Array[Dictionary] = terrain._basin_cuts
	var compared := 0
	for i in probes.size():
		var point := Vector2(probes[i].x,probes[i].z)
		var is_new_footprint := false
		for cut: Dictionary in n04_cuts:
			if not cut.bounds.grow(.003).has_point(point): continue
			var outline := PackedVector2Array()
			for p: Vector3 in cut.verts: outline.append(Vector2(p.x,p.z))
			if Geometry2D.is_point_in_polygon(point,outline):
				is_new_footprint = true
				break
		if is_new_footprint: continue
		compared += 1
		var hit := _ray(map.get_world_3d(),probes[i])
		_check(not hit.is_empty() and absf(hit.position.y-levels[i])<.0001,"unchanged hold or earlier road")
	for lane in terrain.n04_spans.size():
		var span:Vector2 = terrain.n04_spans[lane]
		var owner := "N04Arm%d" % (lane+1)
		for i in int((span.y-span.x)/.253):
			var s:=span.x+.293+i*.253
			if s >= span.y-.2: continue
			var pos:Vector3=terrain.n04_center_at(s)
			var right:Vector2=terrain.n04_right_at(s)
			var samples: Array[float] = [-3.48,-2.6,-1.4,-.16,0.,.16,1.4,2.6,3.48]
			for side in [-1.0,1.0]:
				var pave: float = terrain.n04_pave_extent_at(s,side)
				var cut: float = terrain.n04_cut_extent_at(s,side)
				samples.append_array([side*3.6,side*lerpf(3.66,pave,.5),side*lerpf(pave,cut,.7)])
			for u in samples:
				var y:float=terrain.n04_surface_y(s,u)
				var p:=_world(pos,right,u,y)
				var hit := _ray(map.get_world_3d(),p)
				var exact := not hit.is_empty() and String(hit.collider.get_parent().name).begins_with(owner)
				_check(exact,"native N04 floor %.3f/%.3f" % [s,u])
				if exact:
					var err:=absf(hit.position.y-y)
					max_error=maxf(max_error,err)
					_check(err < .006,"surface within 6mm under carved geometry")
					_check(_ray(map.get_world_3d(),p,[hit.rid]).is_empty(),"no duplicate floor")
	print("N04 road %d/%d, %d control floors, worst sampler drift %.3fmm" % [tested-failed,tested,compared,max_error*1000.])
	quit(int(failed>0))
