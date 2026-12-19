extends "res://examples/breakwater_r74/terrain/breakwater_terrain.gd"
## Held Y04 closed workshop apron, original triangles clipped once and reused.
const ROOM := Rect2(-134.0, 211.0, 45.0, 42.0)
const CONCRETE = preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
const CONCRETE_N = preload("res://art/bd04/phase22/concrete_nor_gl.jpg")
var yard := PackedVector3Array()
var grid: Dictionary
var survey_ok := false

func _ready() -> void:
	if not prepare_workshop():
		push_error("Y04 held fixture preflight does not match source; no cut")
		return
	super._ready()
	if generated and not yard.is_empty():
		build_workshop()

## Detached use by the combined QA terrain performs the same validation,
## then clips only when that scene's single macro builder asks it to.
func prepare_workshop() -> bool:
	survey_ok = false
	var p := load_json(PLAN)
	var direct := false
	for row: Dictionary in p.get("items",[]):
		if row.id == "Y04":
			direct = from_bounds(row.bounds) == ROOM
	var correction := load_json("res://docs/breakwater-docks/R7.1/R7_3_Whole_Map_Corrections.json")
	for row: Dictionary in correction.get("vehicle_apron_connectors",[]):
		if row.id == "VA-Y04" and row.road == "N04" and float(row.width) == 6.0:
			var anchor: Array = row.points.back()
			survey_ok = direct and Vector2(anchor[0],anchor[1]) == Vector2(-89,215)
	grid = load_json(TERRAIN).get("grid",{})
	return survey_ok and not grid.is_empty()

func build_workshop() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p0 in yard:
		st.set_uv(Vector2(p0.x,p0.z))
		st.add_vertex(p0)
	st.generate_normals()
	st.generate_tangents()
	var view := MeshInstance3D.new()
	view.name = "WorkshopApronPaving"
	view.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = CONCRETE
	mat.normal_enabled = true
	mat.normal_texture = CONCRETE_N
	mat.normal_scale = .36
	mat.albedo_color = Color("#b4afa7")
	mat.roughness = .95
	mat.uv1_scale = Vector3(.56,.56,.56)
	view.material_override = mat
	add_child(view)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(yard)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.name = "WorkshopApronSurface"
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(cs)
	add_child(body)

func cut_additional(polys: Array, cell: Rect2) -> Array:
	if not cell.intersects(ROOM):
		return polys
	var retained: Array = []
	for poly in polys:
		retained.append_array(remove_cut(poly,ROOM))
		var inside: Array = poly
		for edge in [[0,ROOM.position.x,1.0],[0,ROOM.end.x,-1.0],[2,ROOM.position.y,1.0],[2,ROOM.end.y,-1.0]]:
			inside = clip_half(inside,edge[0],edge[1],edge[2])
		for j in range(1,inside.size()-1):
			var a: Vector3 = inside[0]
			var b: Vector3 = inside[j]
			var c: Vector3 = inside[j+1]
			if (b-a).cross(c-a).length_squared() > .00000001:
				yard.append(a)
				yard.append(b)
				yard.append(c)
	return retained

func macro(x: float,z: float) -> float:
	var step := float(grid.step)
	var u := (x - float(grid.x_origin))/step
	var v := (z - float(grid.z_origin))/step
	var ix := floori(u)
	var iz := floori(v)
	var f := u-ix
	var h := v-iz
	var row: Array = grid.rows_z_cols_x[iz]
	var next: Array = grid.rows_z_cols_x[iz+1]
	var a := float(row[ix])
	var b := float(row[ix+1])
	var c := float(next[ix])
	var d := float(next[ix+1])
	if f+h<=1.0:
		return a+(b-a)*f+(c-a)*h
	return d+(c-d)*(1.0-f)+(b-d)*(1.0-h)
