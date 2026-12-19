extends "res://tests/e01_customs_join_gate.gd"
const PATH:="res://examples/breakwater_r74/e06_p72_shared_grade/E06P72SharedGradeQA.tscn"
const BASE_SPAN:=Vector2(9.75,36.5)
const SPAN:=Vector2(9.75,55.75)
const OLD_HOLD=preload("res://examples/breakwater_r74/network_holds/network_road_holds.gd")

class Source:
	extends "res://examples/breakwater_r74/terrain/e06_workshop_closed.gd"
	func _ready()->void:pass

func outline(vs:Variant)->Array:
	var a:Array=[]
	for v:Variant in vs:a.append([v.x,v.z] if v is Vector3 else [v.x,v.y])
	return a

func cap_sig(s:Dictionary)->PackedByteArray:
	var a:=s.duplicate(true)
	a.erase("body")
	return var_to_bytes(a)

func run()->void:
	var shim:=Node3D.new()
	var src:=Source.new()
	src.grid=src.load_json(src.TERRAIN).grid
	src.r401_central_spans.assign([BASE_SPAN])
	src.r401_central_installed=src._r401_central_prepare()
	src.name="R74Terrain"
	shim.add_child(src)
	var h0:=OLD_HOLD.new()
	h0.approved_spans.assign([BASE_SPAN])
	h0.route="E06"
	h0.native_prefix="r401_central"
	h0.approved_cut_half=5.36
	shim.add_child(h0)
	root.add_child(shim)
	for i in 5:await physics_frame
	var old:Dictionary=h0.installed.get("E06Section01StartHold",{})
	check(h0.installed.size()==2 and not old.is_empty(),"old PC approach original stop reference")
	var exact:=cap_sig(old)
	shim.queue_free()
	for i in 4:await physics_frame
	var scene:Node3D=load(PATH).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	check(t.shared_ready and t.r401_central_spans==[SPAN],"one closed driveway grade trial installed")
	if not t.shared_ready:
		print("E06_P72_SHARED ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1);return
	var left:=scene.get_node("R401CentralHolds")
	var other:=scene.get_node("P72ApproachFarHold")
	var start:Dictionary=left.installed.get("E06Section01StartHold",{})
	var end:Dictionary=other.installed.get("E06P72SharedEndHold",{})
	var access:Dictionary=other.installed.get("P72DrivewayMouthHold",{})
	check(left.closed_ready and other.closed_ready and left.installed.size()==1 and other.installed.size()==2,
		"two road stops plus one separate driveway-mouth closure")
	check(not start.is_empty() and cap_sig(start)==exact,"original west stop footprint and body-height exact")
	check(not end.is_empty() and end.terminal==55.75 and not access.is_empty(),"new cap before J21 and driveway-mouth cap present")
	var cap_polys:Array=[]
	var capsule_hits:=0
	for cap:Dictionary in [start,end,access]:
		if cap.is_empty():continue
		cap_polys.append(outline(cap.footprint))
		var side:=Vector2(-cap.axis.y,cap.axis.x)
		var shape:=CapsuleShape3D.new()
		shape.radius=.22
		shape.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var centre:=Vector3(xy.x,cap.bottom+.65,xy.y)
			for dir:float in [-1.,1.]:
				var dd:=Vector3(side.x,0.,side.y)*dir*.70
				var hit:=ray(centre+dd,centre-dd)
				check(not hit.is_empty() and hit.collider==cap.body,["physical cap panel",cap.id,u,dir])
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=shape
				q.transform=Transform3D(Basis.IDENTITY,centre+dd+Vector3.UP*.33)
				q.motion=-dd*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["physical cap capsule",cap.id,u,dir])
				capsule_hits+=1
	var peak:=0.
	var floor_count:=0
	var no_double:=0
	for i in 251:
		var s:=lerpf(45.02,55.48,float(i)/250.)
		for u:float in [-4.6,-3.85,-2.73,-1.38,-.23,0.,.214,1.37,2.69,3.02]:
			var p:Vector3=t._r401_central_xyz(s,u,SPAN)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var dy:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(dy<=.008 and String(hit.collider.get_parent().name).begins_with("E06Workshop"),["road-only/shared short floor",s,u,dy])
			if is_finite(dy):peak=maxf(peak,dy)
			floor_count+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.065,p-Vector3.UP*.19,hit.rid).is_empty(),["one native owner across driveway interval",s])
				no_double+=1
	var grade_max:=0.
	var grade_checks:=0
	var seam_max:=0.
	var outside_count:=0
	var outside_delta:=0.
	for s:float in [47.68,48.0,48.4,49.0,49.6,50.,50.4,51.,51.6,52.0,52.31]:
		var edge:float=t._closed_cut_half_at(s,1.)
		var last:Vector3=t._r401_central_xyz(s,2.66,SPAN)
		var from:=ray(last+Vector3.UP*.045,last-Vector3.UP*.035)
		check(not from.is_empty(),"native carriageway links to apron")
		for i in range(1,25):
			var u:=lerpf(2.66,edge+.12,float(i)/24.)
			var p:Vector3=t._r401_central_xyz(s,u,SPAN)
			if u>edge:
				var xy:Vector2=t._r401_central_xz(s,u)
				p=Vector3(xy.x,t.macro_y(xy),xy.y)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			# Deliberately skip ray tops within/next to the physical held cap,
			# then separately verify that cap bidirectionally above.
			if not access.is_empty() and u>3.48 and u<3.76:
				last=p
				continue
			var err:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(err<=.008,["full measured apron and outside landing grade",s,u,err])
			if not hit.is_empty():
				var grade:=absf(hit.position.y-last.y)/p.distance_to(last)
				grade_max=maxf(grade_max,grade*100.)
				check(grade<=.065,["driveway grade remains traversable up to held mouth",s,u,grade])
				if u>edge:
					outside_delta=maxf(outside_delta,err)
					outside_count+=1
					check(hit.collider.name=="MacroFormationCollision",["neighbour parking floor owner untouched",s,u])
			last=p
			grade_checks+=1
		var at:Vector3=t._r401_central_xyz(s,edge,SPAN)
		var xz:Vector2=t._r401_central_xz(s,edge)
		seam_max=maxf(seam_max,absf(at.y-t.macro_y(xz)))
	var old_site:Vector3=t._r401_central_xyz(45.5,0.,SPAN)
	check(ray(old_site+Vector3(0.,.61,-.80),old_site+Vector3(0.,.61,.8)).is_empty(),"previous internal far stop is absent")
	var file:=OS.get_environment("E06_P72_SHARED_FOOTPRINT")
	if not file.is_empty():
		var all:Array=[]
		var shared:Array=[]
		var a:Array=[]
		var b:Array=[]
		var knots:Array=t._r401_central_stations(SPAN)
		for i in t._r401_central_cuts.size():
			var poly:=outline(t._r401_central_cuts[i].verts)
			all.append(poly)
			if knots[i]>=47. and knots[i+1]<=53.:shared.append(poly)
			if knots[i]>=45.5 and knots[i+1]<=47.:a.append(poly)
			if knots[i]>=53. and knots[i+1]<=55.75:b.append(poly)
		var out:=FileAccess.open(file,FileAccess.WRITE)
		check(out!=null,"exact shared footprint export")
		if out!=null:out.store_string(JSON.stringify({"whole":all,"protected_shared":shared,"roadonly_a":a,"roadonly_b":b,"caps":cap_polys}))
	print("E06_P72_SHARED ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,20),
		"ordinary_new_protected_clear_m":4.25,"protected_shared_pad_m":6.,"overall_continuous_hard_geometry_m":46.,
		"native_floor_rays":floor_count,"no_duplicate_ground_rays":no_double,"native_apron_grade_rays":grade_checks,"actual_outside_parking_rays":outside_count,
		"outside_parking_floor_delta_mm":outside_delta*1000.,"native_drive_cross_grade_max_pct":grade_max,
		"apron_native_edge_join_delta_mm":seam_max*1000.,"max_floor_delta_mm":peak*1000.,"bidirectional_cap_ray_checks":capsule_hits,"bidirectional_cap_capsule_checks":capsule_hits}))
	quit(int(not errors.is_empty()))
