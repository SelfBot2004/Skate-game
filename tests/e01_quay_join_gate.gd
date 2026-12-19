extends "res://tests/e01_customs_join_gate.gd"
const TRIAL := "res://examples/breakwater_r74/e01_quay_join/E01QuayJoinQA.tscn"
const EAST_HOLDER := "E01EastHolds"
const WEST_HOLDER := "RoadBatchHolds"
const FAR := [["RoadBatchHolds","E01CustomsLinkStartHold"],["E01EastHolds","E01Section01EndHold"]]

func cap_signature(s:Node,key:Array)->Dictionary:
	var copy:Dictionary=s.get_node(key[0]).installed.get(key[1],{}).duplicate(true)
	copy.erase("body")
	return copy

func point(t:Node,at:float,u:float)->Vector3:
	if at<151.25:return road_point(t,ID,at,u)
	if at>154.25:
		var p:Vector3=t.e01_east_center_at(at)
		var n:Vector2=t.e01_east_right_at(at)
		return Vector3(p.x+n.x*u,t.e01_east_surface_y(at,u),p.z+n.y*u)
	return t._quay_xyz(at,u)

func poly_list(cuts:Array)->Array:
	var out:Array=[]
	for cut:Dictionary in cuts:
		var p:Array=[]
		for v:Vector3 in cut.verts:p.append([v.x,v.z])
		out.append(p)
	return out

func west_installed(t:Node)->Array:
	var occupied:Dictionary=t._batch_bins
	t._batch_bins={}
	var emitted:Dictionary=t._batch_build(t._batch_by_id[ID],Vector2(96.5,151.25))
	t._batch_bins=occupied
	var result:Array=emitted.get("cuts",[])
	for clip:Dictionary in result:
		var found:=false
		for key:Vector2i in t._batch_cells(clip.bounds):
			if clip in occupied.get(key,[]):found=true
		check(found,["exact west cut already installed",clip.bounds])
	return poly_list(result)

func run()->void:
	var baseline_path:=OS.get_environment("E01_QUAY_BASELINE")
	var generate_baseline:=OS.get_environment("E01_QUAY_BASELINE_ONLY")=="1"
	if baseline_path.is_empty():
		printerr("Set E01_QUAY_BASELINE to a writable baseline file")
		quit(1)
		return
	if generate_baseline:
		var original:Node3D=load(ENTRY).instantiate()
		root.add_child(original)
		for i in 24:await physics_frame
		var caps:Array=[]
		for pair:Array in FAR:
			var sig:=cap_signature(original,pair)
			check(not sig.is_empty(),["baseline outer cap",pair])
			caps.append(Marshalls.variant_to_base64(sig))
		var terrain:=original.get_node("R74Terrain")
		var old_west:=west_installed(terrain)
		var old_east:=poly_list(terrain._e01_east_cuts)
		var out:=FileAccess.open(baseline_path,FileAccess.WRITE)
		check(out!=null,"baseline report writable")
		if out!=null:
			out.store_string(JSON.stringify({"caps":caps,"west":old_west,"east":old_east,"failures":errors}))
			out.close()
			if errors.is_empty():
				var sentinel:=FileAccess.open(baseline_path+".gate-ready",FileAccess.WRITE)
				if sentinel!=null:sentinel.close()
		print("E01_QUAY_BASELINE ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,10)}))
		quit(int(not errors.is_empty()))
		return
	var ready_path:=baseline_path+".gate-ready"
	var scene:Node3D=load(TRIAL).instantiate()
	root.add_child(scene)
	for i in 36:await physics_frame
	var counter:=0
	while not FileAccess.file_exists(ready_path) and counter<4200:
		counter+=1
		await physics_frame
	var prior:Variant=JSON.parse_string(FileAccess.get_file_as_string(baseline_path))
	if not prior is Dictionary or not prior.has("failures") or not prior.failures.is_empty():
		printerr("Missing successful baseline cap snapshot")
		quit(1)
		return
	var baseline_west:Array=prior.west
	var baseline_east:Array=prior.east
	var t:=scene.get_node("R74Terrain")
	check(t.quay_bridge_ready and t.batch_rejected.is_empty(),["exact opt-in and source install",t.batch_rejected])
	if not t.quay_bridge_ready:
		print("E01_QUAY ",JSON.stringify({"checks":checks,"failures":errors}))
		quit(1)
		return
	var west:=scene.get_node(WEST_HOLDER)
	var east:=scene.get_node(EAST_HOLDER)
	check(west.closed_ready and east.closed_ready and west.installed.size()==79 and east.installed.size()==1
		and not west.installed.has(ID+"EndHold") and not east.installed.has("E01Section01StartHold"),
		["only two interior guard bodies removed",west.installed.size(),east.installed.size()])
	var caps_poly:Array=[]
	for i in FAR.size():
		var pair:Array=FAR[i]
		var raw:Dictionary=scene.get_node(pair[0]).installed.get(pair[1],{})
		check(Marshalls.variant_to_base64(cap_signature(scene,pair))==prior.caps[i],["byte exact far panel",pair])
		if raw.is_empty():continue
		var poly:Array=[]
		for p:Vector2 in raw.footprint:poly.append([p.x,p.y])
		caps_poly.append(poly)
		var heading:=Vector2(-raw.axis.y,raw.axis.x)
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=raw.xz+raw.axis*float(raw.width)*u
			var p:=Vector3(xy.x,raw.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(heading.x,0.,heading.y)*.37*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==raw.body,["far panel ray",pair,u,direction])
	var max_delta:=0.
	var duplicates:=0
	var floor_hits:=0
	for i in 129:
		var at:=lerpf(150.87,154.63,float(i)/128.)
		for u:float in [-3.55,-1.61,-.237,0.,.244,1.73,3.55,3.96,4.44,5.40]:
			var p:=point(t,at,u)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var delta:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			var collider:=String(hit.collider.get_parent().name) if not hit.is_empty() else ""
			check((collider.begins_with(ID) or collider.begins_with("E01East")) and delta<=.008,
				["short road/positive footway ray",at,u,delta,collider])
			if is_finite(delta):max_delta=maxf(max_delta,delta)
			floor_hits+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.07,p-Vector3.UP*.16,hit.rid).is_empty(),["only one native floor",at])
				duplicates+=1
	var crossing_rays:=0
	for u:float in [-3.,-2.,-1.,0.,1.,2.,3.,4.4]:
		var a:=point(t,150.75,u)+Vector3.UP*.65
		var b:=point(t,154.75,u)+Vector3.UP*.65
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["former stop sites traverse",u])
		crossing_rays+=2
	var compare:=west_installed(t)
	var applied:int=0
	for cut:Dictionary in t.quay_bridge_cuts:
		check(cut in t._e01_east_cuts,["new cut present once in native macro",cut.bounds])
		applied+=1
	var path:=OS.get_environment("E01_QUAY_FOOTPRINT")
	if not path.is_empty():
		var output:=FileAccess.open(path,FileAccess.WRITE)
		check(output!=null,"native footprint export open")
		if output!=null:
			output.store_string(JSON.stringify({"baseline_west":baseline_west,"baseline_east":baseline_east,
				"trial_west":compare,"trial_east":poly_list(t._e01_east_cuts),
				"new_joint":poly_list(t.quay_bridge_cuts),"outer_caps":caps_poly}))
	print("E01_QUAY ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,30),
		"new_hard_m":3.0,"joined_hard_m":73.75,"analytic_floor_delta_mm":max_delta*1000.,
		"road_and_footway_rays":floor_hits,"single_floor_rays":duplicates,"former_cap_free_rays":crossing_rays,"applied_cuts":applied}))
	quit(int(not errors.is_empty()))
