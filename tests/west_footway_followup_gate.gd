extends SceneTree
const ENTRY := "res://examples/breakwater_r74/west_walk_followup/WestFootwayFollowupQA.tscn"
var failures: Array = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func assert_gate(ok: bool, witness: Variant) -> void:
	checks+=1
	if not ok:failures.append(witness)

func ray(from: Vector3,to:Vector3, exclusion:RID=RID())->Dictionary:
	var query:=PhysicsRayQueryParameters3D.create(from,to,1)
	if exclusion.is_valid():query.exclude=[exclusion]
	query.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(query)

func run() -> void:
	var s: Node3D=load(ENTRY).instantiate()
	root.add_child(s)
	for j in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var h:=s.get_node("WestFootwayHolds")
	var rh:=s.get_node("RoadBatchHolds")
	assert_gate(t.walk_rejected.is_empty() and t.walk_rows.size()==8,t.walk_rejected)
	assert_gate(h.closed_ready and h.installed.size()==16,"sixteen footway works closures")
	assert_gate(rh.closed_ready and rh.installed.size()==86 and t.road_rows.size()==43 and is_equal_approx(float(t.stats.get("batch_length_m",0)),645.),
		["previous routes/caps unchanged",rh.installed.size(),t.stats])
	var all_road_controls:=0
	for row: Dictionary in t.road_rows:
		var id: String=row.id
		var cs:float=lerpf(row.start_m,row.end_m,.53)
		var c:Vector3=t.batch_center_at(id,cs)
		var n:Vector2=t.batch_right_at(id,cs)
		for u:float in [-.20,0.,.20]:
			var z:=Vector3(c.x+n.x*u,t.batch_surface_y(id,cs,u),c.z+n.y*u)
			var hit:=ray(z+Vector3.UP*.052,z-Vector3.UP*.035)
			assert_gate(not hit.is_empty() and String(hit.collider.get_parent().name)==id+"Carriageway"
				and absf(hit.position.y-z.y)<=.008,["existing road still first hit",id,cs,u])
			all_road_controls+=1
	var by_span := {}
	var footprints: Dictionary={}
	var total := 0.
	for id: String in t.walk_rows:
		var r: Dictionary=t.walk_rows[id]
		var half:float=r.half
		var yerr:=0.
		var nativeerr:=0.
		var reveal_min:=INF
		var reveal_max:=-INF
		var walked:=0
		var native_cols:=0
		var kerb_rays:=0
		var caps:=0
		total+=float(r.end)-float(r.start)
		var n:=ceili((float(r.end)-float(r.start)-1.20)/.21)
		for j in n+1:
			var at:=lerpf(float(r.start)+.6,float(r.end)-.6,float(j)/n)
			for scalar:float in [-.98,-.82,-.52,-.19,0.,.19,.52,.82,.98]:
				var z:Vector3=t.walk_point(r,at,half*scalar)
				var hit:=ray(z+Vector3.UP*.052,z-Vector3.UP*.035)
				var d:=absf(hit.position.y-z.y) if not hit.is_empty() else INF
				assert_gate(not hit.is_empty() and String(hit.collider.get_parent().name)==id+"Pavement" and d<=.008,
					["pavement width/grade",id,at,scalar,d])
				if is_finite(d):yerr=maxf(yerr,d)
				if not hit.is_empty() and scalar==0.:
					var below:=ray(z+Vector3.UP*.052,z-Vector3.UP*.12,hit.rid)
					assert_gate(below.is_empty(),["overlapping substrate under pavement",id,at])
				walked+=1
			for side:float in [-1.,1.]:
				for du:float in [.07,.11]:
					var z:Vector3=t.walk_point(r,at,side*(half+du))
					var hit:=ray(z+Vector3.UP*.052,z-Vector3.UP*.035)
					assert_gate(not hit.is_empty() and "Kerb" in String(hit.collider.get_parent().name)
						and absf(hit.position.y-z.y)<=.008,["modelled kerb top",id,at,side,du])
					kerb_rays+=1
				var toe:Vector3=t.walk_point(r,at,side*(half+.135))
				var top:Vector3=t.walk_point(r,at,side*(half+.10))
				var reveal:float=top.y-toe.y
				reveal_min=minf(reveal_min,reveal)
				reveal_max=maxf(reveal_max,reveal)
				assert_gate(reveal>=.035 and reveal<=.14,["kerb reveal",id,at,side,reveal])
				var p1:Vector3=t.walk_point(r,at,side*(half+.155))
				var p2:Vector3=t.walk_point(r,at,side*(half+.09))
				var y:=lerpf(toe.y,top.y,.55)
				var side_hit:=ray(Vector3(p1.x,y,p1.z),Vector3(p2.x,y,p2.z))
				assert_gate(not side_hit.is_empty() and "Kerb" in String(side_hit.collider.get_parent().name),
					["physical raised kerb face",id,at,side])
				kerb_rays+=1
				for dist:float in [.235,.265]:
					var z:Vector3=t.walk_point(r,at,side*(half+dist))
					var hit:=ray(z+Vector3.UP*.052,z-Vector3.UP*.035)
					var err:=absf(hit.position.y-t.macro_y(Vector2(z.x,z.z))) if not hit.is_empty() else INF
					assert_gate(err<=.003,["macro seam outside curb",id,at,side,dist,err])
					if is_finite(err):nativeerr=maxf(nativeerr,err)
					native_cols+=1
		var guards := []
		for end:String in ["StartHold","EndHold"]:
			var spec:Dictionary=h.installed.get(id+end,{})
			assert_gate(not spec.is_empty(),["footway cap installed",id,end])
			if spec.is_empty():continue
			var poly: Array=[]
			for p:Vector2 in spec.footprint:poly.append([p.x,p.y])
			guards.append(poly)
			var along:=Vector2(spec.axis.y,-spec.axis.x)
			for q:float in [-.46,-.30,-.14,0.,.14,.30,.46]:
				var xy:Vector2=spec.xz+spec.axis*(float(spec.width)*q)
				var p:=Vector3(xy.x,spec.bottom+.60,xy.y)
				for d:float in [-1.,1.]:
					var v:=Vector3(along.x,0.,along.y)*(.33*d)
					var hit:=ray(p+v,p-v)
					assert_gate(not hit.is_empty() and hit.collider==spec.body,["physical path cap",id,end,q,d])
					caps+=1
		var cut := []
		for item:Dictionary in r.cuts:
			var poly: Array=[]
			for p:Vector3 in item.verts:poly.append([p.x,p.z])
			cut.append(poly)
		footprints[id]={"cut":cut,"caps":guards}
		by_span[id]={"route":r.route,"hard_s_m":[r.start,r.end],"clear_width_m":half*2.,
			"paving_rays":walked,"kerb_top_and_face_rays":kerb_rays,"native_seam_rays":native_cols,"cap_rays":caps,
			"max_surface_delta_mm":yerr*1000.,"max_native_seam_delta_mm":nativeerr*1000.,"kerb_reveal_mm":[reveal_min*1000.,reveal_max*1000.]}
	var path:=OS.get_environment("WEST_FOLLOWUP_FOOTPRINT")
	if not path.is_empty():
		var file:=FileAccess.open(path,FileAccess.WRITE)
		assert_gate(file!=null,"native polygons export")
		if file!=null:
			var nearby := Rect2(-470.,85.,98.,170.)
			var prior := []
			var seen := {}
			for data:Array in t._batch_bins.values():
				for cut:Dictionary in data:
					if not nearby.intersects(cut.bounds,true):continue
					var polygon: Array=[]
					for p:Vector3 in cut.verts:polygon.append([p.x,p.z])
					var key := JSON.stringify(polygon)
					if seen.has(key):continue
					seen[key]=true
					prior.append(polygon)
			var old_caps := []
			for id:String in rh.installed:
				var spec:Dictionary=rh.installed[id]
				if not nearby.has_point(spec.xz):continue
				var hull: Array=[]
				for p:Vector2 in spec.footprint:hull.append([p.x,p.y])
				old_caps.append(hull)
			file.store_string(JSON.stringify({"walk":footprints,"exact_prior_road_cuts":prior,"exact_prior_road_caps":old_caps}))
	print("WEST_FOLLOWUP ",JSON.stringify({"checks":checks,"failure_count":failures.size(),"failures":failures.slice(0,24),
		"walk_hard_m":total,"existing_road_controls":all_road_controls,"rows":by_span}))
	quit(int(not failures.is_empty()))
