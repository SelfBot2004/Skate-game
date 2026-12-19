extends "res://examples/breakwater_r74/terrain/k316_bend_terrain.gd"
## Separate sealed, closed preview; existing excavation already clips
## both macro rendering and collision. Replaces neither guard opening.
const H03_PLAN := Rect2(-226,166,64,56)
const H03_RIM_Y := .709
const H03_SHALLOW_M := 2.
const H03_DEEP_M := 6.
const H03_R5_CENTER := Vector2(-183,194)
const H03_RADIUS := 5.
const POCKET_SPHERE_LIMIT := 3.5
const POCKET_BLEND_LIMIT := 10.
var h03_bounds := H03_PLAN
var h03_generated := false
var _h03_west_profile: Array[Vector2] = []

func _ready() -> void:
	super._ready()
	if not _h03_fixture_enabled():
		return
	if not generated or not k316_generated or not bend_generated or not _h03_survey_matches():
		push_error("H03 preview did not install: original guarded shell kept")
		return
	_west_join()
	_build_h03_shell()
	h03_generated = true

## Defaults to the original standalone bowl fixture; derived QA sectors
## explicitly disable the bowl unless selected through the whole district.
func _h03_fixture_enabled() -> bool:
	return true

func _h03_survey_matches() -> bool:
	if not cuts.has("H03") or not cuts.H03.is_equal_approx(H03_PLAN):
		return false
	var matching_hero := false
	for h: Dictionary in load_json(PLAN).get("items",[]):
		if h.id != "H03": continue
		matching_hero = is_equal_approx(float(h.stunt_design.depth_m),H03_DEEP_M) and is_equal_approx(float(h.stunt_design.shallow_depth_m),H03_SHALLOW_M) and is_equal_approx(float(h.stunt_design.pocket_radius_m),H03_RADIUS)
	var matching_grade := false
	for e: Dictionary in load_json(TERRAIN).get("excavations",[]):
		if e.id != "H03": continue
		matching_grade = is_equal_approx(float(e.rim_design_y_m),H03_RIM_Y) and is_equal_approx(float(e.maximum_depth_m),H03_DEEP_M) and is_equal_approx(float(e.proposed_deep_floor_y_m),H03_RIM_Y-H03_DEEP_M)
	return matching_hero and matching_grade

func _west_join() -> void:
	# The H03 west seam shares edge vertices with the existing K316
	# spur and feather. Query their exact shared segments, never their
	# hidden source grade. The rest of the rim follows the macro raster.
	for flat: PackedVector3Array in [_verge_faces,_walk_faces]:
		for v in flat:
			if is_equal_approx(v.x,H03_PLAN.position.x):
				var pair := Vector2(v.z,v.y)
				if not _h03_west_profile.has(pair):
					_h03_west_profile.append(pair)
	_h03_west_profile.sort_custom(func(a:Vector2,b:Vector2)->bool: return a.x<b.x)

func _h03_west_at(z:float) -> float:
	for i in range(1,_h03_west_profile.size()):
		var a: Vector2 = _h03_west_profile[i-1]
		var b: Vector2 = _h03_west_profile[i]
		if a.x<=z and z<=b.x and b.x>a.x:
			return lerpf(a.y,b.y,inverse_lerp(a.x,b.x,z))
	return macro_y(Vector2(H03_PLAN.position.x,z))

static func h03_pocket_extra(radius: float) -> float:
	if radius<=POCKET_SPHERE_LIMIT:
		return sqrt(H03_RADIUS*H03_RADIUS-radius*radius)-1.
	if radius>=POCKET_BLEND_LIMIT:
		return 0.0
	var a := POCKET_SPHERE_LIMIT
	var span := POCKET_BLEND_LIMIT-a
	var y := sqrt(H03_RADIUS*H03_RADIUS-a*a)-1.
	var rate := -a/sqrt(H03_RADIUS*H03_RADIUS-a*a)
	var t := (radius-a)/span
	# Hermite matches lower spherical tangent and eases into 2m shelf
	# with a finite upward slope; no vertical or negative overhang.
	return maxf(0.0,(2.*t*t*t-3.*t*t+1.)*y+(t*t*t-2.*t*t+t)*span*rate)

func h03_surface_y(p:Vector2) -> float:
	var inside := p-H03_PLAN.position
	var back := H03_PLAN.size-inside
	var border := minf(minf(inside.x,back.x),minf(inside.y,back.y))
	var platform := smoothstep(1.9,10.,inside.x)*smoothstep(1.9,10.,back.x) 		* smoothstep(1.9,21.,inside.y)*smoothstep(1.9,21.,back.y)
	var base := H03_RIM_Y-platform*(H03_SHALLOW_M+h03_pocket_extra(p.distance_to(H03_R5_CENTER)))
	var edge := macro_y(p)
	if inside.x<=1.9:
		edge = lerpf(_h03_west_at(p.y),edge,smoothstep(0.,1.9,inside.x))
	return lerpf(edge,base,smoothstep(0.,1.9,border))

func _h03_axis(start:float,end:float,mid:float) -> Array[float]:
	var all: Array[float] = [start,end]
	# The source raster has integer metre edge breaks in this rectangle,
	# including its triangle diagonals at each boundary. Include all such
	# breaks as well as important surveyed/physical dimensions.
	for n in range(ceili(start),floori(end)+1):
		all.append(float(n))
	for k in range(ceili((start-mid)/.5),floori((end-mid)/.5)+1):
		all.append(mid+.5*k)
	for k in range(-17,18):
		all.append(mid+.25*k)
	all.sort()
	var filtered: Array[float] = []
	for t in all:
		if filtered.is_empty() or t-filtered[-1]>.0001:
			filtered.append(t)
	return filtered

func _build_h03_shell() -> void:
	var xs := _h03_axis(H03_PLAN.position.x,H03_PLAN.end.x,H03_R5_CENTER.x)
	var zs := _h03_axis(H03_PLAN.position.y,H03_PLAN.end.y,H03_R5_CENTER.y)
	# Checkpoint's west spur feather has eased split points 216 ± 0.6.
	for p in _h03_west_profile:
		if p.x>H03_PLAN.position.y and p.x<H03_PLAN.end.y and not zs.has(p.x):
			zs.append(p.x)
	zs.sort()
	var out := PackedVector3Array()
	for i in range(xs.size()-1):
		for j in range(zs.size()-1):
			var a := _h03_xyz(xs[i],zs[j])
			var b := _h03_xyz(xs[i],zs[j+1])
			var c := _h03_xyz(xs[i+1],zs[j+1])
			var d := _h03_xyz(xs[i+1],zs[j])
			_add(out,a,b,c,d)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in out:
		st.set_uv(Vector2(p.x,p.z)*.42)
		st.add_vertex(p)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var shell := MeshInstance3D.new()
	shell.name = "H03Bowl"
	shell.mesh = st.commit()
	shell.material_override = preload("res://examples/breakwater_r74/h03_art/H03BowlFinish.tres")
	add_child(shell)
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_mask = 0
	shell.add_child(body)
	var leaf := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(out)
	leaf.shape = shape
	body.add_child(leaf)
	stats["h03_surface_triangles"] = out.size()/3
	stats["h03_rim_y_m"] = H03_RIM_Y
	stats["h03_closed"] = true

func _h03_xyz(x:float,z:float) -> Vector3:
	return Vector3(x,h03_surface_y(Vector2(x,z)),z)
