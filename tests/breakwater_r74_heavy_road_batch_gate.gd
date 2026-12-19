extends "res://tests/breakwater_premade_asset_pass.gd"
## Checked native geometry and protected floor columns. Not a traffic/device acceptance.
const BEFORE := "res://examples/breakwater_r74/BreakwaterR74PremadePass4QA.tscn"
const AFTER := "res://examples/breakwater_r74/road_batch/BreakwaterR74HeavyRoadBatchQA.tscn"
const HEIGHT_TOLERANCE := .008
const PROTECTED_TOLERANCE := .00020
# Independent per-corridor implementation flagged these short floor rays.
# They must hit this actual combined ribbon too.
const EAST_CONTROL := {"E02Upper":[Vector2(30.50,2.3725)],"E04Upper":[Vector2(90.,-.30),Vector2(90.5,-2.94)]}

func baseline_scene() -> String: return BEFORE
func candidate_scene() -> String: return AFTER
func retained_span_ids() -> Dictionary: return {}

func _first_paths() -> PackedStringArray:
	var dir:="res://examples/breakwater_r74/road_batch/"
	var paths:=PackedStringArray()
	for name:String in DirAccess.get_files_at(dir):
		if name.ends_with("_spans.json"): paths.append(dir+name)
	return paths

func test_manifest_paths() -> PackedStringArray: return _first_paths()

func _read_manifest_files(paths:PackedStringArray) -> Dictionary:
	var result:Dictionary={}
	for path:String in paths:
		var raw:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
		check(raw is Dictionary and raw.get("spans") is Array,["declared survey manifest missing",path])
		if not raw is Dictionary or not raw.get("spans") is Array: continue
		for d:Dictionary in raw.spans:
			check(not result.has(d.id),["duplicate registered span",d.id])
			result[d.id]=d
	return result

func _manifests() -> Dictionary:
	return _read_manifest_files(test_manifest_paths())

func _point(t:Node,id:String,s:float,u:float)->Vector2:
	var c:Vector3=t.call("batch_center_at",id,s)
	var axis:Vector2=t.call("batch_right_at",id,s)
	return Vector2(c.x,c.z)+axis*u

func _envelope(t:Node,row:Dictionary)->PackedVector2Array:
	var low:=float(row.start_m)-1.25
	var high:=float(row.end_m)+1.25
	var left:=PackedVector2Array()
	var right:=PackedVector2Array()
	var n:=ceili((high-low)/.25)
	for i:int in n+1:
		var at:=lerpf(low,high,float(i)/float(n))
		left.append(_point(t,row.id,at,float(row.left_cut_m)+.01))
		right.append(_point(t,row.id,at,-float(row.right_cut_m)-.01))
	right.reverse()
	left.append_array(right)
	return left

func _surface_ray(world:PhysicsDirectSpaceState3D,from:Vector3,to:Vector3,excluded:Array[RID])->Dictionary:
	return world.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,excluded))

func run()->void:
	var source:=load(baseline_scene()) as PackedScene
	var edited:=load(candidate_scene()) as PackedScene
	if source==null or edited==null:
		push_error("Both native preview scenes must load.")
		quit(2)
		return
	var rows:=_manifests()
	var retained_ids:=retained_span_ids()
	check(rows.size()>0,"at least one declared surveyed span")
	var grid:=probes()
	var old:=source.instantiate() as Node3D
	root.add_child(old)
	for i:int in 12: await physics_frame
	var original:=geometry(old)
	var was:=cast_columns(old,grid)
	old.free()
	var scene:=edited.instantiate() as Node3D
	root.add_child(scene)
	for i:int in 12: await physics_frame
	var terrain:=scene.get_node_or_null("R74Terrain")
	var roads:Variant=terrain.get("road_rows") if terrain else null
	if not roads is Array:
		push_error("No native batch terrain / installed records.")
		quit(2)
		return
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro terrain owner")
	var current:=geometry(scene)
	var retained:=0
	for k:String in original:
		if k.contains("R74Terrain/MacroFormationCollision/"): continue
		check(current.has(k) and current.get(k)==original[k],["inherited collider changed",k])
		retained+=1
	var bounds:Array[Rect2]=[]
	var areas:Array[PackedVector2Array]=[]
	var built:Dictionary={}
	var total:=0.
	var grade_max:=0.
	var support_columns:=0
	var edge_columns:=0
	var world:=scene.get_world_3d().direct_space_state
	# These rays certify pavement, not the airspace above it. Only exact
	# installed terminal shapes under this one kit may occlude them. The
	# separate cap gate tests those bodies directly from both directions.
	var floor_exclusions:Array[RID]=[]
	var guards:=scene.get_node_or_null("RoadBatchHolds")
	if guards:
		for child:Node in guards.get_children():
			if child is StaticBody3D and child.is_in_group("road_batch_terminal_guard"):
				floor_exclusions.append(child.get_rid())
	check(floor_exclusions.size()==roads.size()*2,["isolated terminal guards for pavement-only rays",floor_exclusions.size(),roads.size()])
	for d:Dictionary in roads:
		var id:String=d.id
		if retained_ids.has(id):
			var original_span:Dictionary=retained_ids[id]
			check(d.road==original_span.road and d.start_m==original_span.start_m and d.end_m==original_span.end_m and d.section==original_span.section,
				["first pass retained span metadata",id])
			retained_ids.erase(id)
			continue
		check(rows.has(id) and not built.has(id),["unregistered/duplicate native road",id])
		if not rows.has(id) or built.has(id): continue
		var expected:Dictionary=rows[id]
		var start:=float(d.start_m)
		var finish:=float(d.end_m)
		var w:=float(d.width_m)*.5
		check(d.road==expected.road and absf(start-float(expected.start_m))<.0001 and absf(finish-float(expected.end_m))<.0001 and w>0.,["native survey interval changed",id])
		total+=finish-start
		var poly:=_envelope(terrain,d)
		areas.append(poly)
		var box:=Rect2(poly[0],Vector2.ZERO)
		for p:Vector2 in poly: box=box.expand(p)
		bounds.append(box.grow(.001))
		var samples:=ceili((finish-start-1.)/.65)
		var worst_span:=0.
		if id=="NorthServiceN01S03700":
			for s0:float in [37.25,38.5,38.625]:
				for ds:float in [-.012,0.,.012]:
					for u0:float in [-1.825,-1.752]:
						for du:float in [-.012,0.,.012]:
							var sx:=s0+ds
							var ux:=u0+du
							var local:=_point(terrain,id,sx,ux)
							var expected_y:float=terrain.call("batch_surface_y",id,sx,ux)
							var floor_hit:=_surface_ray(world,Vector3(local.x,expected_y+.045,local.y),Vector3(local.x,expected_y-.035,local.y),floor_exclusions)
							check(not floor_hit.is_empty() and stable_path(scene,floor_hit.collider).begins_with("R74Terrain/"+id+"Carriageway/") and absf(float(floor_hit.position.y)-expected_y)<=HEIGHT_TOLERANCE,["N01 internal pavement seam neighbourhood",id,sx,ux])
			for base:float in [38.375,38.5,38.625]:
				for offset:float in [-.012,-.004,0.,.004,.012]:
					for lateral:float in [4.49,4.50,4.51]:
						var side_q:=_point(terrain,id,base+offset,lateral)
						var side_y:float=terrain.call("macro_y",side_q)
						var side_hit:=_surface_ray(world,Vector3(side_q.x,25.,side_q.y),Vector3(side_q.x,-8.,side_q.y),floor_exclusions)
						check(not side_hit.is_empty() and stable_path(scene,side_hit.collider).contains("MacroFormationCollision") and absf(float(side_hit.position.y)-side_y)<=HEIGHT_TOLERANCE,["N01 outer macro seam neighbourhood",id,base+offset,lateral])
						edge_columns+=1
		if id=="E02Upper":
			# Probe exact old and replacement joins plus neighbouring
			# points with the same short vertical/downward floor witness.
			for base:float in [30.375,30.50,30.625]:
				for ds:float in [-.012,-.004,0.,.004,.012]:
					for du:float in [-.014,-.004,0.,.004,.014]:
						var sx:=base+ds
						var ux:=2.3725+du
						var xy:=_point(terrain,id,sx,ux)
						var ey:float=terrain.call("batch_surface_y",id,sx,ux)
						var short_hit:=_surface_ray(world,Vector3(xy.x,ey+.045,xy.y),Vector3(xy.x,ey-.035,xy.y),floor_exclusions)
						check(not short_hit.is_empty() and stable_path(scene,short_hit.collider).begins_with("R74Terrain/"+id+"Carriageway/") and absf(float(short_hit.position.y)-ey)<=HEIGHT_TOLERANCE,["E02 seam neighbourhood",id,sx,ux])
		for coord:Vector2 in EAST_CONTROL.get(id,[]):
			var q:=_point(terrain,id,coord.x,coord.y)
			var y:float=terrain.call("batch_surface_y",id,coord.x,coord.y)
			var h:=_surface_ray(world,Vector3(q.x,y+.045,q.y),Vector3(q.x,y-.035,q.y),floor_exclusions)
			check(not h.is_empty() and stable_path(scene,h.collider).begins_with("R74Terrain/"+id+"Carriageway/") and absf(float(h.position.y)-y)<=HEIGHT_TOLERANCE,["independent east short-ray control",id,coord])
		var existing_shapes:=0
		for key:String in current:
			if key.begins_with("R74Terrain/"+id) and key.contains("/Collision/"):
				existing_shapes+=1
		check(existing_shapes>=1,["road region collision not installed",id])
		for i:int in samples+1:
			var station:=lerpf(start+.50,finish-.50,float(i)/float(samples))
			for m:float in [-.92,-.55,0.,.55,.92]:
				var u:=m*w
				var xy:=_point(terrain,id,station,u)
				var hit:=_surface_ray(world,Vector3(xy.x,30.,xy.y),Vector3(xy.x,-8.,xy.y),floor_exclusions)
				var expect:float=terrain.call("batch_surface_y",id,station,u)
				var name: String=stable_path(scene,hit.collider) if not hit.is_empty() else ""
				var err:=absf(hit.position.y-expect) if not hit.is_empty() else INF
				check(name.begins_with("R74Terrain/"+id+"Carriageway/") and err<=HEIGHT_TOLERANCE,["native asphalt sample",id,station,u,name,err])
				if is_finite(err): worst_span=maxf(worst_span,err)
				if m==0. and i%5==0 and not hit.is_empty():
					var under:=PhysicsRayQueryParameters3D.create(Vector3(xy.x,30.,xy.y),Vector3(xy.x,-8.,xy.y),1
					)
					under.exclude=floor_exclusions+[hit.rid]
					var under_hit:=world.intersect_ray(under)
					check(under_hit.is_empty() or not stable_path(scene,under_hit.collider).contains("MacroFormationCollision"),["extra macro beneath paved center",id,station])
				support_columns+=1
		# Compare both sides of the feather near both longitudinal ends and
		# the outside tie lines; the narrow offset avoids exact-edge ambiguity.
		for station:float in [start-1.265, start-1.235, finish+1.235, finish+1.265]:
			for u:float in [-w*.68,0.,w*.68]:
				var q:=_point(terrain,id,station,u)
				var edge_hit:=_surface_ray(world,Vector3(q.x,25.,q.y),Vector3(q.x,-8.,q.y),floor_exclusions)
				var edge_y:float=terrain.call("macro_y",q)
				check(not edge_hit.is_empty() and absf(float(edge_hit.position.y)-edge_y)<=HEIGHT_TOLERANCE,["end feather-to-ground",id,station,u,edge_hit.get("position"),edge_y])
				edge_columns+=1
		for ratio:float in [.2,.5,.8]:
			var station:=lerpf(start,finish,ratio)
			for u:float in [-float(d.right_cut_m)-.02,float(d.left_cut_m)+.02]:
				var q:=_point(terrain,id,station,u)
				var edge_hit:=_surface_ray(world,Vector3(q.x,25.,q.y),Vector3(q.x,-8.,q.y),floor_exclusions)
				var edge_y:float=terrain.call("macro_y",q)
				check(not edge_hit.is_empty() and absf(float(edge_hit.position.y)-edge_y)<=HEIGHT_TOLERANCE,["side feather-to-ground",id,station,u,edge_hit.get("position"),edge_y])
				edge_columns+=1
		grade_max=maxf(grade_max,worst_span)
		built[id]={"road":d.road,"from_m":start,"to_m":finish,"width_m":w*2.,"span_m":finish-start,"paving_collision_shapes":existing_shapes,"sampled_carriageway_columns":5*(samples+1),"max_profile_delta_mm":worst_span*1000.}
	check(built.size()==rows.size(),["every declared candidate is installed",rows.size(),built.size()])
	check(retained_ids.is_empty(),["all first-pass road rows retained",retained_ids.keys()])
	var now:=cast_columns(scene,grid)
	var protected:=0
	var replaced:=0
	var drift_max:=0.
	for key:String in was:
		for i:int in was[key].size():
			var q:Vector2=grid[key][i]
			var in_envelope:=false
			for b:int in bounds.size():
				if bounds[b].has_point(q) and Geometry2D.is_point_in_polygon(q,areas[b]):
					in_envelope=true
					break
			if in_envelope and key=="roads":
				replaced+=1
				continue
			var a:Array=was[key][i]
			var b:Array=now[key][i]
			var equal:=a.size()==b.size()
			if equal and not a.is_empty():
				var drift:=absf(float(a[1])-float(b[1]))
				drift_max=maxf(drift_max,drift)
				equal=a[0]==b[0] and drift<=PROTECTED_TOLERANCE
			check(equal,["protected floor",key,q,a,b])
			protected+=1
	var failure_groups:Dictionary={}
	for err:Variant in errors:
		var label:=str(err)
		if err is Array and not err.is_empty():
			label=str(err[0])
			if err.size()>1 and err[1] is String: label+=" "+str(err[1])
		failure_groups[label]=int(failure_groups.get(label,0))+1
	print("HEAVY_ROAD_BATCH ",JSON.stringify({"assertions":checks,"errors":errors.slice(0,50),"failure_groups":failure_groups,
		"failure_count":errors.size(),"terrain_rejections":terrain.get("batch_rejected"),"native_claimed_metres":total,"spans":built,
		"carriageway_columns":support_columns,"pavement_ray_terminal_exclusions":floor_exclusions.size(),"edge_support_columns":edge_columns,"formation_profile_tolerance_mm":HEIGHT_TOLERANCE*1000.,
		"max_profile_delta_mm":grade_max*1000.,"retained_baseline_shapes":retained,
		"protected_floor_columns":protected,"replaced_road_probe_columns":replaced,
		"max_protected_floor_drift_mm":drift_max*1000.,"scope":"opt-in closed prototype; not stock or device acceptance"}))
	quit(int(not errors.is_empty()))
