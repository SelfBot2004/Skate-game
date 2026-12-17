extends Node3D
## Opt-in geometry prototype. Not registered in the playable map selector.
## Y up; strips run along local Z. Existing map colliders are unchanged.
const MAT = preload("res://art/materials/ramp_concrete.tres")
const PLAN = "res://data/transition_redesign.json"

func build_map(map_id: String) -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not parsed is Dictionary or not parsed.get("maps", {}).has(map_id):
		return false
	for spec: Dictionary in parsed.maps[map_id].features:
		var feature := Node3D.new()
		feature.name = str(spec.id)
		feature.position = Vector3(float(spec.x), 0.025, float(spec.z))
		add_child(feature)
		match str(spec.kind):
			"halfpipe", "quarterpipe": _transition(feature, spec)
			"bowl": _bowl(feature, spec)
			"loop": _loop(feature, spec)
	return true

func _start() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	# Godot uses clockwise front-facing triangles.
	var n := (c-a).cross(b-a)
	if n.length_squared() < 0.00000001:
		return
	if n.dot(toward) < 0.0:
		var tmp := b
		b = c
		c = tmp
		n = -n
	for v: Vector3 in [a,b,c]:
		st.set_normal(n.normalized())
		st.set_uv(Vector2(v.x + v.y * 0.4, v.z + v.y * 0.4) * 0.35)
		st.add_vertex(v)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	_tri(st,a,b,c,toward)
	_tri(st,a,c,d,toward)

func _finish(parent: Node3D, st: SurfaceTool) -> void:
	var mesh := st.commit()
	if mesh == null:
		return
	var vis := MeshInstance3D.new()
	vis.mesh = mesh
	vis.material_override = MAT
	parent.add_child(vis)
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = false
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)

func _transition(parent: Node3D, spec: Dictionary) -> void:
	var radius := float(spec.radius)
	var vert := float(spec.vert)
	var half_flat := float(spec.get("flat", 0.0)) * 0.5
	var width := float(spec.width)
	var deck := float(spec.deck)
	var steps := maxi(32, ceili(radius * PI * 0.5 / 0.18))
	var arc := PackedVector2Array()
	for i in range(steps+1):
		var angle := PI * 0.5 * float(i) / float(steps)
		arc.append(Vector2(half_flat + radius * sin(angle), radius * (1.0-cos(angle))))
	arc.append(Vector2(half_flat+radius,radius+vert))
	var profile := PackedVector2Array()
	if str(spec.kind) == "halfpipe":
		profile.append(Vector2(-half_flat-radius-deck,radius+vert))
		for i in range(arc.size()-1,-1,-1):
			profile.append(Vector2(-arc[i].x,arc[i].y))
	else:
		profile.append(Vector2(-5.0,0.0))
	for p: Vector2 in arc:
		profile.append(p)
	profile.append(Vector2(half_flat+radius+deck,radius+vert))
	var st := _start()
	for i in range(profile.size()-1):
		var a := profile[i]
		var b := profile[i+1]
		var n := Vector3(0,b.x-a.x,a.y-b.y).normalized()
		_quad(st,Vector3(-width/2,a.y,a.x),Vector3(width/2,a.y,a.x),Vector3(width/2,b.y,b.x),Vector3(-width/2,b.y,b.x),n)
	_finish(parent,st)

func _bowl(parent: Node3D, spec: Dictionary) -> void:
	# Open spherical cap: radial tangent reaches 90 degrees at the rim.
	# Raised pocket avoids the existing flat map ground masking the interior.
	var radius := float(spec.radius)
	var vert := float(spec.vert)
	var deck := float(spec.deck)
	var rings := maxi(32, ceili(radius*PI*0.5/0.18))
	var segments := maxi(72, ceili(TAU*radius/0.35))
	var st := _start()
	for j in range(rings+2):
		var a := _bowl_ring(j,rings,radius,vert,deck)
		var b := _bowl_ring(j+1,rings,radius,vert,deck)
		for i in range(segments):
			var u := TAU * float(i) / float(segments)
			var v := TAU * float(i+1) / float(segments)
			var mid := (u+v)*0.5
			var n := Vector3(-cos(mid)*(b.y-a.y),b.x-a.x,-sin(mid)*(b.y-a.y)).normalized()
			_quad(st,_polar(a,u),_polar(a,v),_polar(b,v),_polar(b,u),n)
	_finish(parent,st)

func _bowl_ring(j: int, rings: int, r: float, vert: float, deck: float) -> Vector2:
	if j == rings+1:
		return Vector2(r,r+vert)
	if j == rings+2:
		return Vector2(r+deck,r+vert)
	var a := PI*0.5*float(j)/float(rings)
	return Vector2(r*sin(a),r*(1.0-cos(a)))

func _polar(p: Vector2, a: float) -> Vector3:
	return Vector3(p.x*cos(a),p.y,p.x*sin(a))

func _loop(parent: Node3D, spec: Dictionary) -> void:
	# Lateral exit offset separates the entry and exit at the bottom.
	# Circular test surface only; final loop should use speed-tuned clothoids.
	var r := float(spec.radius)
	var w := float(spec.width)
	var offset := float(spec.offset)
	var st := _start()
	var count := maxi(96,ceili(TAU*r/0.15))
	var prev := Vector3(0,0,-float(spec.approach))
	for i in range(count+2):
		var t := minf(float(i)/float(count),1.0)
		var angle := TAU*t
		var p := Vector3(offset*smoothstep(0.0,1.0,t),r*(1.0-cos(angle)),r*sin(angle))
		if i == count+1:
			p.z = float(spec.exit)
		var mid := TAU * clampf((float(i)-0.5)/float(count),0.0,1.0)
		var n := Vector3(0,cos(mid),-sin(mid))
		if i == count+1:
			n = Vector3.UP
		_quad(st,prev-Vector3.RIGHT*w/2,prev+Vector3.RIGHT*w/2,p+Vector3.RIGHT*w/2,p-Vector3.RIGHT*w/2,n)
		prev = p
	_finish(parent,st)
