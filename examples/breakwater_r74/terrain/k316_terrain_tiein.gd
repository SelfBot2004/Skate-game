extends "res://examples/breakwater_r74/terrain/h07_terrain_tiein.gd"
const YardFinish := preload("res://examples/breakwater_r74/service_art/k316_service_apron.gd")
@export var show_k316_service_apron := true
## Opt-in stretch follows exact straight alignment; retain the original QA and live scenes.
@export var extend_k316_north_qa := false
## Native QA may use the existing real capsule contact sweep on this exact shallow body.
@export var k316_continuity_opt_in := false
## Closed K3-16 west-bank construction: exact approved route envelope
## candidate but no excavation entry, public access, or finish-level approval.
const PATH := Rect2(-231.75, 180.0, 3.5, 37.5)
const K316_CUT := Rect2(-233.0, 178.75, 7.0, 40.0)
const SPUR_Z := 216.0
const SPUR_W := 3.0
const CLIFF_X := -226.0
const NORTH_JOIN_Z := 180.0
const NORTH_END_Z := 168.0

@export_node_path("Node3D") var k316_path: NodePath
var k316_site: Node3D
var k316_generated := false
var _k316_cut_ok := false
var _path_faces := PackedVector3Array()
var _walk_faces := PackedVector3Array()
var _verge_faces := PackedVector3Array()
var _south_y := 0.0
var _north_y := 0.0
var _spur_y := 0.0
var _tip_y := 0.0
var paved_bounds := PATH
var cut_bounds := K316_CUT
const K316_STATUS := "CLOSED_QA"

func _ready() -> void:
	k316_site = get_node_or_null(k316_path)
	if extend_k316_north_qa:
		var added := NORTH_JOIN_Z - NORTH_END_Z
		paved_bounds.position.y -= added
		paved_bounds.size.y += added
		cut_bounds.position.y -= added
		cut_bounds.size.y += added
	var inputs := load_json(TERRAIN)
	var sketch := load_json(OVERLAY)
	if k316_site != null and k316_site.global_position.is_equal_approx(Vector3(-230,0,180)) and k316_site.global_basis.is_equal_approx(Basis.IDENTITY) and inputs.get("grid") is Dictionary and _valid_sampling_grid(inputs.grid):
		grid = inputs.grid
		var path_src: Dictionary = {}
		var spur_src: Dictionary = {}
		for row in inputs.get("walking_and_skate_profiles", []):
			if row.id == "K3-16": path_src = row
		for row in sketch.get("terrain_profile_overrides", []):
			if row.id == "HA-H03-2": spur_src = row
		if not path_src.is_empty() and not spur_src.is_empty():
			_south_y = _station_level(path_src.stations_m_x_z_y, PATH.position.y)
			_north_y = _station_level(path_src.stations_m_x_z_y, PATH.end.y)
			_tip_y = _station_level(path_src.stations_m_x_z_y, paved_bounds.position.y)
			var terminal: Array = spur_src.stations_m_x_z_y[0]
			_spur_y = float(terminal[3])
			if is_finite(_south_y) and is_finite(_north_y) and is_finite(_tip_y) and Vector2(terminal[1],terminal[2]).is_equal_approx(Vector2(CLIFF_X,SPUR_Z)):
				_build_surface_input()
				_k316_cut_ok = not sampler_failed and not (_path_faces.is_empty() or _walk_faces.is_empty() or _verge_faces.is_empty())
	sampler_failed = false
	super._ready()
	if not (_k316_cut_ok and generated and tie_generated):
		push_error("K3-16 closed QA surfaces disabled; original formation retained")
		return
	_attach_k316("K316Path",_path_faces,Color("#777f81"))
	_attach_k316("K316Approach",_walk_faces,Color("#8b8d85"))
	_attach_k316("K316Feather",_verge_faces,Color("#7b8b80"))
	_install_closure()
	if show_k316_service_apron:
		YardFinish.dress(get_node_or_null("MacroFormation") as MeshInstance3D)
	stats["k316_paved_triangles"] = _path_faces.size()/3
	stats["k316_length_m"] = paved_bounds.size.y
	stats["k316_join_z"] = NORTH_JOIN_Z if extend_k316_north_qa else null
	stats["k316_approach_triangles"] = _walk_faces.size()/3
	stats["k316_feather_triangles"] = _verge_faces.size()/3
	k316_generated = true

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if not _k316_cut_ok or not cell.intersects(cut_bounds,true):
		return out
	var clipped: Array = []
	for poly in out:
		clipped.append_array(remove_cut(poly,cut_bounds))
	return clipped

func _station_level(rows: Array,z: float) -> float:
	for i in range(1,rows.size()):
		var a: Array = rows[i-1]
		var b: Array = rows[i]
		if float(a[2]) >= z and float(b[2]) <= z:
			return lerpf(float(a[3]),float(b[3]),inverse_lerp(float(a[2]),float(b[2]),z))
	return NAN

func path_y(x:float,z:float) -> float:
	# 1.5% westward crossfall from plan. Inner straight follows smoothed
	# plane between quoted profile endpoints; dense route gate verifies fidelity.
	if extend_k316_north_qa and z < NORTH_JOIN_Z:
		return lerpf(_tip_y,_south_y,inverse_lerp(NORTH_END_Z,NORTH_JOIN_Z,z)) + (x+230.0)*.015
	return lerpf(_south_y,_north_y,inverse_lerp(PATH.position.y,PATH.end.y,z)) + (x+230.0)*.015

func _edge_y(z:float) -> float:
	if z >= SPUR_Z-SPUR_W*.5 and z <= SPUR_Z+SPUR_W*.5:
		var taper := 1.0 - smoothstep(0.0,.6,absf(z-SPUR_Z))
		var ordinary := macro_y(Vector2(CLIFF_X,z))
		return lerpf(ordinary,_spur_y,taper)
	return macro_y(Vector2(CLIFF_X,z))

func _build_surface_input() -> void:
	var x0 := PATH.position.x
	var x1 := PATH.end.x
	var z0 := paved_bounds.position.y
	var z1 := PATH.end.y
	var w := cut_bounds.position.x
	var zo0 := cut_bounds.position.y
	var zo1 := cut_bounds.end.y
	var main_start := z0
	if extend_k316_north_qa:
		main_start = NORTH_JOIN_Z
		_add_paved_bank(x0,x1,z0,main_start)
	_add_paved_bank(x0,x1,main_start,z1)
	for x: float in [w,CLIFF_X]:
		var inner_x := x0 if x == w else x1
		var bounds := _split_axis(z0,z1,x,false)
		if extend_k316_north_qa:
			bounds.append(NORTH_JOIN_Z)
			bounds.sort()
		if x == CLIFF_X:
			for z in [SPUR_Z-1.5,SPUR_Z-.6,SPUR_Z,SPUR_Z+.6,SPUR_Z+1.5]: bounds.append(z)
			bounds.sort()
		for i in range(bounds.size()-1):
			var a: float = bounds[i]
			var b: float = bounds[i+1]
			if b-a < .0001: continue
			var y0 := macro_y(Vector2(x,a)) if x == w else _edge_y(a)
			var y1 := macro_y(Vector2(x,b)) if x == w else _edge_y(b)
			var in_spur: bool = x == CLIFF_X and absf((a+b)*.5-SPUR_Z) < SPUR_W*.5
			var dst := _walk_faces if in_spur else _verge_faces
			_add(dst,Vector3(inner_x,path_y(inner_x,a),a),Vector3(inner_x,path_y(inner_x,b),b),Vector3(x,y1,b),Vector3(x,y0,a))
	for pair in [[z0,zo0],[z1,zo1]]:
		var zi: float = pair[0]
		var zo: float = pair[1]
		var bounds := _split_axis(w,CLIFF_X,zo,true)
		bounds.append_array([x0,x1])
		bounds.sort()
		for i in range(bounds.size()-1):
			var a: float = bounds[i]
			var b: float = bounds[i+1]
			if b-a < .0001: continue
			_add(_verge_faces,Vector3(a,_cap_y(a,zi),zi),Vector3(b,_cap_y(b,zi),zi),Vector3(b,macro_y(Vector2(b,zo)),zo),Vector3(a,macro_y(Vector2(a,zo)),zo))

func _add_paved_bank(x0:float,x1:float,z0:float,z1:float) -> void:
	_add(_path_faces,Vector3(x0,path_y(x0,z0),z0),Vector3(x0,path_y(x0,z1),z1),Vector3(x1,path_y(x1,z1),z1),Vector3(x1,path_y(x1,z0),z0))

func _cap_y(x:float,z:float) -> float:
	if x < PATH.position.x:
		var w := cut_bounds.position.x
		return lerpf(macro_y(Vector2(w,z)),path_y(PATH.position.x,z),inverse_lerp(w,PATH.position.x,x))
	if x > PATH.end.x:
		return lerpf(path_y(PATH.end.x,z),_edge_y(z),inverse_lerp(PATH.end.x,CLIFF_X,x))
	return path_y(x,z)

func _split_axis(start:float,end:float,fixed:float,x_axis:bool) -> Array[float]:
	var out: Array[float] = [start,end]
	var g0: float = grid.x_origin if x_axis else grid.z_origin
	var diag: float = grid.x_origin+grid.z_origin-fixed
	var step: float = grid.step
	for origin in [g0,diag]:
		for i in range(floori((start-origin)/step)+1,ceili((end-origin)/step)):
			out.append(origin+i*step)
	out.sort()
	return out

func _add(dst:PackedVector3Array,a:Vector3,b:Vector3,c:Vector3,d:Vector3) -> void:
	if (c-a).cross(b-a).y > 0.0: dst.append_array([a,b,c,a,c,d])
	else: dst.append_array([a,c,b,a,d,c])

func _attach_k316(label:String,vs:PackedVector3Array,color:Color) -> void:
	var local := PackedVector3Array()
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in vs:
		var v := k316_site.to_local(p)
		local.append(v)
		s.set_uv(Vector2(v.x,v.z))
		s.add_vertex(v)
	s.generate_normals()
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = s.commit()
	view.material_override = project_material(color)
	k316_site.add_child(view)
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_mask = 0
	view.add_child(body)
	if extend_k316_north_qa and k316_continuity_opt_in and label == "K316Path":
		body.add_to_group(&"k316_north_rolling_contact_qa")
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(local)
	col.shape = shape
	body.add_child(col)

func _install_closure() -> void:
	# Visible closed guard on the cut edge, wholly outside shared through width.
	# Length matches the selected QA pavement plus tapers, not the full pit.
	var guard := StaticBody3D.new()
	guard.name = "BowlClosure"
	guard.collision_mask = 0
	k316_site.add_child(guard)
	var depth := cut_bounds.size.y
	guard.position = k316_site.to_local(Vector3(-226.22,1.290,cut_bounds.get_center().y))
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(.12,1.12,depth)
	cs.shape = box
	guard.add_child(cs)
	_guard_part(guard,Vector3(0,-.02,0),Vector3(.12,1.04,depth),"#4a5b61")
	_guard_part(guard,Vector3(0,.48,0),Vector3(.11,.12,depth),"#d2b25d")
	_guard_part(guard,Vector3(0,-.32,0),Vector3(.10,.12,depth),"#38464a")
	for i in range(int(depth*.5)+1):
		_guard_part(guard,Vector3(0,-.035,-depth*.5+i*2.0),Vector3(.12,1.04,.09),"#536067")

func _guard_part(parent:Node3D,pos:Vector3,size:Vector3,col:String) -> void:
	var display := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	display.mesh = box
	display.position = pos
	display.material_override = project_material(Color(col))
	parent.add_child(display)
