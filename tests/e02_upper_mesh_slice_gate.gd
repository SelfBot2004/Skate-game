extends SceneTree
const MeshSource := preload("res://examples/breakwater_r74/road_batch/multi_road_batch_terrain.gd")
const SOURCE := "res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"
const START := 22.25
const END := 31.00
const TOL := .0045
const CLOSURE_CONTROL := Vector2(30.50,2.3725)
const NEW_SLICES := [30.375,30.625]
var count := 0
var bad := []

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var t := MeshSource.new()
	var terrain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SOURCE))
	t.grid = terrain.grid
	var row := {"id":"E02Upper","road":"E02","start_m":START,"end_m":END,
		"width_m":7.3,"left_pave_m":3.99,"right_pave_m":5.61,"left_cut_m":4.48,"right_cut_m":6.26}
	for profile: Dictionary in terrain.road_profiles:
		if profile.id == "E02": row.profile = profile.stations_m_x_z_y
	var span := Vector2(START,END)
	var rows: Array[float] = t._batch_stations(row, span)
	var generated: Dictionary = t._batch_build(row,span)
	var asphalt: Dictionary = generated.parts.Carriageway
	var collision := ConcavePolygonShape3D.new()
	collision.set_faces(asphalt.faces)
	var shape := CollisionShape3D.new()
	shape.shape = collision
	var body := StaticBody3D.new()
	body.add_child(shape)
	root.add_child(body)
	for i in 3: await physics_frame
	var samples: Array[Vector2] = [CLOSURE_CONTROL]
	for s0: float in [30.5]+NEW_SLICES:
		for ds: float in [-.035,-.020,-.01,-.005,-.002,-.001,0.,.001,.002,.005,.01,.020,.035]:
			for lateral: float in [-3.37,-2.3725,-1.20,-.30,0.03,.31,1.20,2.15,2.3725,2.60,3.36]:
				samples.append(Vector2(s0+ds,lateral))
	var max_delta := 0.
	for q: Vector2 in samples:
		for first in [0.045,0.055]:
			var xz: Vector2 = t._batch_xz(row,q.x,q.y)
			var y: float = t._batch_y(row,q.x,q.y,span)
			var query := PhysicsRayQueryParameters3D.create(Vector3(xz.x,y+first,xz.y),Vector3(xz.x,y-.035,xz.y),1)
			query.hit_back_faces = false
			var h := root.world_3d.direct_space_state.intersect_ray(query)
			var d := absf(h.position.y-y) if not h.is_empty() else INF
			count += 1
			if h.is_empty() or h.collider != body or d > TOL:
				bad.append([q.x,q.y,first])
			if is_finite(d): max_delta=maxf(max_delta,d)
	t.free()
	print("E02_SLICE ",JSON.stringify({"span_m":[START,END],"seam_rows":rows.filter(func(v: float):return v>30.2 and v<30.75),
		"rays":count,"failures":bad.size(),"failed_first":bad.slice(0,20),"max_delta_mm":max_delta*1000.}))
	quit(int(not bad.is_empty()))
