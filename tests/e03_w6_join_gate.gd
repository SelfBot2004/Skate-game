extends "res://tests/e01_customs_join_gate.gd"
const JOIN_ENTRY:="res://examples/breakwater_r74/e03_w6_join/E03W6JoinedQA.tscn"
const OLD_WEST=preload("res://examples/breakwater_r74/network_holds/e03_j17_approach_holds.gd")
const OLD_EAST=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")
const EAST_ROW=preload("res://examples/breakwater_r74/e03_w6_join/upper_hold.gd").ROW

class SourceWest:
	extends "res://examples/breakwater_r74/terrain/e03_j17_approach_recovered.gd"
	func _ready()->void:pass

class SourceEast:
	extends "res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd"
	func _ready()->void:pass

func signature(spec:Dictionary)->PackedByteArray:
	var a:=spec.duplicate(true)
	a.erase("body")
	return var_to_bytes(a)

func polygon(verts:Variant)->Array:
	var p:Array=[]
	for v:Variant in verts:p.append([v.x,v.z] if v is Vector3 else [v.x,v.y])
	return p

func run()->void:
	var baseline:=Node3D.new()
	var west:=SourceWest.new()
	west.grid=west.load_json(west.TERRAIN).grid
	west.name="R74Terrain"
	west.e03_j17_approach_installed=west._e03_j17_approach_prepare()
	baseline.add_child(west)
	var old_panel:=OLD_WEST.new()
	old_panel.approved_spans.assign([Vector2(198.75,223.25)])
	old_panel.route="E03"
	old_panel.native_prefix="e03_j17_approach"
	old_panel.approved_cut_half=4.33
	baseline.add_child(old_panel)
	root.add_child(baseline)
	for i in 5:await physics_frame
	var start:Dictionary=old_panel.installed.get("E03Section01StartHold",{})
	check(old_panel.installed.size()==2 and not start.is_empty(),"exact original asymmetric west fixture stops")
	var wanted_start:=signature(start)
	var end_data:=SourceEast.new()
	end_data.grid=west.grid
	var row:=EAST_ROW.duplicate()
	row.profile=west._e03_j17_approach_profile
	end_data._batch_by_id[row.id]=row
	var old_tail:=OLD_EAST.new()
	var wanted_end:=signature(old_tail._cap_spec(end_data,row,253.5,1.,"E03OuterEndHold"))
	old_tail.free()
	end_data.free()
	baseline.queue_free()
	for i in 4:await physics_frame
	var scene:Node3D=load(JOIN_ENTRY).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.wide_link_ready,"closed E03 trial fully generated")
	if not t.wide_link_ready:
		print("E03_W6 ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var lower:=scene.get_node("E03J17ApproachHolds")
	var upper:=scene.get_node("E03OuterFarHold")
	var far0:Dictionary=lower.installed.get("E03Section01StartHold",{})
	var far1:Dictionary=upper.installed.get("E03OuterEndHold",{})
	check(lower.installed.size()==1 and upper.installed.size()==1,"only real far boundaries have barriers")
	check(not far0.is_empty() and signature(far0)==wanted_start,"original far west cap exactly retained")
	check(not far1.is_empty() and signature(far1)==wanted_end,"original far east cap exactly retained")
	var outlines:Array=[]
	var capsules:=0
	for cap:Dictionary in [far0,far1]:
		if cap.is_empty():continue
		outlines.append(polygon(cap.footprint))
		var h:=Vector2(-cap.axis.y,cap.axis.x)
		var shape:=CapsuleShape3D.new()
		shape.radius=.22
		shape.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var p:=Vector3(xy.x,cap.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(h.x,0.,h.y)*.75*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==cap.body,["far cap lateral point",u,direction])
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=shape
				q.transform=Transform3D(Basis.IDENTITY,p+off+Vector3.UP*.34)
				q.motion=-off*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["native barrier sweep",u,direction,result])
				capsules+=1
	var max_delta:=0.
	var floor_samples:=0
	var duplicate_samples:=0
	for i in 455:
		var s:=lerpf(199.01,253.25,float(i)/454.)
		for u:float in [-3.62,-3.47,-2.39,-.22,0.,.25,1.41,2.22,3.47,3.81]:
			var p:Vector3=t._e03_j17_approach_xyz(s,u,Vector2(198.75,253.5))
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(delta<=.008 and String(hit.collider.get_parent().name).begins_with("E03J17Approach"),
				["joined native asphalt/kerb",s,u,delta])
			if is_finite(delta):max_delta=maxf(max_delta,delta)
			floor_samples+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.065,p-Vector3.UP*.17,hit.rid).is_empty(),["no duplicate macro substrate",s])
				duplicate_samples+=1
	for station:float in [223.25,234.25]:
		for u:float in [-3.,-2.,-1.,0.,1.,2.,3.]:
			var a:Vector3=t._e03_j17_approach_xyz(station-.7,u,Vector2(198.75,253.5))+Vector3.UP*.65
			var b:Vector3=t._e03_j17_approach_xyz(station+.7,u,Vector2(198.75,253.5))+Vector3.UP*.65
			check(ray(a,b).is_empty() and ray(b,a).is_empty(),["old inside endpoints have no guard",station,u])
	var export_path:=OS.get_environment("E03_W6_JOIN_FOOTPRINT")
	if not export_path.is_empty():
		var cuts:Array=[]
		var fresh:Array=[]
		var stations:Array=t.build_stations(Vector2(198.75,253.5))
		for i in t.join_records.size():
			var rec:Dictionary=t.join_records[i]
			var poly:=polygon(rec.verts)
			check(rec in t._e03_j17_approach_cuts,["actual installed polygon",i])
			cuts.append(poly)
			if stations[i]>=223.25 and stations[i+1]<=234.25:fresh.append(poly)
		var output:=FileAccess.open(export_path,FileAccess.WRITE)
		check(output!=null,"native footprint export writable")
		if output!=null:output.store_string(JSON.stringify({"whole":cuts,"gap":fresh,"unchanged_caps":outlines}))
	print("E03_W6 ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,15),
		"new_hard_m":11.,"joined_hard_m":54.75,"shipyard_alignment_max_m":1.3,"floor_rays":floor_samples,
		"no_duplicate_ground_rays":duplicate_samples,"barrier_rays":capsules,"barrier_capsules":capsules,"max_floor_delta_mm":max_delta*1000.}))
	quit(int(not errors.is_empty()))
