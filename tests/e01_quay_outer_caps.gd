extends "res://tests/e01_customs_join_gate.gd"
const OldEast = preload("res://examples/breakwater_r74/network_holds/network_road_holds.gd")
const OldWest = preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")
const NewEast = preload("res://examples/breakwater_r74/e01_quay_join/quay_east_holds.gd")
const NewWest = preload("res://examples/breakwater_r74/e01_quay_join/quay_west_holds.gd")

class LeanOld:
	extends "res://examples/breakwater_r74/e01_customs_join/e01_customs_join_terrain.gd"
	func _ready()->void:pass

class LeanNew:
	extends "res://examples/breakwater_r74/e01_quay_join/e01_quay_terrain.gd"
	func _ready()->void:pass

func build(active:bool)->Node3D:
	var scene:=Node3D.new()
	var t:Node3D=LeanNew.new() if active else LeanOld.new()
	t.name="R74Terrain"
	var td:Dictionary=t.load_json(t.TERRAIN)
	t.grid=td.grid
	t.n02_half_width_m=3.65
	t.n02_pave_half_m=5.61
	t.n02_cut_half_m=6.26
	check(t._e01_east_prepare(),"exact recovered E01 survey/hold data")
	var row:Dictionary={"id":ID,"road":"E01","section":"left","width_m":7.3,"start_m":96.5,"end_m":151.25,
		"left_pave_m":5.61,"right_pave_m":3.99,"left_cut_m":6.26,"right_cut_m":4.48,"profile":t._e01_east_profile}
	t._batch_by_id[ID]=row
	t.road_rows.append(row)
	t.e01_east_installed=not t._e01_east_build(Vector2(154.25,170.25)).is_empty()
	if active:t.quay_bridge_ready=t.e01_east_installed and t.quay_bridge_cuts.size()==14
	check(t.e01_east_installed,"exact E01 East native geometry")
	scene.add_child(t)
	var e:Node3D=NewEast.new() if active else OldEast.new()
	var w:Node3D=NewWest.new() if active else OldWest.new()
	e.name="E01EastHolds"
	e.route="E01"
	e.native_prefix="e01_east"
	e.approved_spans.assign([Vector2(154.25,170.25)])
	w.name="RoadBatchHolds"
	scene.add_child(e)
	scene.add_child(w)
	return scene

func signature(spec:Dictionary)->Dictionary:
	var copy:=spec.duplicate(true)
	copy.erase("body")
	return copy

func run()->void:
	var original:=build(false)
	root.add_child(original)
	for i in 6:await physics_frame
	var west:Dictionary=original.get_node("RoadBatchHolds").installed
	var east:Dictionary=original.get_node("E01EastHolds").installed
	check(east.size()==2 and west.size()==2 and east.has("E01Section01StartHold") and west.has(ID+"EndHold"),"original four physical panels")
	var before:Array=[signature(west.get(ID+"StartHold",{})),signature(east.get("E01Section01EndHold",{}))]
	original.queue_free()
	for i in 4:await physics_frame
	var trial:=build(true)
	root.add_child(trial)
	for i in 6:await physics_frame
	west=trial.get_node("RoadBatchHolds").installed
	east=trial.get_node("E01EastHolds").installed
	check(east.size()==1 and west.size()==1 and not east.has("E01Section01StartHold") and not west.has(ID+"EndHold"),"only interior guards omitted")
	check(trial.get_node("E01EastHolds").closed_ready,"end hold still physically registered")
	var rays:=0
	var capsule_hits:=0
	for i in 2:
		var spec:Dictionary=west.get(ID+"StartHold",{}) if i==0 else east.get("E01Section01EndHold",{})
		check(not spec.is_empty() and var_to_bytes(signature(spec))==var_to_bytes(before[i]),["exact physical cap spec",i])
		if spec.is_empty():continue
		var h:=Vector2(-spec.axis.y,spec.axis.x)
		var capsule:=CapsuleShape3D.new()
		capsule.radius=.22
		capsule.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=spec.xz+spec.axis*float(spec.width)*u
			var p:=Vector3(xy.x,spec.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(h.x,0.,h.y)*.75*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==spec.body,["bidirectional panel ray",i,u,direction])
				rays+=1
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=capsule
				q.transform=Transform3D(Basis.IDENTITY,p+off+Vector3.UP*.24)
				q.motion=-off*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,
					["bidirectional capsule stop",i,u,direction,result])
				capsule_hits+=1
	print("E01_QUAY_OUTER ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,15),
		"bidirectional_rays":rays,"bidirectional_capsules":capsule_hits}))
	quit(int(not errors.is_empty()))
