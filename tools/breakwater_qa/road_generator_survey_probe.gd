extends SceneTree
## Offline tool comparison only. Never run with the production main scene.

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var path := args[0] if args.size()>=1 else "res://e06-survey.json"
	var shoulder := 1.96 if args.size()==2 and args[1]=="--shoulder-proxy" else 0.
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary:
		push_error("Missing native survey export")
		quit(2)
		return
	var rs := RoadManager.new()
	rs.name = "IsolatedRoadGenerator"
	rs.auto_refresh = false
	rs.density = .25
	var r := RoadContainer.new()
	r.name = "Trial"
	r.create_edge_curves = true
	var points: Array[RoadPoint] = []
	rs.add_child(r)
	for idx:int in data.stations.size():
		var row: Array = data.stations[idx]
		var rp := RoadPoint.new()
		rp.name = "SurveyStation%s" % idx
		rp.flatten_terrain = false
		rp.auto_lanes = false
		rp.traffic_dir = [RoadPoint.LaneDir.REVERSE, RoadPoint.LaneDir.FORWARD]
		rp.lanes = [RoadPoint.LaneType.NO_MARKING, RoadPoint.LaneType.NO_MARKING]
		rp.lane_width = float(data.width) * .5
		rp.shoulder_width_l = shoulder
		rp.shoulder_width_r = shoulder
		rp.gutter_profile = Vector2.ZERO
		rp.prior_mag = (float(row[0])-float(data.stations[maxi(idx-1,0)][0]))/3.
		rp.next_mag = (float(data.stations[mini(idx+1,data.stations.size()-1)][0])-float(row[0]))/3.
		var forward := Vector3(row[4],row[5],row[6]).normalized()
		rp.transform = Transform3D(Basis.looking_at(-forward),Vector3(row[1],row[2],row[3]))
		r.add_child(rp)
		points.append(rp)
	for i in range(1,points.size()):
		points[i-1].next_pt_init = points[i-1].get_path_to(points[i])
		points[i].prior_pt_init = points[i].get_path_to(points[i-1])
	root.add_child(rs)
	for i in 7:
		await physics_frame
	var segs: Array = r.get_segments()
	var mesh_count := 0
	var shapes := 0
	for s in segs:
		if s.road_mesh != null and s.road_mesh.mesh != null:
			mesh_count += 1
	shapes = r.find_children("*","CollisionShape3D",true,false).size()
	var space := root.world_3d.direct_space_state
	var classes := {"centre":{"total":0,"miss":0,"max_height_delta_mm":0.0},
		"crowned":{"total":0,"miss":0,"max_height_delta_mm":0.0},
		"footways":{"total":0,"miss":0,"max_height_delta_mm":0.0}}
	for row: Array in data.samples:
		var u: float = absf(float(row[1]))
		var k := "centre" if u<.001 else ("crowned" if u<2.75 else "footways")
		var result: Dictionary = classes[k]
		result.total += 1
		var p := Vector3(row[2],row[4],row[3])
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.,p-Vector3.UP*2.,1))
		if hit.is_empty():
			result.miss += 1
		else:
			result.max_height_delta_mm = maxf(result.max_height_delta_mm,1000.*absf(hit.position.y-p.y))
	print("ROAD_GENERATOR_E06 ", JSON.stringify({"mesh_segments":mesh_count,"collision_shapes":shapes,
		"native_surface_samples":data.samples.size(),"shoulder_proxy_each_m":shoulder,"classes":classes,"stock_profile_m":data.closed_span_m,
		"comparison":"Pinned plugin 2 lanes at surveyed XYZ; production content not loaded in tool sandbox"}))
	quit(0 if mesh_count >= points.size()-1 and shapes >= 1 else 2)
