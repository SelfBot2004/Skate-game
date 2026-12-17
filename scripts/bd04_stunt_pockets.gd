extends Node3D
## Independently authored BD-04 whitebox: Sorting Terrace and Waterfront Rollers.
## Coordinates use the masterplan datum: x east, +y up, Godot -z north.
## Child contains no replacement of legacy routes or navigation.
const TERRACE := &"bd04_sorting_terrace"
const WATERFRONT := &"bd04_waterfront_rollers"
const SORT_CENTER_Z := -52.5
const SORT_MIN := -43.0
const SORT_MAX := -16.0
const SORT_WEST_FEED := -49.0
const SORT_EAST_FEED := -11.0
const WATER_CENTER_X := 53.0
const WATER_MIN_Z := -27.0
const WATER_MAX_Z := 25.0
const JOIN_LIFT := 0.018
const SURFACE_STEP := 0.3
var _built := false
var _edge_beam: StaticBody3D

func build() -> void:
	if _built:
		return
	_built = true
	_build_ribbon(TERRACE, [SORT_WEST_FEED,SORT_MIN,-34.0,-25.0,SORT_MAX,SORT_EAST_FEED],
		Color("#807b6e"),Color("#e1b35c"),Color("#485b5e"))
	_build_ribbon(WATERFRONT, [WATER_MIN_Z,-24.0,-12.0,0.0,12.0,24.0,WATER_MAX_Z],
		Color("#627e82"),Color("#a8d0cc"),Color("#485b5e"))
	_build_beam()

func entry(pocket: StringName, reverse := false) -> Dictionary:
	if pocket == TERRACE:
		return {"spawn":to_global(Vector3(-7.4 if reverse else -52.6,0.40,SORT_CENTER_Z)),
			"heading": (global_basis * (Vector3.LEFT if reverse else Vector3.RIGHT)).normalized(),
			"exit_station": SORT_WEST_FEED - 1.0 if reverse else SORT_EAST_FEED + 1.0,
			"axis": &"x"}
	if pocket == WATERFRONT:
		return {"spawn":to_global(Vector3(WATER_CENTER_X,0.40,28.0 if reverse else -30.0)),
			"heading": (global_basis * (Vector3.FORWARD if reverse else Vector3.BACK)).normalized(),
			"exit_station": WATER_MIN_Z - 1.0 if reverse else WATER_MAX_Z + 1.0,
			"axis": &"z"}
	return {}

func edge_grind_line() -> Dictionary:
	return {"start":to_global(Vector3(-33.5,3.50,-56.4)), "end":to_global(Vector3(-25.5,3.50,-56.4)), "body":_edge_beam}

static func _cos_ease(t: float) -> float:
	return (1.0 - cos(PI * clampf(t,0.0,1.0))) * 0.5

static func surface_height(pocket: StringName, station: float) -> float:
	if pocket == TERRACE:
		if station < SORT_WEST_FEED or station > SORT_EAST_FEED:
			return 0.0
		if station < SORT_MIN:
			return lerpf(JOIN_LIFT,0.8,_cos_ease(inverse_lerp(SORT_WEST_FEED,SORT_MIN,station)))
		if station < -34.0:
			return lerpf(0.8,3.2,_cos_ease(inverse_lerp(SORT_MIN,-34.0,station)))
		if station <= -25.0:
			return 3.2
		if station < SORT_MAX:
			return lerpf(3.2,0.8,_cos_ease(inverse_lerp(-25.0,SORT_MAX,station)))
		return lerpf(0.8,JOIN_LIFT,_cos_ease(inverse_lerp(SORT_MAX,SORT_EAST_FEED,station)))
	if pocket == WATERFRONT:
		if station < WATER_MIN_Z or station > WATER_MAX_Z:
			return 0.0
		if station < -24.0 or station > 24.0:
			return JOIN_LIFT
		var i := mini(floori((station+24.0)/12.0),3)
		# Original O11–O14 rise south to north; chainage increases south in Godot.
		var peaks: Array[float] = [1.2,1.0,0.8,0.6]
		var t := (station + 24.0 - float(i)*12.0)/12.0
		return JOIN_LIFT + (peaks[i]-JOIN_LIFT)*pow(sin(PI*t),2.0)
	return 0.0

static func _half_width(pocket: StringName, station: float) -> float:
	if pocket == WATERFRONT:
		# Exactly 10 m overall dedicated footprint; decorative banks share surface.
		return 5.0
	if station < SORT_MIN:
		return lerpf(2.10,4.5,_cos_ease(inverse_lerp(SORT_WEST_FEED,SORT_MIN,station)))
	if station > SORT_MAX:
		return lerpf(4.5,2.10,_cos_ease(inverse_lerp(SORT_MAX,SORT_EAST_FEED,station)))
	return 4.5

func _point(pocket: StringName, station: float, across: float) -> Vector3:
	var edge := _half_width(pocket,station) * across
	var lift := surface_height(pocket,station)
	if pocket == TERRACE:
		return Vector3(station,lift,SORT_CENTER_Z-edge)
	return Vector3(WATER_CENTER_X+edge,lift,station)

func _build_ribbon(pocket: StringName, breaks: Array[float], mid: Color, stripe: Color, side: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path := PackedFloat32Array()
	path.append(breaks[0])
	for i in range(1,breaks.size()):
		var a := breaks[i-1]
		var b := breaks[i]
		var n := ceili((b-a)/SURFACE_STEP)
		for q in range(1,n+1):
			path.append(lerpf(a,b,float(q)/float(n)))
	# Shared boundary stripes receive color, not overlapping decals or collision.
	var columns: Array[float] = [-1.0,-0.90,-0.86,0.0,0.86,0.90,1.0]
	for i in range(path.size()-1):
		for j in range(columns.size()-1):
			var tint := stripe if j in [1,4] else mid
			var p0 := _point(pocket,path[i],columns[j])
			var p1 := _point(pocket,path[i],columns[j+1])
			var p2 := _point(pocket,path[i+1],columns[j+1])
			var p3 := _point(pocket,path[i+1],columns[j])
			_quad(st,p0,p1,p2,p3,tint)
		for flank: float in [-1.0,1.0]:
			var hi_a := _point(pocket,path[i],flank)
			var hi_b := _point(pocket,path[i+1],flank)
			if maxf(hi_a.y,hi_b.y) > JOIN_LIFT + 0.002:
				var lo_a := Vector3(hi_a.x,0,hi_a.z)
				var lo_b := Vector3(hi_b.x,0,hi_b.z)
				if flank < 0.0:
					_quad(st,lo_a,hi_a,hi_b,lo_b,side)
				else:
					_quad(st,hi_a,lo_a,lo_b,hi_b,side)
	st.generate_normals()
	var mesh := st.commit()
	var instance := MeshInstance3D.new()
	instance.name = String(pocket) + "_mesh"
	instance.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.87
	instance.material_override = mat
	add_child(instance)
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	var body := StaticBody3D.new()
	body.name = String(pocket) + "_support"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)

func _quad(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3,tint: Color) -> void:
	for p: Vector3 in [a,b,c,a,c,d]:
		st.set_color(tint)
		st.set_uv(Vector2(p.x,p.z)/4.0)
		st.add_vertex(p)

func _build_beam() -> void:
	# O09, authored parallel to X travel (orientation follows prose/geometry).
	# Footprint stays against the far edge; collider does not cross the ride lane.
	var beam := BoxMesh.new()
	beam.size = Vector3(8.0,0.30,0.40)
	var shape := BoxShape3D.new()
	shape.size = beam.size
	_edge_beam = StaticBody3D.new()
	_edge_beam.name = "SortingEdgeBeam"
	_edge_beam.position = Vector3(-29.5,3.35,-56.4)
	_edge_beam.collision_layer = 16
	_edge_beam.collision_mask = 0
	_edge_beam.add_to_group("grind_rail")
	add_child(_edge_beam)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	_edge_beam.add_child(collider)
	var visual := MeshInstance3D.new()
	visual.mesh = beam
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#445867")
	material.metallic = 0.67
	material.roughness = 0.48
	visual.material_override = material
	_edge_beam.add_child(visual)
