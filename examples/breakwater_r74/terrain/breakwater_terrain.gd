class_name BreakwaterTerrain
extends Node3D
## Preview macro formation. Coordinates are already Godot X/Z in the R7 plans.
const TERRAIN = "res://docs/breakwater-docks/R7.1/Breakwater_Docks_R7_1_Terrain_and_Levels.json"
const PLAN = "res://docs/breakwater-docks/R7.1/Breakwater_Docks_Masterplan_R7_1.json"
const OVERLAY = "res://docs/breakwater-docks/R7.1/R7_4_Integration_and_Stunt_Register.json"
const WATER_Y := -2.5
var profiles: Dictionary
var door_platforms: Dictionary
var conditional_platform: Dictionary
var cuts: Dictionary
var stats: Dictionary
var faces := PackedVector3Array()
var preview_bounds := Rect2()
var generated := false

static func world_xzy(x: float, z: float, y: float) -> Vector3:
	return Vector3(x, y, z)

static func world_enu(east: float, north: float, up: float) -> Vector3:
	return Vector3(east, up, -north)

static func load_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open terrain source: " + path)
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
		push_error("Invalid terrain JSON: " + path)
		return {}
	return parser.data

func _ready() -> void:
	build()

func cut_additional(polys: Array, _cell: Rect2) -> Array:
	return polys

func build() -> void:
	if generated:
		return
	var t := load_json(TERRAIN)
	var p := load_json(PLAN)
	var o := load_json(OVERLAY)
	if t.is_empty() or p.is_empty() or o.is_empty() or t.units != "metres" or p.units != "metres":
		push_error("Terrain source missing or units are not metres")
		return
	if p.axes != "Godot local X east, Z south, Y up; north is up on map":
		push_error("Unexpected R7.1 source axes")
		return

	for key in ["road_profiles", "walking_and_skate_profiles"]:
		for row in t[key]:
			profiles[row.id] = row
	for row in o.terrain_profile_overrides:
		profiles[row.id] = row
	for row in t.building_platforms:
		door_platforms[row.building] = row
	for row in o.door_platform_overrides:
		door_platforms[row.building] = row
	conditional_platform = o.conditional_B28_platform

	for item in p.items:
		if item.id in ["H03", "H03D"]:
			cuts[item.id] = from_bounds(item.bounds)
	for item in o.heroes:
		if cuts.has(item.id):
			cuts[item.id] = from_bounds(item.bounds)
	var land := PackedVector2Array()
	for pair in p.land_polygon:
		land.append(Vector2(pair[0], pair[1]))
	preview_bounds = from_bounds(p.envelope)

	var g: Dictionary = t.grid
	var rows: Array = g.rows_z_cols_x
	var nx := int(g.x_count)
	var nz := int(g.z_count)
	var step := float(g.step)
	if nx < 2 or nz < 2 or step <= 0 or rows.size() != nz or land.size() < 3 or cuts.size() != 2:
		push_error("Invalid terrain grid dimensions, coastline or excavation definitions")
		return
	var count_valid := 0
	for row in rows:
		if not row is Array or row.size() != nx:
			push_error("Unexpected sample row width")
			return
		for v in row:
			if v != null and not v is float and not v is int:
				push_error("Unexpected sample type")
				return
			if v != null:
				if not is_finite(float(v)):
					push_error("Nonfinite terrain height")
					return
				count_valid += 1
	var land_triangle_count := 0
	var cut_triangle_count := 0
	for iz in range(nz - 1):
		for ix in range(nx - 1):
			var at := Vector2(g.x_origin + ix * step, g.z_origin + iz * step)
			var a = point_at(at, rows[iz][ix])
			var b = point_at(at + Vector2(step, 0), rows[iz][ix+1])
			var c = point_at(at + Vector2(0, step), rows[iz+1][ix])
			var d = point_at(at + Vector2(step, step), rows[iz+1][ix+1])
			# Choose the cell diagonal retaining more valid triangles near the nodata boundary.
			var base_tris := [[a, b, c], [b, d, c]]
			if b == null or c == null:
				base_tris = [[a, b, d], [a, d, c]]
			var cell := Rect2(at, Vector2(step, step))
			for tri in base_tris:
				if null in tri:
					continue
				var polys: Array = [tri]
				land_triangle_count += 1
				for rect: Rect2 in cuts.values():
					if cell.intersects(rect):
						var kept: Array = []
						for poly in polys:
							kept.append_array(remove_cut(poly, rect))
						polys = kept
						cut_triangle_count += 1
				for polygon in cut_additional(polys, cell):
					add_polygon(polygon)

	if faces.is_empty():
		push_error("R7 terrain produced no faces")
		return
	var terrain_mesh := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = faces
	var norms := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var n := (faces[i+2] - faces[i]).cross(faces[i+1] - faces[i]).normalized()
		norms.append(n)
		norms.append(n)
		norms.append(n)
	arrays[Mesh.ARRAY_NORMAL] = norms
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var draw_terrain := MeshInstance3D.new()
	draw_terrain.name = "MacroFormation"
	draw_terrain.mesh = terrain_mesh
	draw_terrain.material_override = project_material(Color("#7b8b80"))
	add_child(draw_terrain)

	var terrain_body := StaticBody3D.new()
	terrain_body.name = "MacroFormationCollision"
	var collider := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(faces)
	collider.shape = concave
	terrain_body.add_child(collider)
	add_child(terrain_body)

	# Basin preview only. Visual layer is kept separate from terrain and never collides.
	var basin := MeshInstance3D.new()
	basin.name = "HarbourWaterPreview"
	var water := PlaneMesh.new()
	water.size = Vector2(175, 135)
	basin.position = Vector3(47.5, WATER_Y, 222.5)
	basin.mesh = water
	basin.material_override = project_material(Color("#225674"))
	add_child(basin)
	stats = {"units":"metres", "east":"+X", "north":"-Z", "up":"+Y",
		"source_origin_xz":[g.x_origin, g.z_origin], "quay_datum_y":0.0, "water_y":WATER_Y,
		"envelope_xz":p.envelope, "grid_max_xz":[g.x_origin+(nx-1)*step,g.z_origin+(nz-1)*step],
		"step_m":step, "samples":nx * nz, "valid_samples":count_valid,
		"nodata_samples":nx * nz - count_valid, "uncut_grid_triangles":land_triangle_count,
		"candidate_cut_triangles":cut_triangle_count, "final_triangles":faces.size()/3,
		"effective_profiles":profiles.size(), "effective_door_platforms":door_platforms.size(),
		"r74_profile_overrides":o.terrain_profile_overrides.size(), "r74_door_overrides":o.door_platform_overrides.size()}
	generated = true

static func from_bounds(bounds: Array) -> Rect2:
	return Rect2(Vector2(bounds[0], bounds[1]), Vector2(bounds[2]-bounds[0], bounds[3]-bounds[1]))

static func project_material(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.93
	mat.albedo_color = colour
	return mat

static func point_at(at: Vector2, value: Variant) -> Variant:
	return null if value == null else world_xzy(at.x, at.y, value)

static func clip_half(poly: Array, axis: int, limit: float, inside_sign: float) -> Array:
	if poly.is_empty():
		return []
	var out: Array = []
	var previous: Vector3 = poly.back()
	for current: Vector3 in poly:
		var dp := (previous[axis] - limit) * inside_sign
		var dc := (current[axis] - limit) * inside_sign
		if (dc >= 0) != (dp >= 0):
			out.append(previous.lerp(current, dp / (dp - dc)))
		if dc >= 0:
			out.append(current)
		previous = current
	return out

static func remove_cut(tri: Array, rect: Rect2) -> Array:
	# Partition exterior into disjoint strips, retaining interpolated heights on exact cuts.
	var inside := tri
	var remaining: Array = []
	for edge in [[0, rect.position.x, 1.0], [0, rect.end.x, -1.0], [2, rect.position.y, 1.0], [2, rect.end.y, -1.0]]:
		remaining.append(clip_half(inside, edge[0], edge[1], -edge[2]))
		inside = clip_half(inside, edge[0], edge[1], edge[2])
	return remaining

func add_polygon(poly: Array) -> void:
	for j in range(1, poly.size()-1):
		var a: Vector3 = poly[0]
		var b: Vector3 = poly[j]
		var c: Vector3 = poly[j+1]
		if (b-a).cross(c-a).length_squared() > 0.00000001:
			faces.append(a)
			faces.append(b)
			faces.append(c)
