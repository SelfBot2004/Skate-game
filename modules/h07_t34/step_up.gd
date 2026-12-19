extends Node3D
## R7.4 H07/T34 geometry-only fixture; no live map attachment.
const WIDTH := 3.0
const GAP_START := 1.15
const GAP_END := 1.80
const PROFILE_END := 5.5
const STEPS := 24

## Optional closed-preview-only fuller coping. Default fixture stays unchanged.
@export var coped_landing_preview := false

func _ready() -> void:
	var launch: Array[Vector2] = []
	for j in range(STEPS+1):
		var t := float(j)/STEPS
		# Instantaneous gradient starts at zero and ends at ~23 degrees.
		launch.append(Vector2(GAP_START*t,.25*t*t))
	var land := _catch_points()
	land.append(Vector2(3,.35))
	for j in range(1,STEPS+1):
		var t := float(j)/STEPS
		land.append(Vector2(3+2.5*t, .35*(1.-3.*t*t+2.*t*t*t)))
	_surface(launch,"T34Launch",Color("#777978"))
	_surface(land,"T34Landing",Color("#848886"))
	# Gap remains open above the existing pad. Pick a safely rolling ground bypass.
	_face(GAP_START-.025,.146,.05,"T34LaunchFace")
	_face(GAP_END+.025,.323 if coped_landing_preview else .345,.05,"T34CatchFace")

func _catch_points() -> Array[Vector2]:
	if not coped_landing_preview:
		return [Vector2(GAP_END,.35)]
	# Change only the first 0.50 m of the catch. Width, gap, crest and
	# runout stay put; render and collision use identical authored points.
	var points: Array[Vector2] = []
	for i in 11:
		var t := float(i)/10.0
		points.append(Vector2(GAP_END+.50*t,.35-.022*pow(1.0-t,3.0)))
	return points

func _surface(points: Array[Vector2], label: String, color: Color) -> void:
	var ride := PackedVector3Array()
	var facade := PackedVector3Array()
	for i in range(points.size()-1):
		var p := points[i]
		var q := points[i+1]
		var a := Vector3(p.x,p.y,-WIDTH*.5)
		var b := Vector3(q.x,q.y,-WIDTH*.5)
		var c := Vector3(q.x,q.y,WIDTH*.5)
		var d := Vector3(p.x,p.y,WIDTH*.5)
		ride = _quad(ride,a,b,c,d)
		facade = _quad(facade,a,a*Vector3(1,0,1),b*Vector3(1,0,1),b)
		facade = _quad(facade,d,c,c*Vector3(1,0,1),d*Vector3(1,0,1))
	var render := SurfaceTool.new()
	render.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in ride + facade:
		render.set_uv(Vector2(v.x,v.z))
		render.add_vertex(v)
	render.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = label+"Visual"
	mi.mesh = render.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = label
	body.collision_mask = 0
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(ride)
	col.shape = shape
	body.add_child(col)

func _quad(a: PackedVector3Array, p: Vector3, q: Vector3, r: Vector3, s: Vector3) -> PackedVector3Array:
	a.append_array(PackedVector3Array([p,q,r,p,r,s]))
	return a

func _face(x: float,height: float,depth:float,label: String) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = Vector3(x,height*.5,0)
	body.collision_mask = 0
	add_child(body)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(depth,height,WIDTH)
	col.shape = shape
	body.add_child(col)
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#54605c")
	mi.material_override = material
	body.add_child(mi)
