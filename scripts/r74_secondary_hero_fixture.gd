extends Node3D
## Isolated construction surfaces. No live map or physics modifications.
## All ground datums provisional; excavations require matching terrain cuts.
func _ready() -> void:
	_basin("H03",Vector3(-194,0.709,194),32,28,6,12)
	_basin("H03D",Vector3(-464,1.084,193),17,43,6,10)
	_loading()
	_canyon()
	_ship()
	_roof()

func _mesh(parent: Node3D, id: String, vertices: PackedVector3Array, color: Color) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices:
		st.set_uv(Vector2(v.x,v.z)*0.25)
		st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(0,mat)
	var body := StaticBody3D.new()
	body.name = id
	parent.add_child(body)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var col := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	col.shape = shape
	body.add_child(col)

func _group(id: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = id
	n.position = pos
	add_child(n)
	return n

func _quad(out: PackedVector3Array, a: Vector3,b: Vector3,c: Vector3,d: Vector3) -> void:
	out.append_array(PackedVector3Array([a,b,c,b,d,c]))

func _box(parent: Node3D,id: String,pos: Vector3,size: Vector3,color: Color) -> void:
	var body := StaticBody3D.new()
	body.name = id
	body.position = pos
	parent.add_child(body)
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

func _basin(id: String,pos: Vector3,rx: float,rz: float,depth: float,run: float) -> void:
	var n := _group(id,pos)
	var verts := PackedVector3Array()
	# Elliptical radial prototype: smooth floor and rim; not final R5 pocket/R4 walls.
	var rings: int = 64
	var sides: int = 160
	for i in rings:
		for j in sides:
			var a := _basin_point(float(i)/rings,TAU*j/sides,rx,rz,depth,run)
			var b := _basin_point(float(i)/rings,TAU*(j+1)/sides,rx,rz,depth,run)
			var c := _basin_point(float(i+1)/rings,TAU*j/sides,rx,rz,depth,run)
			var d := _basin_point(float(i+1)/rings,TAU*(j+1)/sides,rx,rz,depth,run)
			if i == 0:
				verts.append_array(PackedVector3Array([a,d,c]))
			else:
				_quad(verts,a,b,c,d)
	_mesh(n,"BasinSurface",verts,Color("92938e"))

func _basin_point(r: float,t: float,rx: float,rz: float,depth: float,run: float) -> Vector3:
	var radial := Vector2(rx*cos(t),rz*sin(t))
	var u := clampf(1.0-(1.0-r)*radial.length()/run,0,1)
	# Shallower long-axis exits; retain full depth at centre.
	var exit_weight := pow(absf(sin(t)),12)
	var eased := lerpf((1-cos(PI*u))*0.5,r*r*(3-2*r),exit_weight)
	return Vector3(radial.x*r,-depth*(1-eased),radial.y*r)

func _strip(parent: Node3D,id: String,width: float,profile: Array[Vector2],color: Color) -> void:
	var verts := PackedVector3Array()
	for i in range(profile.size()-1):
		var a := profile[i]
		var b := profile[i+1]
		_quad(verts,Vector3(-width/2,a.y,a.x),Vector3(width/2,a.y,a.x),Vector3(-width/2,b.y,b.x),Vector3(width/2,b.y,b.x))
	_mesh(parent,id,verts,color)

func _loading() -> void:
	var n := _group("H06",Vector3(-283.5,0,30))
	n.rotation_degrees.y = 90
	var profile: Array[Vector2] = [Vector2(-19.5,0),Vector2(-13.5,1.2),Vector2(13.5,1.2),Vector2(19.5,0)]
	_strip(n,"ContinuousLoadingPlinth",6,profile,Color("aaa59b"))
	_box(n,"RetainingCore",Vector3(0,0.55,0),Vector3(6,1.1,27),Color("827b70"))
	_box(n,"ManualLedge",Vector3(2.5,1.35,0),Vector3(0.6,0.3,8),Color("777b7c"))

func _canyon() -> void:
	var n := _group("H07",Vector3(-186,0,274))
	var profile: Array[Vector2] = [Vector2(-35,0),Vector2(-29,0),Vector2(-13,2.6),Vector2(-9,2.6),Vector2(7,5.2),Vector2(12,5.2),Vector2(29,0),Vector2(35,0)]
	_strip(n,"TerracedDeck",8,profile,Color("888e91"))
	for z in [-9.0,7.0,12.0]:
		var h: float = 2.6 if z < 0 else 5.2
		for x in [-3.5,3.5]:
			_box(n,"Support",Vector3(x,h/2-0.15,z),Vector3(0.35,h-0.3,0.35),Color("4e5a60"))
	for x in [-15.0,15.0]:
		for z in [-18.0,0.0,18.0]:
			_box(n,"ContainerProxy",Vector3(x,1.3,z),Vector3(2.44,2.6,12.2),Color("78624f"))

func _ship() -> void:
	var n := _group("H04",Vector3(-20,3.5,224))
	var outline := PackedVector2Array([Vector2(0,-55),Vector2(7,-49),Vector2(10,-38),Vector2(10,43),Vector2(7,55),Vector2(-7,55),Vector2(-10,43),Vector2(-10,-38),Vector2(-7,-49)])
	var verts := PackedVector3Array()
	var indices := Geometry2D.triangulate_polygon(outline)
	for i in indices:
		var p := outline[i]
		verts.append(Vector3(p.x,0,p.y))
	_mesh(n,"Deck",verts,Color("777e80"))
	var hull := PackedVector3Array()
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i+1)%outline.size()]
		_quad(hull,Vector3(a.x,0,a.y),Vector3(b.x,0,b.y),Vector3(a.x*0.75,-8,a.y*0.94),Vector3(b.x*0.75,-8,b.y*0.94))
	_mesh(n,"TaperedHullShell",hull,Color("414b51"))
	_box(n,"AftAccommodation",Vector3(2,3,45),Vector3(12,6,12),Color("c2c2b8"))
	_box(n,"BowMachineryProxy",Vector3(2,0.8,-39),Vector3(6,1.6,5),Color("515a60"))

func _roof() -> void:
	var n := _group("H05",Vector3(-273,10,58))
	_box(n,"IndependentDeck",Vector3(0,-0.25,0),Vector3(58,0.5,40),Color("92928c"))
	_box(n,"ManualPad",Vector3(0,0.2,0),Vector3(8,0.4,2),Color("a5a39a"))
	var profile: Array[Vector2] = [Vector2(-4,0),Vector2(-2,0),Vector2(2,1.0),Vector2(4,1.0)]
	var bank := _group("RoofBank",Vector3(-289,10,58))
	_strip(bank,"Bank",4,profile,Color("aaa9a0"))
