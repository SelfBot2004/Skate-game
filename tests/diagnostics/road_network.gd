extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var scene = load("res://examples/breakwater_r74/road_network/RoadNetwork.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var ok: bool = not scene.failed and scene.road_count == 22 and scene.overlay.get_child_count() == 26
	ok = ok and scene.find_children("*","CollisionObject3D",true,false).is_empty()
	var points: PackedVector3Array = scene.vertices
	var area := 0.0
	for i in range(0, points.size(), 3):
		var normal := (points[i+1]-points[i]).cross(points[i+2]-points[i])
		ok = ok and normal.is_finite() and normal.y > 0.0
		area += normal.y * 0.5
	print("Projected asphalt m2=",area)
	var samples := 0
	for profile in scene.read_data(scene.BASE+"R7_1_Terrain_and_Levels").road_profiles:
		for row in profile.stations_m_x_z_y:
			var p := Vector2(row[1],row[2])
			var found := false
			for j in range(0, points.size(), 3):
				var a := Vector2(points[j].x,points[j].z)
				if a.distance_squared_to(p) > 400:
					continue
				var b := Vector2(points[j+1].x,points[j+1].z)
				var c := Vector2(points[j+2].x,points[j+2].z)
				if maxf((b-a).cross(p-a),maxf((c-b).cross(p-b),(a-c).cross(p-c))) <= 0.001:
					found = true
					break
			if not found:
				push_error("Missing surface %s %s" % [profile.id,row[0]])
				ok = false
			samples += 1
	print("Profile samples=", samples, " result=", "PASS" if ok else "FAIL")
	quit(0 if ok else 1)
