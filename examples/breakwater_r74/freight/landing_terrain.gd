extends "res://examples/breakwater_r74/terrain/breakwater_terrain.gd"
## Closed B25 terrain-replacement fixture. Never add beside uncut macro terrain.
const CUT := Rect2(-452.5, -5.0, 11.0, 5.0)
const SILL_CUT := Rect2(-449.71, 0.0, 1.42, 0.480)
const FLOOR := 1.159
const TOE := Vector2(-443.0, -1.768421052631579)
const SHELL_SOURCE := "res://examples/breakwater_r74/architecture/data.json"
const CONCRETE := preload("res://art/bd04/phase22/concrete_Diffuse.jpg")
const CONCRETE_NORMAL := preload("res://art/bd04/phase22/concrete_nor_gl.jpg")
var grid: Dictionary
var preflight_ok := false
var patch_faces := PackedVector3Array()

func _ready() -> void:
	var terrain_source := load_json(TERRAIN)
	grid = terrain_source.get("grid", {})
	preflight_ok = preflight(grid, load_json(SHELL_SOURCE), load_json(OVERLAY))
	if not preflight_ok:
		push_error("B25 closed landing preflight mismatch; no terrain cut applied")
		return
	super._ready()
	if not generated:
		return
	_create_landing()

static func preflight(g: Dictionary, shell: Dictionary, overlay: Dictionary) -> bool:
	if not g.has("rows_z_cols_x") or not shell.has("buildings") or not overlay.has("terrain_profile_overrides"):
		return false
	var verified_shell := false
	for row in shell.buildings:
		if row.id == "B25":
			verified_shell = Vector2(row.door[0],row.door[1]) == Vector2(-449,0) and Vector4(row.bounds[0],row.bounds[1],row.bounds[2],row.bounds[3]) == Vector4(-466,0,-432,65) and row.face == "north" and absf(float(row.floor)-FLOOR)<.0001
	var verified_toe := false
	for row in overlay.terrain_profile_overrides:
		if row.id != "ACC-B25":
			continue
		var points: Array = row.stations_m_x_z_y
		for i in range(points.size()-1):
			var a: Array = points[i]
			var b: Array = points[i+1]
			if float(a[1]) > TOE.x or float(b[1]) < TOE.x:
				continue
			var t := inverse_lerp(float(a[1]),float(b[1]),TOE.x)
			verified_toe = absf(lerpf(float(a[2]),float(b[2]),t)-TOE.y)<.002
	if not verified_shell or not verified_toe or int(g.step) != 5:
		return false
	var ds := float(g.step)
	var xs := floori((CUT.position.x - float(g.x_origin))/ds)
	var xe := floori((CUT.end.x - float(g.x_origin))/ds)+1
	var zs := floori((CUT.position.y - float(g.z_origin))/ds)
	var ze := floori((SILL_CUT.end.y - float(g.z_origin))/ds)+1
	if xs < 0 or zs < 0 or xe >= int(g.x_count) or ze >= int(g.z_count):
		return false
	for z in range(zs,ze+1):
		for x in range(xs,xe+1):
			if g.rows_z_cols_x[z][x] == null or not is_finite(float(g.rows_z_cols_x[z][x])):
				return false
	return true

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var retained := polys
	for rect in [CUT,SILL_CUT]:
		if not cell.intersects(rect):
			continue
		var clipped: Array = []
		for poly in retained:
			clipped.append_array(remove_cut(poly, rect))
		retained = clipped
	return retained

func macro(x: float, z: float) -> float:
	var step := float(grid.step)
	var u := (x - float(grid.x_origin)) / step
	var v := (z - float(grid.z_origin)) / step
	var ix := floori(u)
	var iz := floori(v)
	var f := u - ix
	var h := v - iz
	var row: Array = grid.rows_z_cols_x[iz]
	var next: Array = grid.rows_z_cols_x[iz + 1]
	var a := float(row[ix])
	var b := float(row[ix+1])
	var c := float(next[ix])
	var d := float(next[ix+1])
	if f+h <= 1.0:
		return a+(b-a)*f+(c-a)*h
	return d+(c-d)*(1.0-f)+(b-d)*(1.0-h)

func surface_y(x: float, z: float) -> float:
	var base := macro(x,z)
	var along := clampf((x+448.0)/5.0,0.0,1.0)
	var n := lerpf(-2.2,TOE.y-1.0,along)
	var s := lerpf(0.0,TOE.y+1.0,along)
	var centre_y := lerpf(FLOOR,macro(TOE.x,TOE.y),along)
	var nx := smoothstep(-452.5,-450.0,x)
	# The end naturally trends to existing crossfall at the authored route toe.
	var tx := clampf((x+448.0)/5.0,0.0,1.0)
	var target := centre_y+tx*(base-macro(x,lerpf(-1.1,TOE.y,along)))
	var nz := smoothstep(-5.0,n,z) if z < n else 1.0
	# At the west landing, south edge meets the locked B25 facade. Farther
	# down the return, the narrowing south band eases onto macro terrain.
	var sz := 1.0-smoothstep(s,maxf(0.0,s+1.25),z) if z>s and s<-.0001 else 1.0
	var end_weight := 1.0-smoothstep(-443.0,-441.5,x)
	return lerpf(base,target,nx*nz*sz*end_weight)

func _create_landing() -> void:
	var ground := SurfaceTool.new()
	ground.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(44):
		var x0 := CUT.position.x+i*.25
		var x1 := x0+.25
		for j in range(20):
			var z0 := CUT.position.y+j*.25
			var z1 := z0+.25
			# Split using the source-cell diagonal convention.
			var a := Vector3(x0,surface_y(x0,z0),z0)
			var b := Vector3(x1,surface_y(x1,z0),z0)
			var c := Vector3(x0,surface_y(x0,z1),z1)
			var d := Vector3(x1,surface_y(x1,z1),z1)
			for p: Vector3 in [a,b,c,b,d,c]:
				patch_faces.append(p)
				ground.set_uv(Vector2(p.x,p.z))
				ground.add_vertex(p)
	# Continue the platform beneath the locked recessed leaf, not through it.
	var low := SILL_CUT.position
	var end := SILL_CUT.end
	var a := Vector3(low.x,FLOOR,low.y)
	var b := Vector3(end.x,FLOOR,low.y)
	var c := Vector3(low.x,FLOOR,end.y)
	var d := Vector3(end.x,FLOOR,end.y)
	for p: Vector3 in [a,b,c,b,d,c]:
		patch_faces.append(p)
		ground.set_uv(Vector2(p.x,p.z))
		ground.add_vertex(p)
	ground.generate_normals()
	ground.generate_tangents()
	var view := MeshInstance3D.new()
	view.name = "B25ClosedLandingSurface"
	view.mesh = ground.commit()
	var concrete := StandardMaterial3D.new()
	concrete.albedo_texture = CONCRETE
	concrete.albedo_color = Color("#c6c2b9")
	concrete.normal_enabled = true
	concrete.normal_texture = CONCRETE_NORMAL
	concrete.normal_scale = .38
	concrete.uv1_scale = Vector3(.60,.60,.60)
	concrete.roughness = .91
	view.material_override = concrete
	add_child(view)
	var body := StaticBody3D.new()
	body.name = "B25ClosedLandingCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var mesh := ConcavePolygonShape3D.new()
	mesh.set_faces(patch_faces)
	shape.shape = mesh
	body.add_child(shape)
	add_child(body)
