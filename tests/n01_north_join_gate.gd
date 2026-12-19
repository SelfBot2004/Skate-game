extends "res://tests/e01_customs_join_gate.gd"
const TRIAL:="res://examples/breakwater_r74/n01_north_join/N01NorthJoinQA.tscn"

func run()->void:
	var s:Node3D=load(TRIAL).instantiate()
	root.add_child(s)
	for _i in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var guards:=s.get_node("R401CentralHolds")
	check(t.r401_central_installed and t.r401_central_spans==[Vector2(80.50,211.)],"continuous N01 joined grade")
	check(guards.closed_ready and guards.installed.size()==2,"exact outside-only guards")
	if not t.r401_central_installed:
		print("N01_NORTH_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var max_error:=0.
	var floor_samples:=0
	for i in 234:
		var at:=lerpf(188.30,196.31,float(i)/233.)
		for u:float in [-5.44,-4.72,-3.75,-3.50,-2.526,-.141,.031,.42,1.862,3.57,3.751,3.93]:
			var p:Vector3=t._r401_central_xyz(at,u,Vector2(80.5,211.))
			var h:=ray(p+Vector3.UP*.056,p-Vector3.UP*.041)
			var owner:=String(h.collider.get_parent().name) if not h.is_empty() else ""
			var delta:=absf(h.position.y-p.y) if not h.is_empty() else INF
			check(owner.begins_with("N01NorthJoin") and delta<.008,["single connected native road floor",at,u,owner,delta])
			if not h.is_empty():
				check(ray(p+Vector3.UP*.056,p-Vector3.UP*.13,h.rid).is_empty(),["old feather or substrate duplicates",at,u])
				max_error=maxf(max_error,delta)
			floor_samples+=1
	var controls:=0
	for at:float in [81.2,99.,119.,142.,166.,184.1,199.,204.,210.2]:
		for u:float in [-3.51,-2.,.03,2.2,3.49]:
			var p:Vector3=t._r401_central_xyz(at,u,Vector2(80.5,211.))
			var h:=ray(p+Vector3.UP*.065,p-Vector3.UP*.04)
			check(not h.is_empty() and h.collider.get_parent().name=="N01NorthJoinCarriageway" and absf(h.position.y-p.y)<=.008,
				["retained outer carriageway",at,u])
			controls+=1
	var rays:=0
	for key:String in ["N01Section01StartHold","NorthN01S19550EndHold"]:
		var cap:Dictionary=guards.installed.get(key,{})
		check(not cap.is_empty(),["original far stops",key])
		if cap.is_empty():continue
		var correct:=80.50 if key=="N01Section01StartHold" else 211.
		check(is_equal_approx(float(cap.terminal),correct),["old terminal exact",cap.terminal,correct])
		var ax:Vector2=cap.axis
		var direction:=Vector3(ax.y,0.,-ax.x)*.39
		for q:float in [-.43,-.20,0.,.20,.43]:
			var pt:Vector2=cap.xz+ax*float(cap.width)*q
			var p:=Vector3(pt.x,float(cap.bottom)+.61,pt.y)
			for sign_dir:float in [-1.,1.]:
				var h:=ray(p+direction*sign_dir,p-direction*sign_dir)
				check(not h.is_empty() and h.collider==cap.body,["outside physical stop",key,q,sign_dir])
				rays+=1
	for u:float in [-3.3,-1.8,0.,1.8,3.3]:
		var a:Vector3=t._r401_central_xyz(191.80,u,Vector2(80.5,211.))+Vector3.UP*.66
		var b:Vector3=t._r401_central_xyz(196.14,u,Vector2(80.5,211.))+Vector3.UP*.66
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["interior temporary barriers removed",u])
	var file_path:=OS.get_environment("N01_NORTH_EXACT")
	if not file_path.is_empty():
		var axis:Array=t._r401_central_stations(Vector2(80.50,211.))
		var cuts:Dictionary={"new_join":[],"reprofiled_approach":[],"retained_north_approach":[]}
		for i in t._r401_central_cuts.size():
			var lo:float=axis[i];var hi:float=axis[i+1]
			if hi<=188.50:continue
			var key:="new_join" if lo>=192.5 and hi<=195.5 else ("retained_north_approach" if lo>=195.5 else "reprofiled_approach")
			var ring:Array=[]
			for p:Vector3 in t._r401_central_cuts[i].verts:ring.append([p.x,p.z])
			cuts[key].append(ring)
		var f:=FileAccess.open(file_path,FileAccess.WRITE)
		check(f!=null,"exact geometry witness")
		if f!=null:f.store_string(JSON.stringify(cuts))
	print("N01_NORTH_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,22),
		"new_hard_m":3.,"continuous_hard_m":130.5,"new_hard_s_m":[192.5,195.5],"continuous_hard_s_m":[80.5,211.],
		"floor_support_samples":floor_samples,"outer_approach_control_samples":controls,
		"outside_cap_rays":rays,"max_floor_error_mm":max_error*1000.}))
	quit(int(not errors.is_empty()))
