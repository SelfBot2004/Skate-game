extends "res://examples/breakwater_r74/terrain/h03_bowl_terrain.gd"
## Exact clipped source grade on the surveyed closed LU02 footprint;
## no second macro owner and no fictitious flattened floor.
const LU02_RECT := Rect2(-465,-14,14,10)
const CONCRETE := preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
const CONCRETE_NORMAL := preload("res://art/bd04/phase22/concrete_nor_gl.jpg")
var lu02_faces := PackedVector3Array()
var lu02_valid := false
var lu02_installed := false

func _ready() -> void:
	lu02_valid = _match_lu02()
	super._ready()
	if not lu02_valid or not generated or lu02_faces.is_empty():
		push_error("Held LU02 footprint unavailable, not installed")
		return
	var area := 0.0
	for i in range(0,lu02_faces.size(),3):
		var a := lu02_faces[i+1]-lu02_faces[i]
		var b := lu02_faces[i+2]-lu02_faces[i]
		area += absf(a.cross(b).y)*.5
	if absf(area-LU02_RECT.size.x*LU02_RECT.size.y) > .001:
		push_error("Native LU02 coverage differs from the surveyed footprint")
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in lu02_faces:
		st.set_uv(Vector2(p.x,p.z))
		st.add_vertex(p)
	st.generate_normals()
	st.generate_tangents()
	var look := MeshInstance3D.new()
	look.name = "LU02FreightPadPaving"
	look.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = CONCRETE
	m.albedo_color = Color("#9a9890")
	m.normal_enabled = true
	m.normal_texture = CONCRETE_NORMAL
	m.normal_scale = .39
	m.roughness = .96
	m.uv1_scale = Vector3(.48,.48,.48)
	look.material_override = m
	add_child(look)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(lu02_faces)
	var c := CollisionShape3D.new()
	c.shape = shape
	var body := StaticBody3D.new()
	body.name = "LU02FreightPadSurface"
	body.collision_mask = 0
	body.add_child(c)
	add_child(body)
	lu02_installed = true
	stats["lu02_native_triangles"] = lu02_faces.size()/3

func _h03_fixture_enabled() -> bool:
	# The earlier standalone freight fixture is unchanged; only the new
	# opt-in whole-district scene chooses the exact inherited bowl shell.
	return false

func _match_lu02() -> bool:
	var r := LU02_RECT
	var rect := PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
	var p := load_json(PLAN)
	var found := false
	for row: Dictionary in p.get("items",[]):
		if row.get("id") != "LU02": continue
		var geo: Dictionary = row.get("geometry",{})
		if geo.get("type") != "MultiPolygon": return false
		for poly: Array in geo.get("coordinates",[]):
			if poly.is_empty(): continue
			var exterior := _to_polygon(poly[0])
			if not Geometry2D.clip_polygons(rect,exterior).is_empty(): continue
			found = true
			for i in range(1,poly.size()):
				if not Geometry2D.intersect_polygons(rect,_to_polygon(poly[i])).is_empty():
					return false
			break
	var g: Dictionary = load_json(TERRAIN).get("grid",{})
	if not found or g.is_empty() or float(g.get("step",0)) <= 0: return false
	var origin := Vector2(g.x_origin,g.z_origin)
	var first := (r.position-origin)/float(g.step)
	var last := (r.end-origin)/float(g.step)
	for j in range(floori(first.y),floori(last.y)+2):
		for i in range(floori(first.x),floori(last.x)+2):
			if j<0 or i<0 or j>=int(g.z_count) or i>=int(g.x_count): return false
			if g.rows_z_cols_x[j][i] == null: return false
	return true

func _to_polygon(coords:Array)->PackedVector2Array:
	var verts := PackedVector2Array()
	for a: Array in coords:
		verts.append(Vector2(a[0],a[1]))
	if verts.size()>1 and verts[0] == verts[-1]: verts.resize(verts.size()-1)
	return verts

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var current := super.cut_additional(polys,cell)
	if not lu02_valid or not cell.intersects(LU02_RECT): return current
	var retained: Array = []
	for poly: Array in current:
		if poly.size()<3: continue
		retained.append_array(remove_cut(poly,LU02_RECT))
		var inside := poly
		for e in [[0,LU02_RECT.position.x,1.0],[0,LU02_RECT.end.x,-1.0],[2,LU02_RECT.position.y,1.0],[2,LU02_RECT.end.y,-1.0]]:
			inside = clip_half(inside,e[0],e[1],e[2])
		for k in range(1,inside.size()-1):
			var a:Vector3=inside[0]
			var b:Vector3=inside[k]
			var c:Vector3=inside[k+1]
			if (b-a).cross(c-a).length_squared() > 1e-8:
				lu02_faces.append_array([a,b,c])
	return retained

func lu02_height_at(at: Vector2) -> float:
	return macro_y(at)
