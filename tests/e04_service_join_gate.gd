extends "res://tests/e01_customs_join_gate.gd"
const TEST:="res://examples/breakwater_r74/e04_service_join/EastE04ServiceJoinQA.tscn"
const ID4:="E04P71Approach"
const HOLD=preload("res://examples/breakwater_r74/e04_p71_approach/e04_p71_holds.gd")
const SPAN:=Vector2(15.5,92.75)

func shape(cap:Dictionary)->PackedByteArray:
	var q:=cap.duplicate(true)
	for key:String in ["id","body","span_id"]:q.erase(key)
	return var_to_bytes(q)

func outline(vertices:Variant)->Array:
	var p:Array=[]
	for v:Variant in vertices:p.append([v.x,v.z] if v is Vector3 else [v.x,v.y])
	return p

func run()->void:
	var scene:Node3D=load(TEST).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("RoadBatchHolds")
	var road:Dictionary=t._batch_by_id.get(ID4,{})
	check(t.batch_rejected.is_empty() and not road.is_empty(),["E04 revised exact row installed",t.batch_rejected])
	if road.is_empty():
		print("E04_SERVICE ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	check(h.closed_ready and t.quay_bridge_ready and t._batch_by_id.has("E02LowerJoin") and not t._batch_by_id.has("E04Upper"),
		"other released East QA fixtures mounted without alteration")
	check(not t._batch_by_id.has("E04Lower") and road.start_m==15.5 and road.end_m==92.75,
		"single joined E04 row, exactly 35.25m new")
	var east:Dictionary=h.installed.get(ID4+"EndHold",{})
	var west:Dictionary=h.installed.get(ID4+"StartHold",{})
	var historical:=road.duplicate(false)
	historical.id="E04Upper"
	historical.start_m=76.5
	t._batch_by_id[historical.id]=historical
	var old_holder:=HOLD.new()
	var exact:Dictionary=old_holder._cap_spec(t,historical,92.75,1.,"E04UpperEndHold")
	var exact_west:Dictionary=old_holder._cap_spec(t,road,15.5,-1.,"E04P71ApproachStartHold")
	old_holder.free()
	t._batch_by_id.erase(historical.id)
	check(not east.is_empty() and not exact.is_empty() and shape(east)==shape(exact),"E04 Upper original far stop exact")
	check(not west.is_empty() and not exact_west.is_empty() and shape(west)==shape(exact_west),"published P71 outer stop exact")
	var caps:Array=[]
	var checked_stops:=0
	for cap:Dictionary in [east,west]:
		if cap.is_empty():continue
		caps.append(outline(cap.footprint))
		var tangent:=Vector2(-cap.axis.y,cap.axis.x)
		var player:=CapsuleShape3D.new()
		player.radius=.22
		player.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var at:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var c:=Vector3(at.x,cap.bottom+.65,at.y)
			for sign:float in [-1.,1.]:
				var step:=Vector3(tangent.x,0.,tangent.y)*.75*sign
				var hit:=ray(c+step,c-step)
				check(not hit.is_empty() and hit.collider==cap.body,["panel physical in both directions",cap.id,u,sign])
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=player
				q.transform=Transform3D(Basis.IDENTITY,c+step+Vector3.UP*.35)
				q.motion=-step*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["cap sweep",cap.id,u,sign,result])
				checked_stops+=1
	var floors:=0
	var singles:=0
	var peak:=0.
	for i in 717:
		var s:=lerpf(15.77,92.47,float(i)/716.)
		for u:float in [-3.10,-2.81,-1.63,-.21,0.,.312,1.36,2.67,3.21,lerpf(3.16,t._bend_pave(s),.55)]:
			var p:=road_point(t,ID4,s,u)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var d:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(d<=.008 and String(hit.collider.get_parent().name).begins_with(ID4),["native joined pavement",s,u,d])
			if is_finite(d):peak=maxf(peak,d)
			floors+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.07,p-Vector3.UP*.19,hit.rid).is_empty(),["single owner floor",s])
				singles+=1
	for retired:float in [20.5,41.25,76.5]:
		for u:float in [-2.,0.,2.]:
			var a:=road_point(t,ID4,retired-.7,u)+Vector3.UP*.62
			var b:=road_point(t,ID4,retired+.7,u)+Vector3.UP*.62
			check(ray(a,b).is_empty() and ray(b,a).is_empty(),["retired interior cap clear",retired,u])
	var output:=OS.get_environment("E04_SERVICE_FOOTPRINT")
	if not output.is_empty():
		var bin:Dictionary=t._batch_bins
		t._batch_bins={}
		var d:Dictionary=t._batch_build(road,SPAN)
		t._batch_bins=bin
		var whole:Array=[]
		var new:Array=[]
		var st:Array=t._batch_stations(road,SPAN)
		for i in d.cuts.size():
			var cut:Dictionary=d.cuts[i]
			var p:=outline(cut.verts)
			whole.append(p)
			if st[i]>=41.25 and st[i+1]<=76.5:new.append(p)
			var found:=false
			for k:Vector2i in t._batch_cells(cut.bounds):
				if cut in bin.get(k,[]):found=true
			check(found,["road cut is installed in actual macro owner",i])
		var file:=FileAccess.open(output,FileAccess.WRITE)
		check(file!=null,"exact emitted footprint evidence")
		if file!=null:file.store_string(JSON.stringify({"new":new,"whole":whole,"caps":caps}))
	print("E04_SERVICE ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,15),
		"new_hard_m":35.25,"joined_hard_m":77.25,"floor_rays":floors,"single_support_rays":singles,
		"cap_rays":checked_stops,"cap_capsules":checked_stops,"max_floor_delta_mm":peak*1000.}))
	quit(int(not errors.is_empty()))
