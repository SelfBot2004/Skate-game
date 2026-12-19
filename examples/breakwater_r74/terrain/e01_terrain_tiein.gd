extends "res://examples/breakwater_r74/terrain/breakwater_terrain.gd"
## Exact road-aligned cut, with standalone visual/physical feather around the whole paved footprint.
@export var road_path: NodePath
@export_range(0.5, 8.0, 0.1) var feather_m := 2.0
var road: Node3D
var frame_origin: Vector2
var tangent: Vector2
var lateral: Vector2
var a: float
var b: float
var width_half: float
var cut_aabb: Rect2
var grid: Dictionary
var feather_faces := PackedVector3Array()
var tie_generated := false
var bad_height := false

func _ready() -> void:
	road = get_node_or_null(road_path)
	if road == null or road.schedule.is_empty():
		push_error("Tie-in needs the prebuilt E01-PC02 street sibling; not enabling any ground.")
		return
	if not road.transform.is_equal_approx(transform):
		push_error("Road and terrain must share their local transform.")
		road.process_mode = Node.PROCESS_MODE_DISABLED
		return
	if absf(road.tangent.dot(road.lateral)) > 0.00001 or absf(road.tangent.length()-1.0) > 0.00001 or absf(road.lateral.length()-1.0) > 0.00001:
		push_error("Street schedule has a non-orthonormal local frame.")
		return
	grid = load_json(TERRAIN).grid
	frame_origin = road.origin_xz
	tangent = road.tangent
	lateral = road.lateral
	a = road.stations[0]
	b = road.stations[-1]
	width_half = road.outside
	var start := Vector2(a-feather_m,-width_half-feather_m)
	var end := Vector2(b+feather_m,width_half+feather_m)
	var p := point(start.x, start.y)
	cut_aabb = Rect2(p, Vector2.ZERO).expand(point(start.x,end.y)).expand(point(end.x,start.y)).expand(point(end.x,end.y))
	make_feather()
	if bad_height or feather_faces.is_empty():
		push_error("Feather crosses unknown raster area; withholding macro terrain in this fixture.")
		return
	super._ready()
	if not generated:
		return
	attach_feather()
	tie_generated = true

func point(s: float, u: float) -> Vector2:
	return frame_origin + tangent * (s-float(road.schedule.origin_chainage)) + lateral * u

func distance_to(v: Vector3, axis: int, level: float) -> float:
	var d := Vector2(v.x,v.z)-frame_origin
	return ((d.dot(tangent) + float(road.schedule.origin_chainage)) if axis == 0 else d.dot(lateral)) - level

func half_plane(poly: Array, axis: int, level: float, side: float) -> Array:
	if poly.is_empty():
		return []
	var out: Array = []
	var prev: Vector3 = poly[-1]
	for cur: Vector3 in poly:
		var dp := distance_to(prev, axis, level) * side
		var dc := distance_to(cur, axis, level) * side
		if (dc >= 0) != (dp >= 0):
			out.append(prev.lerp(cur,dp/(dp-dc)))
		if dc >= 0:
			out.append(cur)
		prev = cur
	return out

func cut_additional(polys: Array, cell: Rect2) -> Array:
	if not cell.intersects(cut_aabb, true):
		return polys
	var out: Array = []
	for poly in polys:
		var pending: Array = poly
		for edge in [[0,a-feather_m,1.0],[0,b+feather_m,-1.0],[1,-width_half-feather_m,1.0],[1,width_half+feather_m,-1.0]]:
			out.append(half_plane(pending,edge[0],edge[1],-edge[2]))
			pending = half_plane(pending,edge[0],edge[1],edge[2])
	return out

func macro_y(p: Vector2) -> float:
	var lattice := (p-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)
	var ix := floori(lattice.x)
	var iz := floori(lattice.y)
	var x := lattice.x-ix
	var z := lattice.y-iz
	var rows: Array = grid.rows_z_cols_x
	if ix < 0 or iz < 0 or ix+1 >= int(grid.x_count) or iz+1 >= int(grid.z_count):
		bad_height = true
		return 0.0
	var v0 = rows[iz][ix]
	var v1 = rows[iz][ix+1]
	var v2 = rows[iz+1][ix]
	var v3 = rows[iz+1][ix+1]
	if null in [v0,v1,v2,v3]:
		bad_height = true
		return 0.0
	return (v0+(v1-v0)*x+(v2-v0)*z) if x+z <= 1.0 else (v3+(v2-v3)*(1.0-x)+(v1-v3)*(1.0-z))

func split_params(low: Vector2, high: Vector2) -> Array[float]:
	# For this fully sampled patch, macro grid edges are X, Z or X+Z aligned.
	var splits: Array[float] = [0.0,1.0]
	for r in [[low.x,high.x,grid.x_origin],[low.y,high.y,grid.z_origin],
		[low.x+low.y,high.x+high.y,grid.x_origin+grid.z_origin]]:
		var delta: float = r[1]-r[0]
		if absf(delta) < 0.000001:
			continue
		var step := float(grid.step)
		var first := floori((minf(r[0],r[1])-r[2])/step)+1
		var last := ceili((maxf(r[0],r[1])-r[2])/step)
		for i in range(first,last):
			var t: float = (r[2]+step*i-r[0])/delta
			if t > 0.000001 and t < 0.999999:
				splits.append(t)
	splits.sort()
	return splits

func make_feather() -> void:
	# Four disjoint trapezoids (joined along shared miter rays).
	for side in [-1.0,1.0]:
		var u: float = side*width_half
		var out_u: float = side*(width_half+feather_m)
		var inner: Array[Vector3] = []
		var outer: Array[Vector2] = []
		for s: float in road.stations:
			inner.append(road.sample_position(s,u,road.verge_height(s,u)))
			outer.append(point(lerpf(a-feather_m,b+feather_m,inverse_lerp(a,b,s)),out_u))
		splice_edge(inner,outer)
	for side in [-1.0,1.0]:
		var s := a if side < 0 else b
		var out_s: float = s + side*feather_m
		var inner: Array[Vector3] = []
		var outer: Array[Vector2] = []
		# Duplicated +/- road edge entries preserve the road's vertical kerb in the cap.
		var stations: Array = []
		for i in range(10,-1,-1):
			stations.append([-lerpf(road.half_width+road.kerb_width,width_half,float(i)/10.0),true])
		stations.append_array([[-road.half_width,true],[-road.half_width,false],[-road.CROWN_FLAT_HALF,false],
			[road.CROWN_FLAT_HALF,false],[road.half_width,false],[road.half_width,true]])
		for i in range(11):
			stations.append([lerpf(road.half_width+road.kerb_width,width_half,float(i)/10.0),true])
		for item in stations:
			var u: float = item[0]
			var y: float = road.verge_height(s,u) if item[1] else road.road_height(s,u)
			inner.append(road.sample_position(s,u,y))
			outer.append(point(out_s,u*(1.0+feather_m/width_half)))
		splice_edge(inner,outer)

func splice_edge(inner: Array[Vector3], outer: Array[Vector2]) -> void:
	for j in range(inner.size()-1):
		var ts := split_params(outer[j],outer[j+1])
		for i in range(ts.size()-1):
			var t0 := ts[i]
			var t1 := ts[i+1]
			var v0 := inner[j].lerp(inner[j+1],t0)
			var v1 := inner[j].lerp(inner[j+1],t1)
			var p0 := outer[j].lerp(outer[j+1],t0)
			var p1 := outer[j].lerp(outer[j+1],t1)
			var w0 := Vector3(p0.x,macro_y(p0),p0.y)
			var w1 := Vector3(p1.x,macro_y(p1),p1.y)
			tri(v0,v1,w1)
			tri(v0,w1,w0)

func tri(v0: Vector3, v1: Vector3, v2: Vector3) -> void:
	var n := (v2-v0).cross(v1-v0)
	if n.length_squared() < 0.0000000001:
		return
	feather_faces.append(v0)
	feather_faces.append(v1 if n.y >= 0 else v2)
	feather_faces.append(v2 if n.y >= 0 else v1)

func attach_feather() -> void:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = feather_faces
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var visual := MeshInstance3D.new()
	visual.name = "E01VergeFeather"
	visual.mesh = mesh
	var mat := project_material(Color("#738375"))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = mat
	add_child(visual)
	var collider := StaticBody3D.new()
	collider.name = "E01VergeFeatherCollision"
	var slot := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(feather_faces)
	slot.shape = shape
	collider.add_child(slot)
	add_child(collider)
	stats["street_tiein_triangles"] = feather_faces.size()/3
	stats["street_tiein_width_m"] = feather_m
