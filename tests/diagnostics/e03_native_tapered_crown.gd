extends RefCounted
## Disposable E03 rider-fixture experiment. Never enabled in a gameplay scene.
const HALF := .05
const OLD_INNER_ROW := .24
const TAPER := .75
const LIMITS := [-.05,-.025,0.,.025,.05]

static func _clip(poly: Array, edge: float, signum: float) -> Array:
	var out: Array = []
	for i in poly.size():
		var p: Dictionary = poly[i]
		var q: Dictionary = poly[(i+1)%poly.size()]
		var inside: bool = (p.uv.y-edge)*signum >= 0.
		var next_inside: bool = (q.uv.y-edge)*signum >= 0.
		if inside:
			out.append(p)
		if inside != next_inside and p.uv.y != edge and q.uv.y != edge:
			var lo: Dictionary = p if p.uv.y < q.uv.y else q
			var hi: Dictionary = q if p.uv.y < q.uv.y else p
			var t: float = inverse_lerp(lo.uv.y,hi.uv.y,edge)
			out.append({"p":lo.p.lerp(hi.p,t),"uv":Vector2(lerpf(lo.uv.x,hi.uv.x,t),edge)})
	return out

static func _position(row: Dictionary, west: float, east: float, slope: float, rounded: bool) -> Vector3:
	var p: Vector3 = row.p
	var d := maxf(0., HALF-absf(row.uv.y))
	if rounded and d > 0.:
		var f := smoothstep(0.,TAPER,minf(row.uv.x-west,east-row.uv.x))
		p.y -= f*slope*d*d/(2.*HALF)
	return p

static func _weld(row: Dictionary, welds: Dictionary, west: float, east: float, slope: float, rounded: bool) -> Vector3:
	var key := Vector2i(roundi(row.uv.x*100000.),roundi(row.uv.y*100000.))
	if welds.has(key):
		return welds[key]
	var pos := _position(row,west,east,slope,rounded)
	welds[key] = pos
	return pos

static func install(owner: StaticBody3D, west: float, east: float, slope: float, rounded: bool) -> bool:
	var view := owner.get_parent() as MeshInstance3D
	if view == null or view.mesh.get_surface_count()!=1 or owner.get_child_count()!=1:
		return false
	var cs := owner.get_child(0) as CollisionShape3D
	var shape := cs.shape as ConcavePolygonShape3D
	var original := shape.get_faces()
	var mesh := view.mesh.surface_get_arrays(0)
	var xy: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = mesh[Mesh.ARRAY_TEX_UV2]
	if original != xy or original.size()!=uv.size():
		return false
	var faces := PackedVector3Array()
	var welds := {}
	var worst_subdivision_delta := 0.0
	for i in range(0,original.size(),3):
		var lo := minf(uv[i].y,minf(uv[i+1].y,uv[i+2].y))
		var hi := maxf(uv[i].y,maxf(uv[i+1].y,uv[i+2].y))
		if lo >= HALF or hi <= -HALF:
			faces.append_array(original.slice(i,i+3))
			continue
		if lo < -OLD_INNER_ROW-.00001 or hi > OLD_INNER_ROW+.00001:
			return false
		var tris: Array = []
		for j in range(i,i+3):
			tris.append({"p":original[j],"uv":uv[j]})
		var cuts: Array = [lo]
		for edge:float in LIMITS:
			if edge > lo+0.000001 and edge < hi-0.000001:
				cuts.append(edge)
		cuts.append(hi)
		var source_area := (original[i+1]-original[i]).cross(original[i+2]-original[i]).y
		var result_area := 0.0
		for j in range(1,cuts.size()):
			var poly := _clip(_clip(tris,cuts[j-1],1.),cuts[j],-1.)
			for k in range(1,poly.size()-1):
				var a := _weld(poly[0],welds,west,east,slope,rounded)
				var b := _weld(poly[k],welds,west,east,slope,rounded)
				var c := _weld(poly[k+1],welds,west,east,slope,rounded)
				var area := (b-a).cross(c-a).y
				if absf(area) < 0.000000001:
					continue
				if area*source_area <= 0.:
					return false
				result_area += area
				faces.append_array([a,b,c])
		worst_subdivision_delta = maxf(worst_subdivision_delta,absf(source_area-result_area)*.5)
		if absf(source_area-result_area) > .00002:
			return false
	var replacement := shape.duplicate() as ConcavePolygonShape3D
	replacement.set_faces(faces)
	cs.shape = replacement
	print("E03_BLEND_MESH ",JSON.stringify({"rounded":rounded,"source_faces":original.size()/3,
		"faces":faces.size()/3,"half_width_m":HALF,"taper_m":TAPER,"effective_crossfall":slope,
		"max_projected_face_area_delta_m2":worst_subdivision_delta}))
	return true
