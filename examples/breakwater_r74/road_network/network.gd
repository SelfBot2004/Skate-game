extends Node3D
## Isolated construction view. Never attach to a live terrain owner.
const DATA := "res://docs/breakwater-docks/"
const BASE := "R7.1/Breakwater_Docks_"
const CENTRE := Vector3(-205.5, 0, 125)
var camera := Camera3D.new()
var overlay := Node3D.new()
var vertices := PackedVector3Array()
var owners: Array[PackedVector2Array] = []
var bins := {}
var levels := {}
var road_count := 0
var failed := false

func read_data(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(DATA + path + ".json"))

func cell(p: Vector2) -> Vector2i:
	return Vector2i((p / 16.0).floor())

func xz(row: Array) -> Vector2:
	return Vector2(row[1], row[2])

# Give each plan location a single macro level across intersecting strips.
func lift(p: Vector2) -> Vector3:
	var best := INF
	var height := 0.0
	for segment: Array in levels[cell(p)]:
		var a: Vector2 = segment[0]
		var b: Vector2 = segment[1]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := q.distance_squared_to(p)
		if d < best:
			best = d
			height = lerpf(segment[2], segment[3], a.distance_to(q) / a.distance_to(b))
	return Vector3(p.x, height, p.y)

func cells(poly: PackedVector2Array) -> Array[Vector2i]:
	var bounds := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		bounds = bounds.expand(p)
	var result: Array[Vector2i] = []
	for x in range(cell(bounds.position).x, cell(bounds.end).x + 1):
		for z in range(cell(bounds.position).y, cell(bounds.end).y + 1):
			result.append(Vector2i(x,z))
	return result

# Subtract earlier strips at junctions to prevent overlapping asphalt.
func pave(poly: PackedVector2Array, id: String) -> void:
	var pieces: Array[PackedVector2Array] = [poly]
	var nearby := {}
	for key in cells(poly):
		for index in bins.get(key, []):
			nearby[index] = true
		bins.get_or_add(key, []).append(owners.size())
	for index in nearby:
		var clipped: Array[PackedVector2Array] = []
		for part in pieces:
			clipped.append_array(Geometry2D.clip_polygons(part, owners[index]))
		pieces = clipped
	owners.append(poly)
	for part in pieces:
		# Clipping coincident edges can leave a zero-width return segment.
		if part.size() == 3 and absf((part[1]-part[0]).cross(part[2]-part[0])) < 0.0001:
			continue
		var indices := Geometry2D.triangulate_polygon(part)
		if indices.is_empty():
			push_error("Cannot triangulate " + id + str(part))
			failed = true
		for i in range(0, indices.size(), 3):
			var a := part[indices[i]]
			var b := part[indices[i+1]]
			var c := part[indices[i+2]]
			if (b-a).cross(c-a) == 0.0:
				continue
			for j in [0, 2, 1]:
				vertices.append(lift(part[indices[i+j]]))

func section(rows: Array, i: int, half_width: float) -> Vector2:
	var a := xz(rows[maxi(i-1,0)])
	var b := xz(rows[i])
	var c := xz(rows[mini(i+1,rows.size()-1)])
	var before := (b-a).normalized()
	var after := (c-b).normalized()
	var normal := (before+after).normalized().orthogonal()
	return normal * half_width / maxf(absf(normal.dot(before.orthogonal())),absf(normal.dot(after.orthogonal())))

func display_mesh(parent: Node, points: PackedVector3Array, colour: Color) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	parent.add_child(node)

func _ready() -> void:
	var widths := {}
	for item in read_data(BASE+"Masterplan_R7_1").items:
		if item.layer == "roads":
			widths[item.id] = item.width
	var profiles: Array = read_data(BASE+"R7_1_Terrain_and_Levels").road_profiles
	var gaps := {}
	for road in read_data("qa/road-path-workflow-status").roads.by_road:
		gaps[road.road] = road.unbuilt_intervals_s_m
	var highlights := PackedVector3Array()
	for road in profiles:
		var rows: Array = road.stations_m_x_z_y
		for i in range(rows.size()-1):
			var a := xz(rows[i])
			var b := xz(rows[i+1])
			for key in cells(PackedVector2Array([a-Vector2.ONE*8,a+Vector2.ONE*8,b-Vector2.ONE*8,b+Vector2.ONE*8])):
				levels.get_or_add(key, []).append([a,b,rows[i][3],rows[i+1][3]])
	for road in profiles:
		var rows: Array = road.stations_m_x_z_y
		var start := vertices.size()
		for i in range(rows.size()-1):
			var a := xz(rows[i])
			var b := xz(rows[i+1])
			var u := section(rows,i,widths[road.id]*0.5)
			var v := section(rows,i+1,widths[road.id]*0.5)
			pave(PackedVector2Array([a-u,a+u,b+v,b-v]), road.id)
			for gap in gaps[road.id]:
				var lo := maxf(rows[i][0],gap[0])
				var hi := minf(rows[i+1][0],gap[1])
				if hi <= lo:
					continue
				var line := []
				for s in [lo,hi]:
					var p := a.lerp(b,inverse_lerp(rows[i][0],rows[i+1][0],s))
					for sign_ in [-1,1]:
						var q: Vector2 = p + (b-a).normalized().orthogonal()*sign_*1.1
						line.append(Vector3(q.x,5,q.y))
				for j in [0,2,1,1,2,3]:
					highlights.append(line[j])
		if vertices.size() > start:
			road_count += 1
	display_mesh(self,vertices,Color("91abbc"))
	add_child(overlay)
	display_mesh(overlay,highlights,Color("ffad4c"))
	for site in read_data("R7.1/R7_2_Traffic_and_Detail_Register").junctions:
		var label := Label3D.new()
		label.text = site.id
		label.position = Vector3(site.point_xz[0],7,site.point_xz[1])
		label.rotation.x = -PI/2
		label.pixel_size = 0.21
		overlay.add_child(label)
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.position = CENTRE + Vector3.UP*500
	camera.rotation.x = -PI/2
	camera.size = maxf(475,640/get_viewport().get_visible_rect().size.aspect())
	camera.current = true
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("101c28")
	var hud := Label.new()
	hud.text = "BREAKWATER  /  CLOSED STUDY     Amber = unbuilt     Tab overlays    Wheel zoom    Drag pan"
	add_child(hud)
	print("Roads=", road_count, " triangles=", vertices.size()/3, " junctions=",overlay.get_child_count()-1)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_focus_next"):
		overlay.visible = not overlay.visible
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			camera.size = clampf(camera.size * (0.8 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.25), 15, 1200)
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		camera.position -= Vector3(event.relative.x,0,event.relative.y)*camera.size/get_viewport().get_visible_rect().size.y
