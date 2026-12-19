extends Node3D
## R7.4-aware held blockout. Instantiate at the same root as the R7 coordinate world.
## R7 coordinates are local to this node. Do not put a second collider over the road.
@export_flags_3d_physics var surface_collision_layer: int = 1
@export var show_candidate_centre_paint: bool = false
@export var schedule_file: String = "e01_pc02.json"

var schedule: Dictionary
var origin_xz: Vector2
var tangent: Vector2
var lateral: Vector2
var stations: PackedFloat32Array
var half_width: float
var kerb_width: float
var outside: float
var upstand: float
var drop_run: float
var crossing_s: float
var crossing_skew: float
var flush_half: float
var total_collision_triangles: int = 0
const E01Visual := preload("res://examples/breakwater_r74/streets/e01_visual_materials.gd")
const CROWN_FLAT_HALF := 0.016 # 32mm crown rounding avoids edge-on ray holes.

func _ready() -> void:
	var base_path: String = get_script().resource_path.get_base_dir()
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(base_path.path_join(schedule_file)))
	assert(source is Dictionary, "E01 PC02 schedule missing or invalid")
	schedule = source
	origin_xz = _as_xz(schedule.origin_xz)
	tangent = _as_xz(schedule.tangent_xz)
	lateral = _as_xz(schedule.normal_xz)
	half_width = float(schedule.road_width) / 2.0
	kerb_width = float(schedule.kerb_width)
	outside = half_width + kerb_width + float(schedule.footway_width)
	upstand = float(schedule.upstand)
	drop_run = float(schedule.provisional_drop_run)
	crossing_s = float(schedule.crossing_chainage)
	crossing_skew = float(schedule.crossing_skew_ds_du)
	flush_half = float(schedule.crossing_opening_chainage_width) / 2.0
	set_meta("construction_status", schedule.status)
	_build_corridor()
	if schedule.has("row_connector"):
		_add_south_connector()

func _as_xz(coords: Array) -> Vector2:
	return Vector2(float(coords[0]), float(coords[1]))

func profile_y(s: float) -> float:
	return _interpolate_y(schedule.road_profile_stations,s)

func _interpolate_y(levels: Array,s: float) -> float:
	for i in range(1, levels.size()):
		var a: Array = levels[i - 1]
		var b: Array = levels[i]
		if s <= float(b[0]):
			return lerpf(float(a[3]), float(b[3]), clampf(inverse_lerp(float(a[0]), float(b[0]), s), 0.0, 1.0))
	return float(levels[-1][3])

func crossing_chainage_at_offset(u: float) -> float:
	return crossing_s + u * crossing_skew

func kerb_rise(s: float, u: float) -> float:
	var d: float = absf(s - crossing_chainage_at_offset(u))
	return upstand * smoothstep(flush_half, flush_half + drop_run, d)

func road_height(s: float, u: float) -> float:
	return profile_y(s) - maxf(0.0,absf(u)-CROWN_FLAT_HALF)*half_width/(half_width-CROWN_FLAT_HALF)*float(schedule.road_crossfall)

func verge_height(s: float, u: float) -> float:
	var a: float = absf(u)
	return road_height(s, half_width) + kerb_rise(s, u) + maxf(0.0, a - half_width - kerb_width) * float(schedule.provisional_footway_crossfall)

func sample_position(s: float, u: float, y: float) -> Vector3:
	var xz: Vector2 = origin_xz + tangent * (s - float(schedule.origin_chainage)) + lateral * u
	if schedule.has("road_chainage_x_z"):
		var alignment: Array = schedule.road_chainage_x_z
		for i in range(1,alignment.size()):
			if s <= float(alignment[i][0]) or i == alignment.size()-1:
				var a: Vector2 = _station_xz(alignment[i-1])
				var b: Vector2 = _station_xz(alignment[i])
				var norm: Vector2 = _normal(a,b)
				var travelled: float = s - float(alignment[i-1][0])
				var left: float = float(alignment[i][0]) - s
				var offset: Vector2 = norm
				# Keep the proven s19–40 footprint exact. Miter offsets only fan
				# near the next centreline control, not along the whole segment.
				if travelled < 1.0 and i > 1:
					offset = offset.lerp(_miter(alignment,i-1), 1.0-smoothstep(0.0,1.0,travelled))
				if left < 1.0 and i < alignment.size()-1:
					offset = offset.lerp(_miter(alignment,i),1.0-smoothstep(0.0,1.0,left))
				xz = a.lerp(b,inverse_lerp(float(alignment[i-1][0]),float(alignment[i][0]),s)) + offset*u
				break
	return Vector3(xz.x, y, xz.y)

func _station_xz(a: Array) -> Vector2:
	return Vector2(float(a[1]),float(a[2]))

func _normal(a: Vector2,b: Vector2) -> Vector2:
	var dir: Vector2 = (b-a).normalized()
	return Vector2(-dir.y,dir.x)

func _miter(points: Array,i: int) -> Vector2:
	var m: Vector2 = _normal(_station_xz(points[maxi(i-1,0)]),_station_xz(points[i])) if i>0 else _normal(_station_xz(points[0]),_station_xz(points[1]))
	if i+1==points.size() or i==0:
		return m
	var n: Vector2 = _normal(_station_xz(points[i]),_station_xz(points[i+1]))
	var d: Vector2 = (m+n).normalized()
	return d/maxf(0.72,d.dot(m))

func _path_position(points: Array, s: float, u: float) -> Vector2:
	for i in range(1,points.size()):
		if s <= float(points[i][0]) or i == points.size()-1:
			var ratio: float = inverse_lerp(float(points[i-1][0]),float(points[i][0]),s)
			return _station_xz(points[i-1]).lerp(_station_xz(points[i]),ratio)+u*_miter(points,i-1).lerp(_miter(points,i),ratio)
	return Vector2.ZERO

func _grid_chainages() -> PackedFloat32Array:
	var start: float = float(schedule.chainage_range[0])
	var end: float = float(schedule.chainage_range[1])
	var values: Array[float] = [start, end]
	for i in range(1, ceili((end - start) / 0.20)):
		values.append(start + i * 0.20)
	for row in schedule.road_profile_stations:
		var s: float = float(row[0])
		if s > start and s < end:
			values.append(s)
	for u in [-outside, -half_width - kerb_width, -half_width, half_width, half_width + kerb_width, outside]:
		for w in [-flush_half - drop_run, -flush_half, flush_half, flush_half + drop_run]:
			values.append(crossing_chainage_at_offset(u) + w)
	if schedule.has("road_chainage_x_z"):
		values.append(float(schedule.splice_checkpoint_m))
		for row in schedule.road_chainage_x_z:
			for offset in [-1.0,0.0,1.0]:
				var a: float = float(row[0])+offset
				if a > start and a < end:
					values.append(a)
	values.sort()
	var unique := PackedFloat32Array()
	for x in values:
		if unique.is_empty() or x - unique[-1] > 0.0001:
			unique.append(x)
	return unique

func _surface() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 0.0000000001:
		return
	n = n.normalized()
	for v in [a, b, c]:
		st.set_uv(Vector2(v.x, v.z))
		st.set_normal(n)
		st.add_vertex(v)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(st, a, b, c)
	_tri(st, a, c, d)

func _strip(st: SurfaceTool, u0: float, u1: float, verge: bool) -> void:
	for i in range(stations.size() - 1):
		var s0: float = stations[i]
		var s1: float = stations[i + 1]
		var y00: float = verge_height(s0, u0) if verge else road_height(s0, u0)
		var y10: float = verge_height(s1, u0) if verge else road_height(s1, u0)
		var y11: float = verge_height(s1, u1) if verge else road_height(s1, u1)
		var y01: float = verge_height(s0, u1) if verge else road_height(s0, u1)
		_quad(st, sample_position(s0,u0,y00), sample_position(s1,u0,y10), sample_position(s1,u1,y11), sample_position(s0,u1,y01))

func _kerb_face(st: SurfaceTool, side: float) -> void:
	var u: float = side * half_width
	for i in range(stations.size() - 1):
		var s0: float = stations[i]
		var s1: float = stations[i+1]
		var a: Vector3 = sample_position(s0,u,road_height(s0,u))
		var b: Vector3 = sample_position(s1,u,road_height(s1,u))
		var c: Vector3 = sample_position(s1,u,verge_height(s1,u))
		var d: Vector3 = sample_position(s0,u,verge_height(s0,u))
		if side < 0.0:
			_quad(st,a,b,c,d)
		else:
			_quad(st,b,a,d,c)

func _mat(tone: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _attach(st: SurfaceTool, title: String, m: Material, collision: bool, collision_mesh: Mesh = null) -> void:
	var mesh: ArrayMesh = st.commit()
	assert(mesh != null and mesh.get_surface_count() > 0, title)
	var view := MeshInstance3D.new()
	view.name = title
	view.mesh = mesh
	view.material_override = m
	add_child(view)
	if collision:
		var shape := (mesh if collision_mesh == null else collision_mesh).create_trimesh_shape() as ConcavePolygonShape3D
		shape.backface_collision = true
		total_collision_triangles += shape.get_faces().size() / 3
		var surface := StaticBody3D.new()
		surface.name = "Collision"
		surface.collision_layer = surface_collision_layer
		surface.collision_mask = 0
		var holder := CollisionShape3D.new()
		holder.shape = shape
		surface.add_child(holder)
		view.add_child(surface)

func _height_quad(st: SurfaceTool, sg0: float, sg1: float, u0: float, u1: float, rise: float) -> void:
	var a: float = crossing_chainage_at_offset(u0) + sg0
	var b: float = crossing_chainage_at_offset(u0) + sg1
	var c: float = crossing_chainage_at_offset(u1) + sg1
	var d: float = crossing_chainage_at_offset(u1) + sg0
	_quad(st, sample_position(a,u0,verge_height(a,u0)+rise), sample_position(b,u0,verge_height(b,u0)+rise), sample_position(c,u1,verge_height(c,u1)+rise), sample_position(d,u1,verge_height(d,u1)+rise))

func _add_tactiles() -> void:
	# Candidate contrast inset and simplified blister pattern. Visual only: never wheel snag.
	var tiles := _surface()
	var dots := _surface()
	for side in [-1.0, 1.0]:
		var verge0: float = side * (half_width + kerb_width)
		var verge1: float = side * (half_width + kerb_width + 0.78)
		var low: float = minf(verge0, verge1)
		var high: float = maxf(verge0, verge1)
		_height_quad(tiles,-flush_half,flush_half,low,high,0.005)
		for row in range(8):
			for col in range(35):
				var u: float = lerpf(low,high,(row+0.5)/8.0)
				var s: float = lerpf(-flush_half,flush_half,(col+0.5)/35.0)
				_height_quad(dots,s-.015,s+.015,u-.015,u+.015,0.007)
	_attach(tiles,"Tactile candidate | render only",_mat(Color("a88e68"),0.91),false)
	_attach(dots,"Tactile blister dots | render only",_mat(Color("c3a778"),0.92),false)

func _add_candidate_paint() -> void:
	var labels := _surface()
	for row in schedule.paint_candidates:
		var a: float = float(row.chainage_m[0])
		var b: float = float(row.chainage_m[1])
		var u: float = float(row.width_m) / 2.0
		var h: float = 0.007
		_quad(labels,sample_position(a,-u,road_height(a,-u)+h),sample_position(b,-u,road_height(b,-u)+h),sample_position(b,u,road_height(b,u)+h),sample_position(a,u,road_height(a,u)+h))
	_attach(labels,"Optional R7.2 paint candidates",_mat(Color("d4ceb8"),0.72),false)

func _concrete_finish(kind: int) -> ShaderMaterial:
	var point := Vector3(origin_xz.x, origin_xz.y, float(schedule.origin_chainage))
	var forward := tangent
	var after := tangent
	if kind == 2:
		# K3 uses its own local path direction; no scoring or surface subdivision.
		var a: Vector2 = _path_position(schedule.row_connector.path_chainage_x_z, 53.0, 0.0)
		var b: Vector2 = _path_position(schedule.row_connector.path_chainage_x_z, 65.0, 0.0)
		point = Vector3(a.x, a.y, 53.0)
		forward = (b - a).normalized()
		after = forward
	elif schedule.has("road_chainage_x_z"):
		# Pick the one real bend strictly inside this slice, not any off-map plan control.
		var alignment: Array = schedule.road_chainage_x_z
		for i in range(1, alignment.size() - 1):
			var row: Array = alignment[i]
			if row[0] <= schedule.chainage_range[0] or row[0] >= schedule.chainage_range[1]:
				continue
			var at := _station_xz(row)
			point = Vector3(at.x, at.y, float(row[0]))
			forward = (at - _station_xz(alignment[i - 1])).normalized()
			after = (_station_xz(alignment[i + 1]) - at).normalized()
			break
	return E01Visual.concrete(kind, point, forward, after)

# Compact only the geometrically planar carriageway fragments. The visual mesh,
# kerbs/footway/crossing and exact variable-offset miter retain the detailed stations.
func _carriageway_collision() -> Mesh:
	if not schedule.has("road_chainage_x_z"):
		return null
	var detailed := stations
	var compact := PackedFloat32Array()
	var first: float = detailed[0]
	var last: float = detailed[-1]
	var profile: Array = schedule.road_profile_stations
	var alignment: Array = schedule.road_chainage_x_z
	for s in detailed:
		var keep: bool = absf(s-first) < .0001 or absf(s-last) < .0001
		for row in profile:
			if absf(s - float(row[0])) < .0001:
				keep = true
				break
		for row in alignment:
			if absf(s - float(row[0])) < 1.0001:
				keep = true
				break
		if keep:
			compact.append(s)
	stations = compact
	var mesh := _surface()
	_strip(mesh,-half_width,-CROWN_FLAT_HALF,false)
	_strip(mesh,-CROWN_FLAT_HALF,CROWN_FLAT_HALF,false)
	_strip(mesh,CROWN_FLAT_HALF,half_width,false)
	stations = detailed
	return mesh.commit()

func _build_corridor() -> void:
	stations = _grid_chainages()
	var road := _surface()
	_strip(road,-half_width,-CROWN_FLAT_HALF,false)
	_strip(road,-CROWN_FLAT_HALF,CROWN_FLAT_HALF,false)
	_strip(road,CROWN_FLAT_HALF,half_width,false)
	# Art-only filled repairs, away from the reserved crossing. Reuse as-is
	# when merging the street extension; these do not alter road height.
	var repair_1: Vector3 = sample_position(21.4, -1.63, 0.0)
	var repair_2: Vector3 = sample_position(37.3, 2.34, 0.0)
	var asphalt := E01Visual.asphalt(Vector2(repair_1.x, repair_1.z), Vector2(repair_2.x, repair_2.z))
	_attach(road,"E01 | crowned freight carriageway",asphalt,true,_carriageway_collision())
	var foot := _surface()
	for side in [-1.0,1.0]:
		var start: float = half_width + kerb_width
		var bands: int = 10
		for i in range(bands):
			var a: float = side*lerpf(start,outside,float(i)/bands)
			var b: float = side*lerpf(start,outside,float(i+1)/bands)
			_strip(foot,minf(a,b),maxf(a,b),true)
	_attach(foot,"Two clear footways | no furniture",_concrete_finish(0),true)
	var kerb := _surface()
	_strip(kerb,-half_width-kerb_width,-half_width,true)
	_strip(kerb,half_width,half_width+kerb_width,true)
	for side in [-1.0,1.0]:
		_kerb_face(kerb,side)
	_attach(kerb,"HB2 top and face | lowered at PC02",_concrete_finish(1),true)
	_add_tactiles()
	if show_candidate_centre_paint:
		_add_candidate_paint()

func _base_s(p: Vector2) -> float:
	return (p-origin_xz).dot(tangent)+float(schedule.origin_chainage)

func _south_clear(p: Vector2) -> float:
	return (p-origin_xz).dot(lateral)-outside

func _clip_verge(poly: Array[Vector3]) -> Array[Vector3]:
	# Here Vector3.y stores path chainage (not height) until the datum is mapped.
	var result: Array[Vector3] = []
	if poly.is_empty():
		return result
	var prev: Vector3 = poly[-1]
	for curr: Vector3 in poly:
		var a: float = _south_clear(Vector2(prev.x,prev.z))
		var b: float = _south_clear(Vector2(curr.x,curr.z))
		if (a >= 0.0) != (b >= 0.0):
			result.append(prev.lerp(curr,a/(a-b)))
		if b >= 0.0:
			result.append(curr)
		prev=curr
	return result

func _outer_edge_y(s: float) -> float:
	var index: int = int(stations.bsearch(s))
	if index <= 0 or index >= stations.size():
		return verge_height(clampf(s,stations[0],stations[-1]),outside)
	var s0: float = stations[index-1]
	var s1: float = stations[index]
	return lerpf(verge_height(s0,outside),verge_height(s1,outside),inverse_lerp(s0,s1,s))

func _link_vertex(p: Vector2,path_s: float) -> Vector3:
	var k: Dictionary = schedule.row_connector
	var blend: float = smoothstep(0.0,float(k.verge_blend_m),_south_clear(p))
	var root_y: float = _outer_edge_y(_base_s(p))
	var centre: Vector2 = _path_position(k.path_chainage_x_z,path_s,0.0)
	var profile: float = _interpolate_y(k.datum_stations_m_x_z_y,path_s)-centre.distance_to(p)*float(k.crossfall)
	return Vector3(p.x,lerpf(root_y,profile,blend),p.y)

func _link_stations() -> Array[float]:
	var k: Dictionary = schedule.row_connector
	var first: float = float(k.active_route_chainage_m[0])
	var last: float = float(k.active_route_chainage_m[1])
	var ss: Array[float] = [first,last]
	for i in range(1,ceili((last-first)/0.16)):
		ss.append(first+i*.16)
	for row in k.path_chainage_x_z:
		var s: float = float(row[0])
		if s>first and s<last:
			ss.append(s)
	ss.sort()
	return ss

func _link_point(s: float, u: float) -> Vector3:
	var q: Vector2 = _path_position(schedule.row_connector.path_chainage_x_z,s,u)
	return Vector3(q.x,s,q.y)

func _add_south_connector() -> void:
	var walk := _surface()
	var ss: Array[float] = _link_stations()
	var width: float = float(schedule.row_connector.width_m)
	for i in range(ss.size()-1):
		for j in range(10):
			var a: float = lerpf(-width/2.0,width/2.0,float(j)/10.0)
			var b: float = lerpf(-width/2.0,width/2.0,float(j+1)/10.0)
			var poly: Array[Vector3] = _clip_verge([_link_point(ss[i],a),_link_point(ss[i+1],a),_link_point(ss[i+1],b),_link_point(ss[i],b)])
			for n in range(1,poly.size()-1):
				var p0: Vector3 = poly[0]
				var p1: Vector3 = poly[n]
				var p2: Vector3 = poly[n+1]
				_tri(walk,_link_vertex(Vector2(p0.x,p0.z),p0.y),_link_vertex(Vector2(p1.x,p1.z),p1.y),_link_vertex(Vector2(p2.x,p2.z),p2.y))
	_attach(walk,"K3-03 south public-facing shared footway",_concrete_finish(2),true)

func unfeathered_road_outline() -> PackedVector2Array:
	var poly := PackedVector2Array()
	for u in [-outside,outside]:
		for i in range(stations.size()):
			var s: float = stations[i] if u<0.0 else stations[-1-i]
			var p: Vector3 = sample_position(s,u,0.0)
			poly.append(Vector2(p.x,p.z))
	return poly

func unfeathered_connector_outline() -> PackedVector2Array:
	if not schedule.has("row_connector"):
		return PackedVector2Array()
	var ss: Array[float] = _link_stations()
	var width: float = float(schedule.row_connector.width_m)
	var path: Array[Vector3] = []
	for u in [-width/2.0,width/2.0]:
		for i in range(ss.size()):
			path.append(_link_point(ss[i] if u<0.0 else ss[-1-i],u))
	var poly := PackedVector2Array()
	for v in _clip_verge(path):
		poly.append(Vector2(v.x,v.z))
	return poly
