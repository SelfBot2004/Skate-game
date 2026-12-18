extends Node3D
## Independent R7.4 hero geometry fixture. Not attached to the live map.
## Local datum is zero; integration must supply surveyed formation levels.
const MEGA = preload("res://scripts/bd04_mega_ramp.gd")
const STEP := 0.20

func _ready() -> void:
	var mega = MEGA.new()
	mega.name = "A15"
	mega.position = Vector3(-418.5, 0, 172)
	add_child(mega)
	mega.build()
	var quarter: Array[Vector2] = [Vector2(0,0), Vector2(28,0)]
	_arc(quarter,28,10,2)
	_surface("H01",Vector3(-251,0,176),18,quarter)
	var half: Array[Vector2] = []
	var right: Array[Vector2] = [Vector2(6,0)]
	_arc(right,6,6.5,1.5)
	right.append(Vector2(15.5,8))
	for i in range(right.size()-1,-1,-1):
		half.append(Vector2(-right[i].x,right[i].y))
	half.append_array(right)
	_surface("H02",Vector3(-289,0,199),24,half)

func _arc(points: Array[Vector2], start: float, radius: float, vert: float) -> void:
	var count := ceili(radius * PI * 0.5 / STEP)
	for i in range(1,count+1):
		var t := PI * 0.5 * float(i) / count
		points.append(Vector2(start+radius*sin(t),radius*(1-cos(t))))
	if vert > 0:
		points.append(Vector2(start+radius,radius+vert))

func _surface(id: String, origin: Vector3, width: float, profile: Array[Vector2]) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile.size()-1):
		var p := profile[i]
		var q := profile[i+1]
		var a := Vector3(-width/2,p.y,p.x)
		var b := Vector3(width/2,p.y,p.x)
		var c := Vector3(-width/2,q.y,q.x)
		var d := Vector3(width/2,q.y,q.x)
		for v in [a,b,c,b,d,c]:
			st.set_uv(Vector2(v.x,v.z)*0.25)
			st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("8c9294")
	mat.roughness = 0.86
	mesh.surface_set_material(0,mat)
	var body := StaticBody3D.new()
	body.name = id
	body.position = origin
	add_child(body)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var collider := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	collider.shape = shape
	body.add_child(collider)
