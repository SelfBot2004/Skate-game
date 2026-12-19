extends SceneTree
class Road extends "res://examples/breakwater_r74/e01_customs_join/e01_customs_join_terrain.gd":
	func _ready() -> void: pass
const Cap := preload("res://examples/breakwater_r74/road_batch/RoadBatchHolds.tscn")
class EarlierFootway extends "res://examples/breakwater_r74/east_walk/east_walk_terrain.gd":
	func _ready() -> void: pass
const WalkHolds := preload("res://examples/breakwater_r74/east_walk/east_walk_holds.gd")
func _initialize() -> void:
	run.call_deferred()
func run() -> void:
	var t:=Road.new()
	var q:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"))
	t.grid=q.grid
	var road:Dictionary={"id":"E01CustomsLink","road":"E01","start_m":96.5,"end_m":151.25,"width_m":7.3,
		"left_pave_m":5.61,"right_pave_m":3.99,"left_cut_m":6.26,"right_cut_m":4.48}
	for profile:Dictionary in q.road_profiles:
		if profile.id=="E01":road.profile=profile.stations_m_x_z_y
	var section: Dictionary=t._batch_build(road,Vector2(96.5,151.25))
	if section.is_empty():quit(1);return
	t._batch_by_id[road.id]=road
	t.road_rows.append(road)
	var level:=Node3D.new()
	root.add_child(level)
	t.name="R74Terrain"
	level.add_child(t)
	for k:String in section.parts:t._emit_n02_part(k,section.parts[k])
	var hold:=Cap.instantiate()
	level.add_child(hold)
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.19
	capsule.height=.50
	var mover:=CharacterBody3D.new()
	mover.collision_layer=0
	mover.position=Vector3(0.,40.,0.)
	var node:=CollisionShape3D.new()
	node.shape=capsule
	mover.add_child(node)
	root.add_child(mover)
	for i in 8:await physics_frame
	var bad:=[]
	var count:=0
	var state:=root.world_3d.direct_space_state
	for id:String in hold.installed:
		var spec:Dictionary=hold.installed[id]
		var d:=Vector2(spec.axis.y,-spec.axis.x)
		for ratio:float in [-.91,-.74,-.56,-.37,-.18,0.,.18,.37,.56,.74,.91]:
			var p:Vector2=spec.xz+spec.axis*(float(spec.width)*ratio/2.)
			for side:float in [-1.,1.]:
				var base:float=spec.bottom+.14
				for u:float in [-.185,0.,.185]:
					for distance:float in [.125,.18,.24,.30,.45,.60,.80,1.05]:
						var z:Vector2=p+spec.axis*u+d*side*distance
						var hit:=state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(z.x,spec.bottom+2.,z.y),Vector3(z.x,spec.bottom-.5,z.y),1))
						if not hit.is_empty() and hit.collider!=spec.body:base=maxf(base,hit.position.y)
				var at:=p+d*side*.96
				var col:=KinematicCollision3D.new()
				var moved:=mover.test_move(Transform3D(Basis.IDENTITY,Vector3(at.x,base+.265,at.y)),
					Vector3(-d.x*side*1.92,0.,-d.y*side*1.92),col,.001)
				count+=1
				if not moved or col.get_collider()!=spec.body or col.get_travel().length()>=.9:bad.append([id,ratio,side])
	# Compare the live new hold specs against the exact existing shared
	# hold emitter evaluated for both old road intervals, excluding name.
	var original := []
	var match_exact := true
	var fields := ["xz","axis","bottom","width","station","terminal","outward","inset_m","terminal_clearance","footprint","lateral_shift"]
	for pair: Array in [["E01Middle",96.5,140.25,-1.],["EastExtraE01Verge",146.25,151.25,1.]]:
		var older:=road.duplicate()
		older.id=pair[0]
		older.start_m=pair[1]
		older.end_m=pair[2]
		t._batch_by_id[older.id]=older
		var side:=float(pair[3])
		var terminal:=float(older.start_m if side<0. else older.end_m)
		var old_panel:Dictionary=hold._cap_spec(t,older,terminal,side,String(older.id))
		var cur:Dictionary=hold.installed.get("E01CustomsLink"+("StartHold" if side<0. else "EndHold"),{})
		if old_panel.is_empty() or cur.is_empty(): match_exact=false; continue
		var then_values: Array=[]
		var now_values: Array=[]
		for key:String in fields:
			then_values.append(old_panel[key])
			now_values.append(cur[key])
		var equal:=var_to_bytes(then_values)==var_to_bytes(now_values)
		match_exact=match_exact and equal
		var polygon: Array=[]
		for p:Vector2 in old_panel.footprint:polygon.append([p.x,p.y])
		original.append({"older_source":older.id,"terminal":terminal,"exact_geometry_bytes":equal,"footprint":polygon})
		t._batch_by_id.erase(older.id)
	# Compile the already-published footway plan with its identical native
	# generator in a separate unrendered root: real cut and cap footprints,
	# not a speculative 250mm sleeve along the whole planned K3 alignment.
	var flat:=Node3D.new()
	root.add_child(flat)
	var old_walk:=EarlierFootway.new()
	old_walk.grid=q.grid
	old_walk.name="R74Terrain"
	old_walk._prepare_walks()
	flat.add_child(old_walk)
	var earlier_hold:=WalkHolds.new()
	flat.add_child(earlier_hold)
	for z in 8:await physics_frame
	var pavements:Dictionary={}
	for key:String in old_walk.walk_rows:
		var proof := {"cut":[],"caps":[]}
		for cell:Dictionary in old_walk.walk_rows[key].cuts:
			var polygon: Array=[]
			for v:Vector3 in cell.verts:polygon.append([v.x,v.z])
			proof.cut.append(polygon)
		for which:String in ["StartHold","EndHold"]:
			var spec:Dictionary=earlier_hold.installed.get(key+which,{})
			if spec.is_empty():continue
			var polygon: Array=[]
			for p:Vector2 in spec.footprint:polygon.append([p.x,p.y])
			proof.caps.append(polygon)
		pavements[key]=proof

	var knots:=t.link_stations(road,Vector2(96.5,151.25))
	var near_cuts:= []
	for i in section.cuts.size():
		if knots[i]>=146.25 or knots[i+1]<=140.25:continue
		var poly:=[]
		for corner:Vector3 in section.cuts[i].verts:poly.append([corner.x,corner.z])
		near_cuts.append(poly)
	var outer := []
	for spec:Dictionary in hold.installed.values():
		var poly:=[]
		for point:Vector2 in spec.footprint:poly.append([point.x,point.y])
		outer.append(poly)
	var file:=FileAccess.open(OS.get_environment("E01_CUSTOMS_BASELINE"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"new_cut":near_cuts,"outer_caps":outer,"hard_s_m":[140.25,146.25],"retained_panels":original,"existing_footways":pavements}))

	print("R9_CAP_SWEEPS ",JSON.stringify({"closed":hold.closed_ready,"caps":hold.installed.size(),"stops":count-bad.size(),"tries":count,"failures":bad,"baseline_panels_exact":match_exact,"existing_walks":pavements.size()}))
	quit(int(not hold.closed_ready or not earlier_hold.closed_ready or not match_exact or not bad.is_empty() or pavements.size()!=4))
