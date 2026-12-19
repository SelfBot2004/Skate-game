extends SceneTree
## Quantitative native floor proof. Not route, drainage or barrier acceptance.
const BASE := "res://examples/breakwater_r74/"
const H03 := Rect2(-226,166,64,56)
const H03D := Rect2(-481,150,34,86)
const POCKET := Vector2(-183,194)
const RADIUS := 5.0
const DEEP_Y := -5.291
const SHELF_Y := -1.291
var checks := 0
var errors := 0
var first: Array = []
var volume: PhysicsDirectSpaceState3D
var deep_hits := 0
var floor_hits := 0
var floor_errors := 0
var rim_pairs := 0
var outside_hits := 0
var h03d_void := 0
var formula_mm := 0.0
var radius_mm := 0.0
var rim_mm := 0.0
var outside_mm := 0.0
var duplicate_hits := 0
var pocket_checks := 0
var deep_min := INF
var normals_min := INF
var topology:Dictionary = {}

func _initialize() -> void:
	_run.call_deferred()

func ck(ok:bool, loc:Variant)->void:
	checks += 1
	if not ok:
		errors += 1
		if first.size()<20: first.append(loc)

func open_scene(name0:String)->Node3D:
	var p := load(name0 if name0.begins_with("res://") else BASE+name0) as PackedScene
	if p == null: return null
	var view := p.instantiate() as Node3D
	root.add_child(view)
	return view

func settle()->void:
	for i in 3: await physics_frame
	volume = root.world_3d.direct_space_state

func cast(at:Vector2,omit:Array[RID]=[], mask:int=1)->Dictionary:
	var p := Vector3(at.x,4.0,at.y)
	var q := PhysicsRayQueryParameters3D.create(p,p-Vector3.UP*15.,mask,omit)
	return volume.intersect_ray(q)

func label(hit:Dictionary)->String:
	return String(hit.collider.name) if not hit.is_empty() else ""

func duplicate(p:Vector2,body:Dictionary)->bool:
	if body.is_empty(): return false
	var next := cast(p,[body.rid])
	return not next.is_empty() and absf(body.position.y-next.position.y)<.002

func control_positions()->PackedVector2Array:
	var points := PackedVector2Array()
	# Nearby roads and K3-16 cross sections. Do not sample the build footprint.
	for z in [149.851,157.103,165.314,166.318,177.771,189.353,204.429,217.671,223.91]:
		for x in [-238.123,-232.129,-230.129,-228.318,-226.821,-161.311,-151.133]:
			points.append(Vector2(x,z))
	# Independent terrace, streets, original workshop edge and other controls.
	for x in [-306.31,-278.53,-249.27,-172.21,-115.13,-74.61,-21.33,17.25]:
		for z in [-48.07,-17.21,8.39,45.33,94.31,131.87,277.18]:
			points.append(Vector2(x,z))
	for x in [-153.71,-143.45,-133.74,-118.25,-89.11,-80.42]:
		for z in [-48.44,-43.67,-39.03,-36.79,210.81,214.94,243.07]:
			points.append(Vector2(x,z))
	return points

func great_rect(r:Rect2,nx:int,nz:int)->PackedVector2Array:
	var out := PackedVector2Array()
	for i in nx:
		for j in nz:
			out.append(Vector2(lerpf(r.position.x+.119,r.end.x-.087,float(i)/maxi(1,nx-1)),
				lerpf(r.position.y+.078,r.end.y-.131,float(j)/maxi(1,nz-1))))
	return out

func validate_pocket(body: StaticBody3D)->void:
	var central := cast(POCKET)
	ck(not central.is_empty() and central.rid==body.get_rid() and absf(central.position.y-DEEP_Y)<.003,
		["exact six metre design pocket",label(central),central.get("position")])
	for r:float in [.53,1.04,1.53,2.04,2.53,3.04,3.37]:
		var expected:=DEEP_Y+RADIUS-sqrt(RADIUS*RADIUS-r*r)
		for i in 16:
			var az:=TAU*(float(i)+.328)/16.
			var at := POCKET+Vector2(cos(az),sin(az))*r
			var h := cast(at)
			var d := absf(h.position.y-expected) if not h.is_empty() else INF
			radius_mm = maxf(radius_mm,1000.*d)
			pocket_checks += 1
			ck(not h.is_empty() and h.rid==body.get_rid() and d<=.02,["independent R5 profile",at,r,label(h),d])
	for x:float in [-215.841,-208.363,-201.079,-194.321]:
		for z:float in [187.119,189.643,194.103,198.635,200.867]:
			var h:=cast(Vector2(x,z))
			ck(not h.is_empty() and h.rid==body.get_rid() and absf(h.position.y-SHELF_Y)<.006,
				["independent 2 m designed shelf",x,z,label(h),h.get("position")])

func validate_bed(terrain:Node3D,body:StaticBody3D)->void:
	for q in great_rect(H03,101,89):
		var hit := cast(q)
		floor_hits += 1
		if hit.is_empty() or hit.rid != body.get_rid():
			floor_errors += 1
			ck(false,["exact single native bowl body",q,label(hit)])
			continue
		deep_min = minf(deep_min,hit.position.y)
		normals_min = minf(normals_min,hit.normal.y)
		deep_hits += int(hit.position.y < DEEP_Y+.25)
		var double:=duplicate(q,hit)
		duplicate_hits += int(double)
		var calc:float=terrain.h03_surface_y(q)
		var e:=absf(hit.position.y-calc)
		formula_mm = maxf(formula_mm,e*1000.)
		ck(not double and hit.normal.y>0.0 and e<.04,["true face and height sampler",q,e,double,hit.normal.y])
	ck(deep_hits>0 and absf(deep_min-DEEP_Y)<.020,["deep bed reaches plan level",deep_min,deep_hits])
	for edge in 4:
		for i in 101:
			var f:=lerpf(.005,.995,float(i)/100.)
			var x:=lerpf(H03.position.x,H03.end.x,f)
			var z:=lerpf(H03.position.y,H03.end.y,f)
			var at:=Vector2([H03.position.x,H03.end.x,x,x][edge],[z,z,H03.position.y,H03.end.y][edge])
			var n:Vector2=[Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP][edge]
			var a:=at+n*.004
			var b:=at-n*.004
			var inside:=cast(a)
			var outside:=cast(b)
			var mutually_exclusive:bool=not inside.is_empty() and inside.rid==body.get_rid() and not outside.is_empty() and outside.rid!=body.get_rid()
			var level_diff:=absf(inside.position.y-outside.position.y) if mutually_exclusive else INF
			rim_mm=maxf(rim_mm,1000.*level_diff)
			rim_pairs += 1
			ck(mutually_exclusive and not duplicate(a,inside) and not duplicate(b,outside) and level_diff<.003,
				["sealed exclusive rim seam",edge,i,label(inside),label(outside),level_diff])

func audit_exact_faces(body:StaticBody3D)->void:
	var col:CollisionShape3D
	for n in body.get_children():
		if n is CollisionShape3D: col=n; break
	var shape := col.shape as ConcavePolygonShape3D if col else null
	ck(shape!=null,"actual concave render-mapped bowl shape")
	if shape==null:return
	var faces:=shape.get_faces()
	var edge_counts:= {}
	var samples_y:= {}
	var invalid:=0
	var spill:=0
	var duplicate_height_nodes:=0
	var area:=0.0
	for k in range(0,faces.size(),3):
		var pts: Array[Vector2i]=[]
		var vs: Array[Vector3]=[]
		for j in 3:
			var v:=col.to_global(faces[k+j])
			vs.append(v)
			spill += int(not H03.grow(.0001).has_point(Vector2(v.x,v.z)))
			var key:=Vector2i(roundi(v.x*10000.),roundi(v.z*10000.))
			pts.append(key)
			duplicate_height_nodes += int(samples_y.has(key) and absf(float(samples_y[key])-v.y)>.00015)
			samples_y[key]=v.y
		var a:=vs[1]-vs[0]
		var b:=vs[2]-vs[0]
		var proj_area:float=absf((a.cross(b)).y)*.5
		area+=proj_area
		invalid+=int(proj_area<1e-8)
		for n in 3:
			var p:=pts[n]
			var q:=pts[(n+1)%3]
			var forward:=p.x<q.x or (p.x==q.x and p.y<q.y)
			var e:=Vector4i(p.x,p.y,q.x,q.y) if forward else Vector4i(q.x,q.y,p.x,p.y)
			var count:Vector2i=edge_counts.get(e,Vector2i.ZERO)
			edge_counts[e]=count+Vector2i(1,1 if forward else -1)
	var joined_edges:=0
	var rim_edges:=0
	var non_manifold:=0
	for e:Vector4i in edge_counts:
		var val:Vector2i=edge_counts[e]
		if val==Vector2i(2,0):
			joined_edges+=1
		elif val.x==1 and ((e.x==e.z and e.x in [-2260000,-1620000]) or (e.y==e.w and e.y in [1660000,2220000])):
			rim_edges+=1
		else: non_manifold+=1
	ck(faces.size()>3 and absf(area-H03.get_area())<.03,["full exact rectangular plan projection",area])
	ck(invalid==0 and spill==0 and duplicate_height_nodes==0 and non_manifold==0 and rim_edges>0,["joint continuity and no mesh gaps",invalid,spill,duplicate_height_nodes,non_manifold,rim_edges])
	topology={"physical_triangles":faces.size()/3,"projected_area_m2":area,"valid_adjacent_edges":joined_edges,"rim_edges":rim_edges,
		"degenerate":invalid,"wrong_height_vertices":duplicate_height_nodes,"off_domain":spill,"non_manifold_edges":non_manifold}

func peel_fences(view:Node3D)->void:
	# Test floor ownership separately; deliberate physical rim guards remain on-guard
	# in the actual scene and are covered by the normal-layer closure lane.
	for n in view.find_children("*","StaticBody3D",true,false):
		var b := n as StaticBody3D
		var name0 := String(n.name)
		var ancestor := String(n.get_parent().name)
		if name0 in ["BowlClosure","BowlOldWeld","BowlNorthReturn","N02EndStop"] or "Guard" in name0 or "Guard" in ancestor or ancestor == "H03ClosedPerimeter":
			b.collision_layer=4

func negative_layer_control(body:StaticBody3D)->void:
	var before:=cast(POCKET)
	ck(not before.is_empty() and before.rid==body.get_rid(),"deep hit before negative control")
	body.collision_layer=0
	await settle()
	var after:=cast(POCKET)
	ck(after.is_empty(),["with bowl deliberately disabled, no ghost floor",label(after)])
	body.collision_layer=1
	await settle()
	var restored:=cast(POCKET)
	ck(not restored.is_empty() and restored.rid==body.get_rid(),"bowl restored after negative control")

func _run()->void:
	var args:=OS.get_cmdline_user_args()
	var control_path := args[1] if args.size()>1 else "BreakwaterR74BendQA.tscn"
	var control := open_scene(control_path)
	if control == null: quit(2); return
	peel_fences(control)
	await settle()
	var samples:=control_positions()
	var h03d:=great_rect(H03D,27,35)
	var prior_data:Array[Dictionary]=[]
	for p in samples:
		var d:=cast(p)
		prior_data.append({"y":d.position.y,"label":label(d)} if not d.is_empty() else {})
	for p in h03d:
		ck(cast(p).is_empty(),["baseline H03D remains dry open hold",p])
	ck(cast(POCKET).is_empty(),"baseline H03 excavation has no floor")
	root.remove_child(control)
	control.free()
	await settle()
	var selected:=args[0] if not args.is_empty() else "BreakwaterR74H03BowlQA.tscn"
	var candidate := open_scene(selected)
	if candidate == null: quit(2); return
	peel_fences(candidate)
	await settle()
	var t:=candidate.get_node_or_null("R74Terrain")
	var body:=candidate.get_node_or_null("R74Terrain/H03Bowl/Collision") as StaticBody3D
	ck(t != null and t.h03_generated and t.h03_bounds==H03 and body!=null,"agreed audited bowl contract")
	if t==null or body==null:
		print(JSON.stringify(first))
		quit(1); return
	var macros:=0
	for n in candidate.find_children("*","StaticBody3D",true,false):
		macros += int(n.name=="MacroFormationCollision")
	ck(macros==1,["only one macro owner",macros])
	ck(String(ProjectSettings.get_setting("application/run/main_scene",""))=="res://main.tscn","default unchanged")
	for i in samples.size():
		var p:=samples[i]
		var old:=prior_data[i]
		if not old.is_empty(): outside_hits+=1
		var current:=cast(p)
		if old.is_empty() or current.is_empty():
			ck(old.is_empty()==current.is_empty(),["neighboring support retains",p])
			continue
		var d:=absf(old.y-current.position.y)
		outside_mm=maxf(outside_mm,d*1000.)
		ck(d<.0001 and current.rid!=body.get_rid() and label(current)==old.label,["unchanged outside, no bowl/floor spill",p,d])
	for q in h03d:
		var h:=cast(q)
		h03d_void+=int(h.is_empty())
		ck(h.is_empty(),["do not open H03D or fill its void",q,label(h)])
	audit_exact_faces(body)
	validate_pocket(body)
	validate_bed(t,body)
	await negative_layer_control(body)
	print("R74_H03_GEOMETRY ",JSON.stringify({"checks":checks,"failures":errors,"first_errors":first,"scene":selected,"control_scene":control_path,
		"h03_column_rays":floor_hits,"h03_support_errors":floor_errors,"duplicate_near_ground_columns":duplicate_hits,
		"rim_pairs":rim_pairs,"max_rim_step_mm":rim_mm,"max_sampler_deviation_mm":formula_mm,
		"pocket_radius_probes":pocket_checks,"max_r5_geometry_error_mm":radius_mm,"lowest_sample_y":deep_min,
		"min_bed_normal_y":normals_min,"h03d_void_columns":h03d_void,"outside_supports":outside_hits,"max_outside_delta_mm":outside_mm,
		"topology":topology,"single_macro_owner":macros==1,"default_scene_unchanged":true}))
	quit(0 if errors==0 else 1)
