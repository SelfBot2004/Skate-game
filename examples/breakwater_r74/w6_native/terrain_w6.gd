extends "res://examples/breakwater_r74/terrain/breakwater_terrain.gd"
## Generalized compact street union and grade feather through the E01 bend and K3 spur.
@export var road_path: NodePath
var road: Node3D
var grid: Dictionary
var inner := PackedVector2Array()
var outer := PackedVector2Array()
var box: Rect2
var patches: Array[Dictionary] = []
var feather := PackedVector3Array()
var tie_generated := false
var sampler_failed := false
var seam_snap_m := 0.0
const BLEND_M := 1.50
const TIGHT_BLEND_M := 0.40

func _ready() -> void:
	if not prepare_w6(get_node_or_null(road_path)):
		return
	super._ready()
	if generated:
		attach_feather()
		record_tie_stats()

# Shared exact geometry preparation; the combined scene calls this without
# adding the operator to the tree (so no independent MacroFormation exists).
func prepare_w6(source_road: Node3D) -> bool:
	road = source_road
	if road == null or not road.transform.is_equal_approx(transform) or road.schedule.is_empty():
		push_error("Expanded terrain requires an initialized street sibling with the same transform.")
		return false
	grid = load_json(TERRAIN).grid
	var road_outline := compact(road.unfeathered_road_outline())
	var link_outline := compact(road.unfeathered_connector_outline())
	if road_outline.size() < 3 or link_outline.size() < 3:
		push_error("Expanded street outlines are missing.")
		return false
	# Extrapolate only the two root side lines into existing road: clipping precision must not
	# turn a zero-area shared edge into separate polygons. Exposed edge axes stay unchanged.
	var root_count := 0
	var road_middle := Vector2.ZERO
	for p in road_outline:
		road_middle += p/float(road_outline.size())
	for i in range(link_outline.size()):
		var p := link_outline[i]
		for j in range(road_outline.size()):
			var ra := road_outline[j]
			var rb := road_outline[(j+1)%road_outline.size()]
			if Geometry2D.get_closest_point_to_segment(p,ra,rb).distance_to(p) > 0.00018:
				continue
			var prev := link_outline[posmod(i-1,link_outline.size())]
			var next := link_outline[(i+1)%link_outline.size()]
			var tangent := (rb-ra).normalized()
			var v := (p-prev).normalized() if absf(tangent.cross((p-prev).normalized())) > absf(tangent.cross((p-next).normalized())) else (p-next).normalized()
			if v.dot(road_middle-p) < 0:
				v = -v
			link_outline[i] = p+v*0.003
			root_count += 1
			break
	var joined := Geometry2D.merge_polygons(road_outline,link_outline)
	if joined.size() != 1 or root_count != 2:
		push_error("Street+K3 projected union was not a single closed outline.")
		return false
	var outlines: Array = JSON.parse_string(FileAccess.get_file_as_string("res://examples/breakwater_r74/w6_native/w6-outlines.json"))
	if outlines.size()!=1:
		push_error("W6 must have one outer ring.")
		return false
	var w6 := PackedVector2Array()
	for pair:Array in outlines[0]:
		var p := Vector2(pair[0],pair[1])
		if absf(road._south_clear(p)+2.0*road.outside)<.00012:
			p += road.lateral*.00015
		w6.append(p)
	var both := Geometry2D.merge_polygons(joined[0],compact(w6))
	if both.size()!=1:
		push_error("W6/street footprint failed union, refusing terrain cut.")
		return false
	inner = compact(both[0])
	if Geometry2D.is_polygon_clockwise(inner):
		inner.reverse()
	var widths := PackedFloat32Array()
	widths.resize(inner.size())
	widths.fill(BLEND_M)
	for i in range(inner.size()):
		var p := inner[i]
		var v := (p-inner[posmod(i-1,inner.size())]).normalized()
		var w := (inner[(i+1)%inner.size()]-p).normalized()
		if p.y<-38:
			widths[posmod(i-1,inner.size())]=.20
			widths[i]=.20
		if v.cross(w) < 0.0 and v.dot(w) < -0.75:
			widths[posmod(i-1,inner.size())] = TIGHT_BLEND_M
			widths[i] = TIGHT_BLEND_M
	for i in range(inner.size()):
		var p := inner[i]
		var v := (p-inner[posmod(i-1,inner.size())]).normalized()
		var w := (inner[(i+1)%inner.size()]-p).normalized()
		var n0 := Vector2(v.y,-v.x)
		var n1 := Vector2(w.y,-w.x)
		var w0 := widths[posmod(i-1,inner.size())]
		var w1 := widths[i]
		var denom := n1.dot(v)
		var move := n0*w0
		if absf(denom) > 0.0001:
			move += v*((w1-n1.dot(n0)*w0)/denom)
		outer.append(p+move)
	if Geometry2D.triangulate_polygon(outer).is_empty():
		print(JSON.stringify({"inner":Array(inner).map(func(p):return [p.x,p.y]),"outer":Array(outer).map(func(p):return [p.x,p.y])}))
		push_error("Invalid outer feather polygon.")
		return false
	box = Rect2(outer[0],Vector2.ZERO)
	for p in outer:
		box = box.expand(p)
	collect_patches(road)
	for i in range(inner.size()):
		make_edge(i)
	if sampler_failed or feather.is_empty():
		push_error("Feather grading failed to sample either actual street surface or source land raster.")
		return false
	return true

func record_tie_stats() -> void:
	stats["numeric_seam_snap_m"]=seam_snap_m
	stats["expanded_outline_vertices"] = inner.size()
	stats["expanded_feather_triangles"] = feather.size()/3
	stats["expanded_feather_width_m"] = [.20, TIGHT_BLEND_M, BLEND_M]
	tie_generated = true

static func compact(p: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(p.size()):
		var a := p[posmod(i-1,p.size())]
		var b := p[i]
		var c := p[(i+1)%p.size()]
		if a.distance_to(b) < .00004 or Geometry2D.get_closest_point_to_segment(b,a,c).distance_to(b) < .00008:
			continue
		out.append(b)
	return out

func cut_additional(polys: Array, cell: Rect2) -> Array:
	if not cell.intersects(box,true):
		return polys
	var out: Array = []
	for poly in polys:
		var polygon := PackedVector2Array()
		for v: Vector3 in poly:
			polygon.append(Vector2(v.x,v.z))
		var div := Geometry2D.clip_polygons(polygon,outer)
		for part in div:
			var face_indices := Geometry2D.triangulate_polygon(part)
			var plane := Plane(poly[0],poly[1],poly[2])
			for i in range(0,face_indices.size(),3):
				var face: Array = []
				for j in range(3):
					var p := part[face_indices[i+j]]
					face.append(Vector3(p.x,(plane.d-plane.x*p.x-plane.z*p.y)/plane.y,p.y))
				if (face[2]-face[0]).cross(face[1]-face[0]).y < 0:
					face.reverse()
				out.append(face)
	return out

func collect_patches(node: Node) -> void:
	if node is CollisionShape3D and node.shape is ConcavePolygonShape3D:
		var vs: PackedVector3Array = node.shape.get_faces()
		for i in range(0,vs.size(),3):
			var x:Vector3 = (to_local(node.to_global(vs[i])) if is_inside_tree() else node.to_global(vs[i]))
			var y:Vector3 = (to_local(node.to_global(vs[i+1])) if is_inside_tree() else node.to_global(vs[i+1]))
			var z:Vector3 = (to_local(node.to_global(vs[i+2])) if is_inside_tree() else node.to_global(vs[i+2]))
			var p := Vector2(x.x,x.z)
			var q := Vector2(y.x,y.z)
			var r := Vector2(z.x,z.z)
			var det := (q-p).cross(r-p)
			if absf(det) > 0.0000005:
				patches.append({"p":p,"q":q,"r":r,"det":det,"h":Vector3(x.y,y.y,z.y),
					"box":Rect2(p,Vector2.ZERO).expand(q).expand(r).grow(.0003)})
	for child in node.get_children():
		collect_patches(child)

func street_y(edge: Vector2, evaluate: Vector2, n: Vector2) -> float:
	for off:float in [.00023,.00009,.000025,.000006,0.0]:
		var at:Vector2=edge+n*off
		for t in patches:
			if not t.box.has_point(at):
				continue
			var qp: Vector2 = t.q-t.p
			var rp: Vector2 = t.r-t.p
			var ap: Vector2 = at-t.p
			var beta: float = ap.cross(rp)/t.det
			var gamma: float = qp.cross(ap)/t.det
			if beta >= -.00008 and gamma >= -.00008 and beta+gamma <= 1.00008:
				var ep: Vector2 = evaluate-t.p
				return t.h.x+(t.h.y-t.h.x)*ep.cross(rp)/t.det+(t.h.z-t.h.x)*qp.cross(ep)/t.det
	var dsq := INF
	var h := INF
	for t in patches:
		if not t.box.grow(.002).has_point(edge):
			continue
		for e:Array in [[t.p,t.q],[t.q,t.r],[t.r,t.p]]:
			var p := Geometry2D.get_closest_point_to_segment(edge,e[0],e[1])
			var d := p.distance_squared_to(edge)
			if d>=dsq:continue
			dsq=d
			var ep: Vector2 = evaluate-t.p
			h=t.h.x+(t.h.y-t.h.x)*ep.cross(t.r-t.p)/t.det+(t.h.z-t.h.x)*(t.q-t.p).cross(ep)/t.det
	if sqrt(dsq) <= .00100:
		seam_snap_m=maxf(seam_snap_m,sqrt(dsq))
		return h
	sampler_failed = true
	print("STREET_MISS ",edge, " distance ",sqrt(dsq))
	return 0.0

func macro_y(at: Vector2) -> float:
	var cells := (at-Vector2(grid.x_origin,grid.z_origin))/float(grid.step)
	var ix := floori(cells.x)
	var iz := floori(cells.y)
	var x := cells.x-ix
	var z := cells.y-iz
	if ix < 0 or iz < 0 or ix+1 >= int(grid.x_count) or iz+1 >= int(grid.z_count):
		sampler_failed = true
		return 0.0
	var rows: Array = grid.rows_z_cols_x
	var v0 = rows[iz][ix]
	var v1 = rows[iz][ix+1]
	var v2 = rows[iz+1][ix]
	var v3 = rows[iz+1][ix+1]
	if null in [v0,v1,v2,v3]:
		sampler_failed = true
		return 0.0
	return (v0+(v1-v0)*x+(v2-v0)*z) if x+z <= 1.0 else (v3+(v2-v3)*(1.0-x)+(v1-v3)*(1.0-z))

func make_edge(i: int) -> void:
	var j := (i+1)%inner.size()
	var a := inner[i]
	var b := inner[j]
	var d := b-a
	var o := outer[i]
	var e := outer[j]
	var n := Vector2(-d.y,d.x).normalized()
	var ts: Array[float] = [0.0,1.0]
	for t in patches:
		for p: Vector2 in [t.p,t.q,t.r]:
			var s := (p-a).dot(d)/d.length_squared()
			if s > 0 and s < 1 and p.distance_to(a+d*s) < 0.00014:
				ts.append(s)
	for r in [[o.x,e.x,grid.x_origin],[o.y,e.y,grid.z_origin],[o.x+o.y,e.x+e.y,grid.x_origin+grid.z_origin]]:
		var delta: float = r[1]-r[0]
		if absf(delta) < .000001:
			continue
		var size := float(grid.step)
		for l in range(floori((minf(r[0],r[1])-r[2])/size)+1,ceili((maxf(r[0],r[1])-r[2])/size)):
			ts.append((r[2]+l*size-r[0])/delta)
	ts.sort()
	var distinct: Array[float] = [0.0]
	for t in ts:
		if t-distinct[-1] > .00008 and t < .99992:
			distinct.append(t)
	distinct.append(1.0)
	for k in range(distinct.size()-1):
		var t0 := distinct[k]
		var t1 := distinct[k+1]
		var q0 := a.lerp(b,t0)
		var q1 := a.lerp(b,t1)
		var p0 := o.lerp(e,t0)
		var p1 := o.lerp(e,t1)
		# Sample limiting height inside each facet, not the opposite face at a kerb discontinuity.
		var centre := q0.lerp(q1,0.5)
		var h0 := street_y(centre,q0,n)
		var h1 := street_y(centre,q1,n)
		var v0 := Vector3(q0.x,h0,q0.y)
		var v1 := Vector3(q1.x,h1,q1.y)
		var w0 := Vector3(p0.x,macro_y(p0),p0.y)
		var w1 := Vector3(p1.x,macro_y(p1),p1.y)
		face(v0,v1,w1)
		face(v0,w1,w0)

func face(a: Vector3,b: Vector3,c: Vector3) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < 0.0000000001:
		return
	feather.append(a)
	feather.append(b if n.y>0 else c)
	feather.append(c if n.y>0 else b)

func attach_feather() -> void:
	var origin := Vector3(-130.0,0.0,-42.0)
	var local := PackedVector3Array()
	var outlines:Array=JSON.parse_string(FileAccess.get_file_as_string("res://examples/breakwater_r74/w6_native/w6-outlines.json"))
	var boundary:=PackedVector2Array()
	for p:Array in outlines[0]:
		boundary.append(Vector2(float(p[0])-origin.x,float(p[1])-origin.z))
	var snap_count:=0
	var snap_max:=0.0
	local.resize(feather.size())
	for i in range(feather.size()):
		var v := feather[i]-origin
		var xz := Vector2(v.x,v.z)
		var q := xz
		var nearest := INF
		for k in range(boundary.size()):
			var at := Geometry2D.get_closest_point_to_segment(xz,boundary[k],boundary[(k+1)%boundary.size()])
			var d := xz.distance_to(at)
			if d<nearest:
				nearest=d
				q=at
		if nearest<.00011:
			snap_count+=1
			snap_max=maxf(snap_max,nearest)
			v.x=q.x
			v.z=q.y
		local[i]=v
	stats["w6_shared_edge_snap_vertices"]=snap_count
	stats["w6_max_shared_edge_snap_mm"]=snap_max*1000.
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = local
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var visual := MeshInstance3D.new()
	visual.name = "StreetUnionFeather"
	visual.mesh = mesh
	visual.position=origin
	var mat := project_material(Color("#738375"))
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	visual.material_override = mat
	add_child(visual)
	var collider := StaticBody3D.new()
	collider.name = "StreetUnionFeatherCollision"
	var slot := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(local)
	collider.position=origin
	slot.shape = shape
	collider.add_child(slot)
	add_child(collider)
