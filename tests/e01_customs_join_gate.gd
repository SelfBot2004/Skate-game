extends SceneTree
const ENTRY := "res://examples/breakwater_r74/e01_customs_join/E01CustomsJoinQA.tscn"
const ID := "E01CustomsLink"
var errors: Array = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, evidence: Variant) -> void:
	checks+=1
	if not ok:errors.append(evidence)

func road_point(t: Node, id:String,s:float,u:float)->Vector3:
	var c:Vector3=t.batch_center_at(id,s)
	var n:Vector2=t.batch_right_at(id,s)
	return Vector3(c.x+n.x*u,t.batch_surface_y(id,s,u),c.z+n.y*u)

func ray(a:Vector3,b:Vector3, exclude:RID=RID())->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	if exclude.is_valid():q.exclude=[exclude]
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)

func run() -> void:
	var s:Node3D=load(ENTRY).instantiate()
	root.add_child(s)
	for i in 36:await physics_frame
	var t:=s.get_node("R74Terrain")
	var h:=s.get_node("RoadBatchHolds")
	var row: Dictionary=t._batch_by_id.get(ID,{})
	check(t.batch_rejected.is_empty(),t.batch_rejected)
	check(not row.is_empty() and not t._batch_by_id.has("E01Middle") and not t._batch_by_id.has("EastExtraE01Verge"),"single terrain ribbon replaced only two fixture pieces")
	if row.is_empty():
		print("E01_CUSTOMS ",JSON.stringify({"checks":checks,"failures":errors}))
		quit(1)
		return
	check(row.start_m==96.50 and row.end_m==151.25 and row.width_m==7.30,"original outer ends and survey asphalt width")
	check(is_equal_approx(float(t.stats.batch_length_m),652.50) and t.road_rows.size()==40,"six new hard metres, no duplicated pavement")
	check(h.closed_ready and h.installed.size()==80,"two legacy inner caps removed, all outer guards present")
	var old_recipe := row.duplicate(true)
	old_recipe.id="E01Middle"
	var prior_grade_max:=0.
	var prior_road_controls:=0
	for rd:Dictionary in t.road_rows:
		var id:String=rd.id
		if id==ID:continue
		var at:=lerpf(float(rd.start_m),float(rd.end_m),.53)
		for u:float in [-.20,0.,.20]:
			var p:=road_point(t,id,at,u)
			var hit:=ray(p+Vector3.UP*.06,p-Vector3.UP*.035)
			check(not hit.is_empty() and String(hit.collider.get_parent().name)==id+"Carriageway",
				["other retained road",id,at,u])
			prior_road_controls+=1
	for at:float in [97.,110.,130.,139.5,140.20,146.30,147.,149.,150.7]:
		for u:float in [-3.5,-2.,0.,2.,3.5,4.,5.3]:
			var old_y:float=t._batch_y(old_recipe,at,u,Vector2(96.5,151.25))
			var actual:=road_point(t,ID,at,u)
			var delta:=absf(actual.y-old_y)
			prior_grade_max=maxf(prior_grade_max,delta)
			check(delta<=.00005,["old hard grade changed away from seam",at,u,delta])
	var max_floor:=0.
	var max_grade:=0.
	var max_shift:=0.
	var seam_rays:=0
	var no_substrate:=0
	var physical_caps:=0
	var cap_polys := []
	for i in 141:
		var at:=lerpf(139.85,146.65,i/140.)
		var c0:Vector3=t._batch_center(old_recipe,at)
		var c1:Vector3=t.batch_center_at(ID,at)
		max_shift=maxf(max_shift,Vector2(c0.x-c1.x,c0.z-c1.z).length())
		max_grade=maxf(max_grade,absf(t.batch_surface_y(ID,at+.04,0.)-t.batch_surface_y(ID,at-.04,0.))/.08)
		for u:float in [-3.56,-2.16,-1.11,-.29,0.,.35,1.23,2.22,3.56,3.95,4.40,5.30]:
			var p:=road_point(t,ID,at,u)
			var h0:=ray(p+Vector3.UP*.045,p-Vector3.UP*.035)
			var collider_name:=String(h0.collider.get_parent().name) if not h0.is_empty() else ""
			var delta:=absf(h0.position.y-p.y) if not h0.is_empty() else INF
			check(collider_name.begins_with(ID) and delta<=.008,["native continuous road / opposite 1.8m footway",at,u,collider_name,delta])
			if is_finite(delta):max_floor=maxf(max_floor,delta)
			seam_rays+=1
			if u==0. and not h0.is_empty():
				var below:=ray(p+Vector3.UP*.07,p-Vector3.UP*.16,h0.rid)
				check(below.is_empty(),["overlapping cut substrate",at])
				no_substrate+=1
	check(max_shift<=.1606 and max_grade<.08,["local alignment and usable slope bounds",max_shift,max_grade])
	for end:String in ["StartHold","EndHold"]:
		var cap:Dictionary=h.installed.get(ID+end,{})
		check(not cap.is_empty(),["valid outer cap",end])
		if cap.is_empty():continue
		var poly: Array=[]
		for p:Vector2 in cap.footprint:poly.append([p.x,p.y])
		cap_polys.append(poly)
		var d:=Vector2(cap.axis.y,-cap.axis.x)
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var p:=Vector3(xy.x,cap.bottom+.65,xy.y)
			for direction:float in [-1.,1.]:
				var off:=Vector3(d.x,0.,d.y)*.37*direction
				var hit:=ray(p+off,p-off)
				check(not hit.is_empty() and hit.collider==cap.body,["outer cap bidirectional physical",end,u,direction])
				physical_caps+=1
	for u:float in [-2.,0.,2.]:
		var a:=road_point(t,ID,139.75,u)+Vector3.UP*.60
		var b:=road_point(t,ID,146.75,u)+Vector3.UP*.60
		check(ray(a,b).is_empty() and ray(b,a).is_empty(),["no old interior cap in the lane",u])
	var path:=OS.get_environment("E01_CUSTOMS_FOOTPRINT")
	if not path.is_empty():
		var out:=FileAccess.open(path,FileAccess.WRITE)
		var cuts: Dictionary={}
		var spans: Array=[]
		for tile:Array in t._batch_bins.values():
			for q:Dictionary in tile:
				var poly:Array=[]
				for v:Vector3 in q.verts:poly.append([v.x,v.z])
				var token:=hash(poly)
				if not cuts.has(token):cuts[token]=[]
				if poly not in cuts[token]:cuts[token].append(poly)
		var st: Array=t.link_stations(row,Vector2(96.5,151.25))
		for k in range(1,st.size()):
			var a:float=st[k-1]
			var b:float=st[k]
			var clip: Array=[]
			var geometry: Array=[t._batch_xyz(row,a,row.left_cut_m,Vector2(96.5,151.25)),t._batch_xyz(row,a,-t.link_negative_cut(row,a),Vector2(96.5,151.25)),
				t._batch_xyz(row,b,-t.link_negative_cut(row,b),Vector2(96.5,151.25)),t._batch_xyz(row,b,row.left_cut_m,Vector2(96.5,151.25))]
			for p:Vector3 in geometry:clip.append([p.x,p.z])
			var reversed: Array=clip.duplicate()
			reversed.reverse()
			check(clip in cuts.get(hash(clip),[]) or reversed in cuts.get(hash(reversed),[]),["actual native link clip",a,b])
			if a<146.25 and b>140.25:spans.append(clip)
		check(out!=null,"native footprint export writable")
		if out!=null:out.store_string(JSON.stringify({"new_cut":spans,"outer_caps":cap_polys,"hard_s_m":[140.25,146.25]}))
	print("E01_CUSTOMS ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"failures":errors.slice(0,25),
		"native_combined_m":t.stats.batch_length_m,"joined_hard_m":54.75,"new_hard_m":6.,"seam_short_rays":seam_rays,
		"other_road_controls":prior_road_controls,"no_duplicate_ground_rays":no_substrate,"outer_panel_rays":physical_caps,
		"max_center_shift_m":max_shift,"max_grade_pct":max_grade*100.,"max_floor_delta_mm":max_floor*1000.,"old_hard_grade_delta_mm":prior_grade_max*1000.}))
	quit(int(not errors.is_empty()))
