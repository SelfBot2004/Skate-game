extends "res://examples/breakwater_r74/terrain/expanded_terrain_tiein.gd"
## Closed, fixed-pose T34 formation candidate. Only the approved rectangle's
## macro collision is replaced; no live route, road access, or operator approval.
const ContextArt := preload("res://examples/breakwater_r74/h07_art/h07_context.gd")
const StageArt := preload("res://examples/breakwater_r74/h07_art/h07_stage_art.gd")
const PAD := Rect2(-174.5, 257.5, 5.0, 12.0)
const RESERVE := Rect2(-176.0, 256.0, 8.0, 15.0)
const SITE_POSE := Vector3(-171.0,.565,261.5)

@export_node_path("Node3D") var t34_site_path: NodePath
@export var show_h07_yard_finish := true
var site: Node3D
var t34_generated := false

func _ready() -> void:
	site = get_node_or_null(t34_site_path)
	var valid := site != null and site.global_position.distance_to(SITE_POSE) < .0001 and site.global_basis.is_equal_approx(Basis(Vector3.UP, -PI*.5))
	# Invalid site never removes terrain beneath another layout.
	if not valid:
		push_error("T34 QA placement requires exact fixed register transform")
		_withhold_stage()
	# Preflight the replacement before permitting any source raster removal.
	var p := PackedVector3Array()
	var f := PackedVector3Array()
	if site != null:
		var input_grid: Variant = load_json(TERRAIN).get("grid")
		if input_grid is Dictionary and _valid_sampling_grid(input_grid):
			grid = input_grid
			p = _pad_faces()
			f = _transition_faces()
		if p.is_empty() or f.is_empty() or sampler_failed:
			push_error("T34 formation couldn't resolve a dry macro transition; retaining original ground")
			_withhold_stage()
			sampler_failed = false
	super._ready()
	if site == null or not generated or not tie_generated:
		_withhold_stage()
		return
	var pad_mesh := _attach_t34_mesh("T34Pad", p, Color("#888d86"))
	var feather_mesh := _attach_t34_mesh("T34Feather", f, Color("#7f887c"))
	_close_ramp_sides()
	StageArt.dress(site, site.get_node("T34StepUp") as Node3D, pad_mesh, feather_mesh)
	if show_h07_yard_finish:
		ContextArt.dress(site, get_node_or_null("MacroFormation") as MeshInstance3D)
	stats["t34_paved_triangles"] = p.size()/3
	stats["t34_transition_triangles"] = f.size()/3
	t34_generated = true

func _withhold_stage() -> void:
	if site != null:
		site.hide()
		site.process_mode = Node.PROCESS_MODE_DISABLED
	site = null

func _valid_sampling_grid(g: Dictionary) -> bool:
	if not g.has_all(["x_origin", "z_origin", "step", "x_count", "z_count", "rows_z_cols_x"]):
		return false
	for key in ["x_origin", "z_origin", "step", "x_count", "z_count"]:
		if not (g[key] is int or g[key] is float) or not is_finite(float(g[key])):
			return false
	var rows: Variant = g.rows_z_cols_x
	var nx := int(g.x_count)
	var nz := int(g.z_count)
	if nx < 2 or nz < 2 or float(g.step) <= 0.0 or not rows is Array or rows.size() != nz:
		return false
	for row in rows:
		if not row is Array or row.size() != nx:
			return false
		for v in row:
			if v != null and (not (v is int or v is float) or not is_finite(float(v))):
				return false
	return true

func cut_additional(polys: Array, cell: Rect2) -> Array:
	var out := super.cut_additional(polys,cell)
	if site == null or not cell.intersects(RESERVE,true):
		return out
	var clipped: Array = []
	for p in out:
		clipped.append_array(remove_cut(p,RESERVE))
	return clipped

func _pad_faces() -> PackedVector3Array:
	# Use module-space dimensions. No buried duplicate slab beneath ride faces:
	# keep approach, 0.65 m gap and runout, plus the whole west bypass lane.
	var vs := PackedVector3Array()
	var x_cells := [[-4.0,0.0],[0.0,1.15],[1.15,1.8],[1.8,5.5],[5.5,8.0]]
	for i in x_cells.size():
		var l: float = x_cells[i][0]
		var r: float = x_cells[i][1]
		_quad_t34(vs,Vector3(l,0.0,1.5),Vector3(r,0.0,1.5),Vector3(r,0.0,3.5),Vector3(l,0.0,3.5))
		if i not in [1,3]:
			_quad_t34(vs,Vector3(l,0.0,-1.5),Vector3(r,0.0,-1.5),Vector3(r,0.0,1.5),Vector3(l,0.0,1.5))
	return vs

func _transition_faces() -> PackedVector3Array:
	var vs := PackedVector3Array()
	var inner_ring: Array[Vector2] = [PAD.position, Vector2(PAD.end.x,PAD.position.y), PAD.end, Vector2(PAD.position.x,PAD.end.y)]
	var outer_ring: Array[Vector2] = [RESERVE.position,Vector2(RESERVE.end.x,RESERVE.position.y),RESERVE.end,Vector2(RESERVE.position.x,RESERVE.end.y)]
	for i in 4:
		var j := (i+1)%4
		var o := outer_ring[i]
		var q := outer_ring[j]
		var breaks: Array[float] = [0.0, 1.0]
		# Split exactly where the outer edge crosses the source raster grid
		# and its triangle diagonals so each edge span follows one macro plane.
		for axis in [[o.x,q.x,grid.x_origin], [o.y,q.y,grid.z_origin], [o.x+o.y,q.x+q.y,grid.x_origin+grid.z_origin]]:
			var d: float = axis[1]-axis[0]
			if absf(d)<.000001:
				continue
			var spacing: float = grid.step
			for k in range(floori((minf(axis[0],axis[1])-axis[2])/spacing)+1,ceili((maxf(axis[0],axis[1])-axis[2])/spacing)):
				breaks.append((axis[2]+k*spacing-axis[0])/d)
		breaks.sort()
		for k in range(breaks.size()-1):
			var a: float = breaks[k]
			var b: float = breaks[k+1]
			if b-a < .000001:
				continue
			var p0: Vector2 = inner_ring[i].lerp(inner_ring[j],a)
			var p1: Vector2 = inner_ring[i].lerp(inner_ring[j],b)
			var q0 := o.lerp(q,a)
			var q1 := o.lerp(q,b)
			var vi0 := site.to_local(Vector3(p0.x,SITE_POSE.y,p0.y))
			var vi1 := site.to_local(Vector3(p1.x,SITE_POSE.y,p1.y))
			var vo0 := site.to_local(Vector3(q0.x,macro_y(q0),q0.y))
			var vo1 := site.to_local(Vector3(q1.x,macro_y(q1),q1.y))
			_quad_t34(vs,vi0,vi1,vo1,vo0)
	return vs

func _quad_t34(vs: PackedVector3Array,a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	if (c-a).cross(b-a).y > 0.0:
		vs.append_array([a,b,c,a,c,d])
	else:
		vs.append_array([a,c,b,a,d,c])

func _attach_t34_mesh(label: String, vs: PackedVector3Array, tint: Color) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vs:
		s.set_uv(Vector2(v.x,v.z))
		s.add_vertex(v)
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = label
	mi.mesh = s.commit()
	mi.material_override = project_material(tint)
	site.add_child(mi)
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_mask = 0
	mi.add_child(body)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(vs)
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	return mi

func _close_ramp_sides() -> void:
	# Close the existing rendered ramp sides at their actual edges. This is
	# not a barrier across the pad or a new footprint. Gap and ride surfaces
	# remain the original module, including the clear western bypass.
	var step := site.get_node("T34StepUp") as Node3D
	var vs := PackedVector3Array()
	for label in ["T34Launch","T34Landing"]:
		var collision := step.get_node(label).get_child(0) as CollisionShape3D
		var top: PackedVector3Array = (collision.shape as ConcavePolygonShape3D).get_faces()
		for i in range(0,top.size(),3):
			for j in 3:
				var a := top[i+j]
				var b := top[i+((j+1)%3)]
				if absf(a.z-b.z) > .0001 or absf(absf(a.z)-1.5) > .0001 or absf(a.x-b.x) < .0001:
					continue
				var aa := Vector3(a.x,0.0,a.z)
				var bb := Vector3(b.x,0.0,b.z)
				if a.y > .00001:
					vs.append_array([a,b,aa])
				if b.y > .00001:
					vs.append_array([b,bb,aa])
	if vs.is_empty():
		return
	var body := StaticBody3D.new()
	body.name = "T34SideClosures"
	body.collision_mask = 0
	step.add_child(body)
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(vs)
	col.shape = shape
	body.add_child(col)
