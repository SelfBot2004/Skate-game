extends "res://examples/breakwater_r74/terrain/expanded_terrain_tiein.gd"
## T12 only: same registered reservation, sculpted into the surveyed formation.
const GardenApron := preload("res://examples/breakwater_r74/garden_art/t12_garden_apron.gd")
@export var show_t12_garden_apron := true
const REGISTER_BOUNDS := Rect2(-257.328, 16.172, 3.0, 10.0)
const SHAPE_BOUNDS := Rect2(-257.328, 19.172, 3.0, 4.0)
const Height := 0.45
const Concrete := preload("res://art/bd04/practice/concrete_albedo.webp")
const Finish := preload("res://examples/breakwater_r74/terrain/t12_finish.gdshader")
var berm_faces := PackedVector3Array()
var cut_berm := false

func _ready() -> void:
	var profile := load_json(TERRAIN)
	grid = profile.get("grid", {})
	if _matches_register(load_json(OVERLAY)) and _sampling_grid_ready(grid):
		_build_replacement()
	cut_berm = not berm_faces.is_empty() and not sampler_failed
	sampler_failed = false
	super._ready()
	if not cut_berm or not generated or not tie_generated:
		return
	var mesh := SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in berm_faces:
		mesh.set_uv(Vector2(p.x,p.z) * 0.45)
		mesh.add_vertex(p)
	mesh.index()
	mesh.generate_normals()
	var top := MeshInstance3D.new()
	top.name = "BermPaving"
	top.mesh = mesh.commit()
	var mat := ShaderMaterial.new()
	mat.shader = Finish
	mat.set_shader_parameter("scan_albedo", Concrete)
	top.material_override = mat
	add_child(top)
	var body := StaticBody3D.new()
	body.name = "GardenBermCollision"
	body.collision_mask = 0
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(berm_faces)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)
	if show_t12_garden_apron:
		GardenApron.dress(get_node_or_null("MacroFormation") as MeshInstance3D)
	stats["t12_triangles"] = berm_faces.size()/3

static func _matches_register(o: Dictionary) -> bool:
	for row: Dictionary in o.get("ground_stunt_assembly_register",[]):
		if row.id != "T12":
			continue
		var p := PackedVector2Array()
		for sample: Array in row.envelope_polygon_xz:
			p.append(Vector2(sample[0],sample[1]))
		if p.size() != 5:
			return false
		var actual := Rect2(p[0],Vector2.ZERO)
		for at in p:
			actual = actual.expand(at)
		return actual.is_equal_approx(REGISTER_BOUNDS) and absf(float(row.height_m)-Height) < 0.0001
	return false

static func _sampling_grid_ready(g: Dictionary) -> bool:
	if not g.has_all(["x_origin","z_origin","x_count","z_count","step","rows_z_cols_x"]):
		return false
	if not g.rows_z_cols_x is Array or float(g.step) <= 0.0:
		return false
	var origin := Vector2(g.x_origin,g.z_origin)
	var first := (REGISTER_BOUNDS.position-origin)/float(g.step)
	var last := (REGISTER_BOUNDS.end-origin)/float(g.step)
	for j in range(floori(first.y),floori(last.y)+2):
		if j < 0 or j >= g.rows_z_cols_x.size() or not g.rows_z_cols_x[j] is Array:
			return false
		for i in range(floori(first.x),floori(last.x)+2):
			if i < 0 or i >= g.rows_z_cols_x[j].size():
				return false
			var height_sample: Variant = g.rows_z_cols_x[j][i]
			if not (height_sample is float or height_sample is int) or not is_finite(float(height_sample)):
				return false
	return true

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var e01 := super.cut_additional(polys,cell)
	if not cut_berm or not cell.intersects(REGISTER_BOUNDS, true):
		return e01
	var result: Array = []
	for poly in e01:
		result.append_array(remove_cut(poly,REGISTER_BOUNDS))
	return result

static func raise_at(p: Vector2) -> float:
	var t := clampf((p.y-SHAPE_BOUNDS.position.y)/SHAPE_BOUNDS.size.y,0.0,1.0)
	var across := absf(p.x-SHAPE_BOUNDS.get_center().x)
	# Flat board-width crown, eased out into the shoulder without curb.
	var crown := 1.0-smoothstep(.61,1.5,across)
	var pulse := sin(PI*t)
	return Height*crown*pulse*pulse

func design_y(at: Vector2) -> float:
	var c := REGISTER_BOUNDS.get_center()
	var along := 1.0-smoothstep(2.0,5.0,absf(at.y-c.y))
	var across := 1.0-smoothstep(.62,1.5,absf(at.x-c.x))
	var base := lerpf(macro_y(at),macro_y(c),along*across)
	return base+raise_at(at)

func _vertex(at: Vector2) -> Vector3:
	return Vector3(at.x,design_y(at),at.y)

func _build_replacement() -> void:
	var x := PackedFloat32Array()
	var z := PackedFloat32Array()
	# Include both rise endpoints and the measured centre exactly.
	for i in 49:
		x.append(lerpf(REGISTER_BOUNDS.position.x,REGISTER_BOUNDS.end.x,float(i)/48.0))
	for i in 101:
		z.append(lerpf(REGISTER_BOUNDS.position.y,REGISTER_BOUNDS.end.y,float(i)/100.0))
	for i in range(x.size()-1):
		for j in range(z.size()-1):
			var a := _vertex(Vector2(x[i],z[j]))
			var b := _vertex(Vector2(x[i+1],z[j]))
			var c := _vertex(Vector2(x[i],z[j+1]))
			var d := _vertex(Vector2(x[i+1],z[j+1]))
			berm_faces.append_array([a,b,c,b,d,c])
