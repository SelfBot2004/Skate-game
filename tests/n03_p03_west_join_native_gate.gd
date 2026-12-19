extends "res://tests/breakwater_premade_asset_pass.gd"
const OLD:="res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn"
const NEW:="res://examples/breakwater_r74/n03_p03_west_join/N03P03WestJoinQA.tscn"
const BEFORE:="NorthServiceN03S27775"
const AFTER:="N03CompactP03Approach"
const ID:="N03P03WestJoin"
const RESTORE:=preload("res://examples/breakwater_r74/n03_p03_west_join/restoration_witnesses.json")
const FIRST:=277.75
const LAST:=296.50
const REMOVED_PANELS:=[BEFORE+"EndHold",AFTER+"StartHold"]
const OUTER:=[BEFORE+"StartHold",AFTER+"EndHold"]

func fixture(path:String)->Node3D:
	var a:Node3D=(load(path) as PackedScene).instantiate()
	root.add_child(a)
	return a

func strip(t:Node)->PackedVector2Array:
	var front:=PackedVector2Array()
	var back:=PackedVector2Array()
	for i:int in 173:
		var at:=lerpf(FIRST-1.25,LAST+1.25,float(i)/172.)
		var p:Vector3=t.batch_center_at(ID,at)
		var axis:Vector2=t.batch_right_at(ID,at)
		var v:=Vector2(p.x,p.z)
		var edge:float=t.join_cut_at(at)+.005
		front.append(v+axis*edge)
		back.append(v-axis*edge)
	back.reverse()
	front.append_array(back)
	return front

func overlaps_replaced(key:String)->bool:
	return key.begins_with("R74Terrain/"+BEFORE) or key.begins_with("R74Terrain/"+AFTER) or key.begins_with("R74Terrain/MacroFormationCollision/")

func run()->void:
	var control:=fixture(OLD)
	for i:int in 12:await physics_frame
	var grid:=probes()
	var previous:=geometry(control)
	var was:=cast_columns(control,grid)
	control.free()
	var sample:=fixture(NEW)
	for i:int in 12:await physics_frame
	var t:=sample.get_node("R74Terrain")
	var h:=sample.get_node("RoadBatchHolds")
	var sample_geometry:=geometry(sample)
	var removed:=0
	var exact:=0
	var outer_ok:=0
	for key:String in previous:
		if overlaps_replaced(key):continue
		var obsolete:=false
		for end:String in REMOVED_PANELS:
			if key.begins_with("RoadBatchHolds/"+end+"/"):obsolete=true
		if obsolete:
			check(not sample_geometry.has(key),["only joined interior panel retired",key])
			removed+=1
			continue
		var eq:bool=sample_geometry.has(key) and previous[key]==sample_geometry[key]
		check(eq,["inherited physical shape",key])
		exact+=int(eq)
		for end:String in OUTER:
			if key.begins_with("RoadBatchHolds/"+end+"/"):outer_ok+=int(eq)
	check(removed==2 and outer_ok==2,["two outside holds exact and two interior retired",removed,outer_ok])
	check(h.closed_ready and h.installed.size()==88 and t.batch_rejected.is_empty(),["whole native cap state",h.installed.size(),t.batch_rejected])
	check(sample.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one retained macro owner")
	if not h.closed_ready or not t.has_node(ID+"Carriageway"):
		print("N03_P03_WEST_JOIN "+JSON.stringify({"checks":checks,"errors":errors}))
		quit(1);return
	var exclude:Array[RID]=[]
	for spec:Dictionary in h.installed.values():exclude.append(spec.body.get_rid())
	var world:=sample.get_world_3d().direct_space_state
	var floor_count:=0
	var max_height:=0.
	for i:int in 144:
		var s:=lerpf(FIRST+.026,LAST-.026,(float(i)+.37)/144.)
		for u:float in [-3.63,-3.27,-1.85,-.24,.075,.24,1.85,3.27,3.63]:
			var c:Vector3=t.batch_center_at(ID,s)
			var axis:Vector2=t.batch_right_at(ID,s)
			var p:=Vector2(c.x,c.z)+axis*u
			var y:float=t.batch_surface_y(ID,s,u)
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+.035,p.y),Vector3(p.x,y-.035,p.y),1,exclude))
			var d:=absf(float(hit.position.y)-y) if not hit.is_empty() else INF
			check(not hit.is_empty() and hit.collider.get_parent().name==ID+"Carriageway" and d<.004,["exact short native road ray",s,u])
			if d<INF:max_height=maxf(max_height,d)
			floor_count+=1
	var now:=cast_columns(sample,grid)
	var footprint:=strip(t)
	var compare:=0
	var drift:=0.
	var restored:Dictionary={}
	var restoration_tolerance:float=RESTORE.data.rounded_xz_match_m
	for group:String in grid:
		for i:int in grid[group].size():
			var p:Vector2=grid[group][i]
			# The only admitted planned change is the surveyed N03 *road*
			# inside this exact width. Named protected groups are not exempt.
			if group=="roads" and Geometry2D.is_point_in_polygon(p,footprint):continue
			var a:Array=was[group][i]
			var b:Array=now[group][i]
			var explicit_restoration:=false
			# Only the two exact measured predecessor edge points may change
			# owner, and only to the original macro grade. Reserved access
			# and every other measured footprint keep the original gate.
			if group=="roads":
				for item:Dictionary in RESTORE.data.witnesses:
					var target:=Vector2(item.xz_m[0],item.xz_m[1])
					if p.distance_to(target)>restoration_tolerance:continue
					explicit_restoration=true
					var floor_expected:float=t.macro_y(p)
					var legacy_ok:bool=a.size()==2 and a[0]==item.old_owner
					var actual_ok:bool=b.size()==2 and b[0]==RESTORE.data.required_new_owner
					var precise:bool=actual_ok and absf(float(b[1])-floor_expected)<=.0002
					var outside_gap:=INF
					for end:String in OUTER:
						var hold:Dictionary=h.installed.get(end,{})
						if hold.is_empty():
							outside_gap=0.
							continue
						var panel:PackedVector2Array=hold.footprint
						for q:int in panel.size():
							var k:=Geometry2D.get_closest_point_to_segment(p,panel[q],panel[(q+1)%panel.size()])
							outside_gap=minf(outside_gap,p.distance_to(k))
					check(not restored.has(item.id) and legacy_ok and precise and outside_gap>=5.,
						["named retired interior edge restores native exact macro datum",item.id,p,a,b,floor_expected,outside_gap])
					restored[item.id]={"xz_m":[p.x,p.y],"old_physical_owner":a,"new_physical_owner":b,
						"analytic_macro_y_m":floor_expected,"closest_original_outer_panel_m":outside_gap}
			if explicit_restoration:continue
			var ok:=a.size()==b.size()
			if ok and not a.is_empty():
				var delta:=absf(float(a[1])-float(b[1]))
				drift=maxf(drift,delta)
				ok=a[0]==b[0] and delta<=.0002
			check(ok,["protected floor",group,p,a,b])
			compare+=1
	check(restored.size()==RESTORE.data.witnesses.size(),"both exact named interior restoration witnesses were exercised")
	print("N03_P03_WEST_JOIN "+JSON.stringify({"checks":checks,"errors":errors.slice(0,40),"failure_count":errors.size(),
		"new_hard_interval_m":[286.75,289.5],"new_hard_m":2.75,"continuous_hard_m":18.75,"active_hard_s_m":[FIRST,LAST],
		"strict_carriageway_rays":floor_count,"max_profile_error_mm":max_height*1000.,
		"retained_exact_shapes":exact,"exact_outer_shapes":outer_ok,"interior_shapes_removed":removed,
		"protected_columns":compare,"explicit_retired_edge_restorations":restored,"max_protected_drift_mm":drift*1000.,"scope":"closed same-road fixture, no crossing opened"}))
	quit(int(not errors.is_empty()))
