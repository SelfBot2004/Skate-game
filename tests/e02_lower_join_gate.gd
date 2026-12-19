extends "res://tests/e01_quay_join_gate.gd"
const E02_ENTRY:="res://examples/breakwater_r74/e02_lower_join/EastClosedRoadLinksQA.tscn"
const E02_ID:="E02LowerJoin"
const HOLDER=preload("res://examples/breakwater_r74/road_batch/road_batch_holds.gd")

func outline(verts:Variant)->Array:
	var p:Array=[]
	for v:Variant in verts:
		p.append([v.x,v.z] if v is Vector3 else [v.x,v.y])
	return p

func cap_geometry(spec:Dictionary)->PackedByteArray:
	var copy:=spec.duplicate(true)
	for field:String in ["body","id","span_id"]:copy.erase(field)
	return var_to_bytes(copy)

func run()->void:
	var scene:Node3D=load(E02_ENTRY).instantiate()
	root.add_child(scene)
	for i in 32:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var row:Dictionary=t._batch_by_id.get(E02_ID,{})
	check(not row.is_empty() and t.batch_rejected.is_empty(),["exact E02 link mounted",t.batch_rejected])
	if row.is_empty():
		print("E02_NEW_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors}))
		quit(1)
		return
	var h:=scene.get_node("RoadBatchHolds")
	check(t.quay_bridge_ready and h.closed_ready and h.installed.size()==77 and scene.get_node("E01EastHolds").installed.size()==1,
		["E01 protected, two E02 interior caps removed only",h.closed_ready,h.installed.size()])
	check(not t._batch_by_id.has("E02Lower") and not t._batch_by_id.has("E02Upper") and t.road_rows.size()==39,
		"original E02 slabs are replaced, not overlapped")
	var original_specs:=HOLDER.new()
	var caps:Array=[]
	var ray_total:=0
	var capsule_total:=0
	for i in 2:
		var id:="E02Lower" if i==0 else "E02Upper"
		var old:=row.duplicate(false)
		old.id=id
		old.start_m=10. if i==0 else 22.25
		old.end_m=17. if i==0 else 31.
		var terminal:float=old.start_m if i==0 else old.end_m
		var suffix:="StartHold" if i==0 else "EndHold"
		t._batch_by_id[id]=old
		var spec:Dictionary=h.installed.get(E02_ID+suffix,{})
		var before:Dictionary=original_specs._cap_spec(t,old,terminal,-1. if i==0 else 1.,id+suffix)
		t._batch_by_id.erase(id)
		check(not spec.is_empty() and not before.is_empty() and cap_geometry(spec)==cap_geometry(before),["original far geometry exact",id])
		if spec.is_empty():continue
		caps.append(outline(spec.footprint))
		var d:=Vector2(-spec.axis.y,spec.axis.x)
		var capsule:=CapsuleShape3D.new()
		capsule.radius=.22
		capsule.height=1.49
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=spec.xz+spec.axis*float(spec.width)*u
			var p:=Vector3(xy.x,spec.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(d.x,0.,d.y)*.75*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==spec.body,["old end cap ray",id,u,direction])
				ray_total+=1
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=capsule
				q.transform=Transform3D(Basis.IDENTITY,p+off+Vector3.UP*.24)
				q.motion=-off*2.
				q.collision_mask=1
				var result:=root.world_3d.direct_space_state.cast_motion(q)
				check(result.size()==2 and result[0]>.0 and result[1]<1.,["old end cap capsule",id,u,direction,result])
				capsule_total+=1
	original_specs.free()
	var maxerr:=0.
	var native:=0
	var no_double:=0
	for at:float in [30.29,30.34,30.375,30.41,30.46,30.50,30.55,30.60,30.625,30.66,30.8]:
		var p:=road_point(t,E02_ID,at,2.3725)
		var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
		check(not hit.is_empty() and String(hit.collider.get_parent().name)==E02_ID+"Carriageway",
			["old sensitive split",at])
	for i in 313:
		var at:=lerpf(10.24,30.76,float(i)/312.)
		for u:float in [-5.35,-4.5,-3.76,-3.5,-2.37,-.21,0.,.21,1.52,2.3725,3.46,3.8]:
			var p:=road_point(t,E02_ID,at,u)
			var hit:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var diff:=absf(hit.position.y-p.y) if not hit.is_empty() else INF
			check(diff<=.008 and String(hit.collider.get_parent().name).begins_with(E02_ID),
				["native uninterrupted paved and kerbed strip",at,u,diff])
			if is_finite(diff):maxerr=maxf(maxerr,diff)
			native+=1
			if u==0. and not hit.is_empty():
				check(ray(p+Vector3.UP*.075,p-Vector3.UP*.16,hit.rid).is_empty(),
					["no previous tie-in or macro duplicate",at])
				no_double+=1
	for u:float in [-3.,-2.,-1.,0.,1.,2.,3.]:
		var a:=road_point(t,E02_ID,16.52,u)+Vector3.UP*.65
		var b:=road_point(t,E02_ID,22.75,u)+Vector3.UP*.65
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["only internal stops removed",u])
	var path:=OS.get_environment("E02_LOWER_JOIN_FOOTPRINT")
	if not path.is_empty():
		var occupied:Dictionary=t._batch_bins
		t._batch_bins={}
		var geometry:Dictionary=t._batch_build(row,Vector2(10.,31.))
		t._batch_bins=occupied
		var cuts:Array=[]
		var fresh:Array=[]
		var stations:Array=t._batch_stations(row,Vector2(10.,31.))
		for i in geometry.cuts.size():
			var c:Dictionary=geometry.cuts[i]
			var cut:=outline(c.verts)
			cuts.append(cut)
			if stations[i]>=17. and stations[i+1]<=22.25:fresh.append(cut)
			var installed:=false
			for key:Vector2i in t._batch_cells(c.bounds):
				if c in occupied.get(key,[]):installed=true
			check(installed,["one actual emitted macro cut",i])
		var out:=FileAccess.open(path,FileAccess.WRITE)
		check(out!=null,"native footprint export writable")
		if out!=null:out.store_string(JSON.stringify({"new_cut":fresh,"all_cuts":cuts,"exact_far_caps":caps}))
	print("E02_NEW_JOIN ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,15),
		"new_hard_m":5.25,"joined_hard_m":21.,"new_hard_s_m":[17.,22.25],"joined_hard_s_m":[10.,31.],
		"floor_rays":native,"no_duplicate_ground_rays":no_double,"barrier_rays":ray_total,"barrier_capsules":capsule_total,
		"max_floor_delta_mm":maxerr*1000.}))
	quit(int(not errors.is_empty()))
