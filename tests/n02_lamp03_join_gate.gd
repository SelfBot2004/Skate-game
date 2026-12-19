extends "res://tests/e01_customs_join_gate.gd"
const TRIAL:="res://examples/breakwater_r74/n02_lamp03_join/N02Lamp03JoinQA.tscn"
const WEST:="NorthN02S01975"
const SOURCE=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func run()->void:
	var s:Node3D=load(TRIAL).instantiate()
	root.add_child(s)
	for _i in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var wh:=s.get_node("RoadBatchHolds")
	var eh:=s.get_node("N02ClosedProtections")
	check(t.lamp03_ready and t.batch_rejected.is_empty(),["lamp03 native setup",t.batch_rejected])
	check(wh.closed_ready and eh.generated and eh.installed.size()==5 and wh.installed.size()==t.road_rows.size()*2-1,
		["outside guards and four crossing panels preserved",wh.installed.size(),eh.installed.size()])
	if not t.lamp03_ready:
		print("N02_LAMP03_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var maxerr:=0.
	var columns:=0
	for i in 242:
		var at:=lerpf(71.93,79.03,float(i)/241.)
		for u:float in [-4.12,-3.746,-3.54,-2.578,-.073,.041,.40,1.66,3.571,3.747,4.15]:
			var p:Vector3=road_point(t,WEST,at,u) if at<72.25 else t._n02_xyz(at,u)
			var h:=ray(p+Vector3.UP*.066,p-Vector3.UP*.04)
			var owner:=String(h.collider.get_parent().name) if not h.is_empty() else ""
			var e:=absf(h.position.y-p.y) if not h.is_empty() else INF
			check((owner.begins_with("N02") or owner.begins_with(WEST)) and e<.008,["surveyed single carriageway and kerbs",at,u,owner,e])
			if not h.is_empty():
				maxerr=maxf(maxerr,e)
				check(ray(p+Vector3.UP*.066,p-Vector3.UP*.145,h.rid).is_empty(),["no old feather or duplicate terrain",at,u])
			columns+=1
	var cap_rays:=0
	var cap_src:=SOURCE.new()
	var ab:Dictionary=wh.installed.get(WEST+"StartHold",{})
	var prior:Dictionary=cap_src._cap_spec(t,t._batch_by_id[WEST],19.75,-1.,WEST+"StartHold")
	ab=ab.duplicate(true);ab.erase("body")
	check(not prior.is_empty() and ab==prior,"original batch west end exact")
	cap_src.free()
	for h:Array in [[WEST+"StartHold",wh.installed.get(WEST+"StartHold",{})],["N02EastEndStop",eh.installed.get("N02EastEndStop",{})]]:
		var cap:Dictionary=h[1]
		check(not cap.is_empty(),["old far cap exists",h[0]])
		if cap.is_empty():continue
		var axis:Vector2=cap.axis
		var xy:Vector2=cap.get("xz",cap.get("center_xz",Vector2.INF))
		var along:=Vector3(axis.y,0.,-axis.x)*.38
		for ratio:float in [-.43,-.21,0.,.21,.43]:
			var xz:=xy+axis*float(cap.width)*ratio
			var p:=Vector3(xz.x,float(cap.bottom)+.64,xz.y)
			for side:float in [-1.,1.]:
				var hit:=ray(p+along*side,p-along*side)
				check(not hit.is_empty() and hit.collider==cap.body,["old outer cap ray",h[0],ratio,side])
				cap_rays+=1
	var path:=OS.get_environment("N02_LAMP03_EXACT")
	if not path.is_empty():
		var rings:Dictionary={"native_join":[],"reprofiled_existing":[]}
		for i in t._n02_ready_cuts.size():
			var from_m:float=t._n02_breaks[i]
			var to_m:float=t._n02_breaks[i+1]
			if from_m<72.25 or to_m>78.75:continue
			var key:="native_join" if to_m<=75. else "reprofiled_existing"
			var poly:Array=[]
			for p:Vector3 in t._n02_ready_cuts[i].verts:poly.append([p.x,p.z])
			rings[key].append(poly)
		var file:=FileAccess.open(path,FileAccess.WRITE)
		check(file!=null,"exact cut ledger writable")
		if file!=null:file.store_string(JSON.stringify(rings))
	print("N02_LAMP03_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,24),
		"new_hard_m":2.75,"new_hard_station_m":[72.25,75.],"continuous_hard_m":116.25,"continuous_station_m":[19.75,136.],
		"outside_cap_rays":cap_rays,"crossing_panels_retained":eh.installed.size()-1,
		"native_floor_columns":columns,"maximum_floor_error_mm":maxerr*1000.}))
	quit(int(not errors.is_empty()))
