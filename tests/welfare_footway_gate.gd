extends "res://tests/breakwater_premade_asset_pass.gd"
const B := "res://examples/breakwater_r74/welfare_footway/WelfareWarehouseFootwayQA.tscn"
const CANDIDATES := [Vector2(34.,59.),Vector2(69.50,89.)]
const ID := ["WelfareNorth","WelfareSouth"]
var floor_samples := 0
var kerb_samples := 0
var protected: Array[Vector2] = []

func welfare_ray(space:PhysicsDirectSpaceState3D,p:Vector2,ex:Array[RID]=[]) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,8.,p.y),Vector3(p.x,-3.,p.y),1,ex))

func run() -> void:
	for z in range(29,95):
		for x:float in [-155.,-153.,-151.42,-148.58,-147.,-145.]:
			protected.append(Vector2(x,z+.013))
	# ACC-B06, originally reserved through this corridor, must be untouched.
	for z:float in [60.5,61.,62.,63.,64.,65.,66.,68.]:
		for x:float in [-153.,-151.24,-150.,-148.76,-147.]:
			protected.append(Vector2(x,z))
	var dst := load(B) as PackedScene
	var candidate:=dst.instantiate() as Node3D
	var t:=candidate.get_node("R74Terrain")
	t.welfare_deferred_for_gate = true
	root.add_child(candidate)
	for i in 9: await physics_frame
	var was:=geometry(candidate)
	var before: Array=cast_columns(candidate,{"w":PackedVector2Array(protected)}).w
	t._install_welfare_footway()
	for i in 9: await physics_frame
	check(t.welfare_footway_ready,["authored macro-backed footway",t.welfare_fail])
	if not t.welfare_footway_ready:
		print("WELFARE_FOOTWAY "+JSON.stringify({"errors":errors,"checks":checks}))
		quit(1)
		return
	check(candidate.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"One macro owner")
	check(t.welfare_guards.size()==4,"Four temporary closed terminal barriers")
	check(candidate.get_node("RoadBatchHolds").closed_ready,"Old road terminal protection remains")
	var actual:=geometry(candidate)
	var inherited:=0
	for key: String in was:
		if key.begins_with("R74Terrain/MacroFormationCollision/"): continue
		check(actual.get(key)==was[key],["unchanged inherited collider",key])
		inherited+=1
	var after: Array=cast_columns(candidate,{"w":PackedVector2Array(protected)}).w
	var max_drift:=0.
	for i in protected.size():
		var b:Array=before[i]
		var a:Array=after[i]
		check(a.size()==2 and b.size()==2 and a[0]==b[0],["preserved protected floor owner",protected[i],b,a])
		if a.size()==2 and b.size()==2:
			max_drift=maxf(max_drift,absf(float(a[1])-float(b[1])))
			check(absf(float(a[1])-float(b[1]))<.00035,["preserved protected floor height",protected[i],b,a])
	var space:=candidate.get_world_3d().direct_space_state
	var guard_exclusions:Array[RID]=[]
	for guard:StaticBody3D in t.welfare_guards: guard_exclusions.append(guard.get_rid())
	var no_macro:=0
	var worst:=0.
	var edges_up:=0.
	for j in CANDIDATES.size():
		var label:String=ID[j]
		var s:Vector2=CANDIDATES[j]
		var paving:=t.get_node(label+"Paving/Collision") as StaticBody3D
		for i in range(ceili((s.y-s.x)*4.)):
			var z:=s.x+.125+float(i)*.25
			for off:float in [-1.24,-.85,0.,.85,1.24]:
				var p:=Vector2(-150.+off,z)
				var hit:=welfare_ray(space,p,guard_exclusions)
				check(not hit.is_empty() and hit.collider==paving,["native 2.5m paving width",p])
				if not hit.is_empty():
					var y:float=t.macro_y(p)
					worst=maxf(worst,absf(float(hit.position.y)-y))
					check(absf(float(hit.position.y)-y)<.00045,["same inherited macro grade",p,y,hit.position.y])
				floor_samples+=1
			if i%4==0:
				var ex:=guard_exclusions.duplicate()
				ex.append(paving.get_rid())
				var under:=welfare_ray(space,Vector2(-150.,z),ex)
				check(under.is_empty(),["no hidden floor below footway",label,z,under])
				no_macro+=int(under.is_empty())
			if z>s.x+.28 and z<s.y-.28:
				for side:int in [-1,1]:
					var p:=Vector2(-150.+side*(1.25+.11*.53),z)
					var hit:=welfare_ray(space,p,guard_exclusions)
					check(not hit.is_empty() and str(hit.collider.get_parent().name).begins_with(label+"Edge"),["modeled edging",p])
					if not hit.is_empty():
						var bump:=float(hit.position.y)-float(t.macro_y(p))
						check(bump>.010 and bump<.039,["edge rises above slab without a tall wall",p,bump])
						edges_up=maxf(edges_up,bump)
					kerb_samples+=1
	var cap_rays:=0
	for g:StaticBody3D in t.welfare_guards:
		var z:=g.global_position.z
		for offset:float in [-1.20,-.6,0.,.6,1.20]:
			for approach:float in [-1.,1.]:
				var xy:=Vector3(-150.+offset,g.global_position.y+.46,z)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(xy+Vector3(0,0,approach*.55),xy-Vector3(0,0,approach*.55),1))
				check(not hit.is_empty() and hit.collider==g,["physical footway cap",g.name,offset,approach])
				cap_rays+=1
	print("WELFARE_FOOTWAY "+JSON.stringify({
		"checks":checks,"errors":errors.slice(0,60),"error_count":errors.size(),
		"staged_length_m":44.5,"width_m":2.5,"plan_projected_m2":t.welfare_projected_m2,
		"native_paving_floor_samples":floor_samples,"kerb_samples":kerb_samples,
		"exclusive_floor_samples":no_macro,"max_source_grade_delta_mm":worst*1000.,
		"max_inherited_grade_pct":t.welfare_grade_pct,"max_edge_rise_mm":edges_up*1000.,
		"protected_control_columns":protected.size(),"max_protected_drift_mm":max_drift*1000.,
		"retained_old_collision_shapes":inherited,"cap_rays":cap_rays,"previous_road_spans":t.road_rows.size()}))
	quit(0 if errors.is_empty() else 1)
