extends "res://tests/e01_customs_join_gate.gd"
const TRIAL:="res://examples/breakwater_r74/n02_k319_join/N02K319JoinQA.tscn"
const WEST:="NorthN02S20775"
const SRC=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func run()->void:
	var s:Node3D=load(TRIAL).instantiate()
	root.add_child(s)
	for _i in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var wh:=s.get_node("RoadBatchHolds")
	var ph:=s.get_node("P75ApproachHolds")
	check(t.k319_ready and t.batch_rejected.is_empty(),["K3-19 native setup",t.batch_rejected])
	check(wh.closed_ready and ph.closed_ready and ph.installed.size()==3 and wh.installed.size()==t.road_rows.size()*2-1,
		["only inside construction caps omitted",wh.installed.size(),ph.installed.size()])
	if not t.k319_ready:
		print("N02_K319_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var maxerr:=0.
	var columns:=0
	for i in 241:
		var at:=lerpf(216.89,237.91,float(i)/240.)
		for u:float in [-4.09,-3.742,-3.51,-2.509,-.071,.049,.411,1.66,3.571,3.746,4.10]:
			var p:Vector3=road_point(t,WEST,at,u) if at<217.25 else t.k319_point(at,u)
			var h:=ray(p+Vector3.UP*.066,p-Vector3.UP*.04)
			var owner:=String(h.collider.get_parent().name) if not h.is_empty() else ""
			var e:=absf(h.position.y-p.y) if not h.is_empty() else INF
			check((owner.begins_with("N02P75") or owner.begins_with(WEST) or owner.begins_with("P75RoadWest")) and e<.008,["native road and kerbs",at,u,owner,e])
			if not h.is_empty():
				maxerr=maxf(maxerr,e)
				check(ray(p+Vector3.UP*.066,p-Vector3.UP*.145,h.rid).is_empty(),["no old inward feather or duplicate terrain",at,u])
			columns+=1
	var cap_rays:=0
	var original:=SRC.new()
	var got:Dictionary=wh.installed.get(WEST+"StartHold",{}).duplicate(true)
	var prior:Dictionary=original._cap_spec(t,t._batch_by_id[WEST],207.75,-1.,WEST+"StartHold")
	got.erase("body")
	check(got==prior and not prior.is_empty(),"old start cap exact")
	original.free()
	for h:Array in [[WEST+"StartHold",wh.installed.get(WEST+"StartHold",{})],
		["N02P75WestJ05Hold",ph.installed.get("N02P75WestJ05Hold",{})],
		["N02P75EastJ05Hold",ph.installed.get("N02P75EastJ05Hold",{})],
		["N02P75EastOuterHold",ph.installed.get("N02P75EastOuterHold",{})]]:
		var cap:Dictionary=h[1]
		check(not cap.is_empty(),["old far cap exists",h[0]])
		if cap.is_empty():continue
		var axis:Vector2=cap.axis
		var xy:Vector2=cap.xz
		var along:=Vector3(axis.y,0.,-axis.x)*.38
		for ratio:float in [-.43,-.21,0.,.21,.43]:
			var xz:=xy+axis*float(cap.get("width",12.62))*ratio
			var p:=Vector3(xz.x,float(cap.bottom)+.64,xz.y)
			for side:float in [-1.,1.]:
				var hit:=ray(p+along*side,p-along*side)
				check(not hit.is_empty() and hit.collider==cap.body,["original panel",h[0],ratio,side])
				cap_rays+=1
	for u:float in [-3.3,-1.75,0.,1.75,3.3]:
		var a:=road_point(t,WEST,216.58,u)+Vector3.UP*.65
		var b:Vector3=t.k319_point(220.56,u)+Vector3.UP*.65
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["bridge has no retained interior cap",u])
	var path:=OS.get_environment("N02_K319_EXACT")
	if not path.is_empty():
		var rings:Dictionary={}
		for entry:Array in [["new_join",t.k319_new_cuts],["original_overlap",t.k319_old_cuts],["reprofiled_existing",t.k319_taper_cuts]]:
			var pieces:Array=[]
			for row:Dictionary in entry[1]:
				var outline:Array=[]
				for p:Vector3 in row.verts:outline.append([p.x,p.z])
				pieces.append(outline)
			rings[entry[0]]=pieces
		var file:=FileAccess.open(path,FileAccess.WRITE)
		check(file!=null,"exact witness writable")
		if file!=null:file.store_string(JSON.stringify(rings))
	print("N02_K319_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(), "failures":errors.slice(0,22),
		"new_hard_m":2.75,"new_hard_s_m":[217.25,220.],"continuous_hard_m":31.25,"continuous_hard_s_m":[207.75,239.],
		"old_stop_rays":cap_rays,"native_columns":columns,"max_floor_error_mm":maxerr*1000.}))
	quit(int(not errors.is_empty()))
