extends Node3D
## S21 walk-up structure. X east / -Z north. Off-board collision is the
## smooth ramp surface beneath the stair-tread markings; no teleport.
const WEST := -96.0
const MID := -93.5
const EAST := -91.0
const SOUTH := 72.0
const BOTTOM := 70.45
const TOP := 64.60
const NORTH := 63.0
const ENTRY_Y := 0.035
const STEP_RISE := (15.0 - ENTRY_Y) / 8.0

func build() -> void:
	var surface := SurfaceTool.new()
	var safety := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	safety.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var westbound := i % 2 == 0
		var lo := WEST if westbound else MID
		var hi := MID if westbound else EAST
		var a := BOTTOM if westbound else TOP
		var b := TOP if westbound else BOTTOM
		var y0 := ENTRY_Y + i * STEP_RISE
		var y1 := y0 + STEP_RISE
		for j in 11:
			var f0 := float(j)/11.0
			var f1 := float(j+1)/11.0
			var strip := lerpf(f0,f1,0.09)
			_deck(surface,lo,hi,lerpf(a,b,f0),lerpf(a,b,strip),lerpf(y0,y1,f0),lerpf(y0,y1,strip),Color("96a2a1"))
			_deck(surface,lo,hi,lerpf(a,b,strip),lerpf(a,b,f1),lerpf(y0,y1,strip),lerpf(y0,y1,f1),Color("46545c"))
		for x in [lo+0.035,hi-0.035]:
			_guard(safety,Vector3(x,y0,a),Vector3(x,y1,b))
		var landing_edge := NORTH if westbound else SOUTH
		var landing_line := TOP if westbound else BOTTOM
		var finish_x := -90.0 if i == 7 else EAST
		_deck(surface,WEST,finish_x,landing_line,landing_edge,y1,y1,Color("586970"))
		_guard(safety,Vector3(WEST,y1,landing_edge-0.02*signf(landing_edge-landing_line)),Vector3(finish_x,y1,landing_edge-0.02*signf(landing_edge-landing_line)))
		_guard(safety,Vector3(WEST+0.035,y1,landing_edge),Vector3(WEST+0.035,y1,landing_line))
		if i != 7:
			_guard(safety,Vector3(EAST-0.035,y1,landing_edge),Vector3(EAST-0.035,y1,landing_line))
		else:
			_guard(safety,Vector3(EAST-0.035,y1,landing_line),Vector3(-90.0,y1,landing_line))
	_deck(surface,WEST,MID,BOTTOM,73.0,ENTRY_Y,ENTRY_Y,Color("586970"))
	_flush(surface,"S21Walkup",false)
	_flush(safety,"S21EdgeGuards",true)
	for point in [Vector3(WEST+0.12,7.5,NORTH+0.1), Vector3(WEST+0.12,7.5,SOUTH-0.1), Vector3(EAST-0.12,7.5,NORTH+0.1), Vector3(EAST-0.12,7.5,SOUTH-0.1)]:
		var beam := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.18,15,0.18)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("384958")
		box.material = mat
		beam.mesh = box
		beam.position = point
		add_child(beam)

func _deck(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, col: Color) -> void:
	if z1 < z0:
		_deck(st,x0,x1,z1,z0,y1,y0,col)
		return
	_quad(st,Vector3(x0,y0,z0),Vector3(x1,y0,z0),Vector3(x0,y1,z1),Vector3(x1,y1,z1),col)

func _guard(st: SurfaceTool, a: Vector3, b: Vector3) -> void:
	_quad(st,a,a+Vector3.UP*1.02,b,b+Vector3.UP*1.02,Color("5c6a72"))

func _quad(st: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3, col: Color) -> void:
	for p in [a,b,c,b,d,c]:
		st.set_color(col)
		st.add_vertex(p)

func _flush(st: SurfaceTool, label: String, two_sided: bool) -> void:
	st.generate_normals()
	var mesh := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.93
	if two_sided:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.30
	mesh.surface_set_material(0,mat)
	var v := MeshInstance3D.new()
	v.name = label
	v.mesh = mesh
	add_child(v)
	var b := StaticBody3D.new()
	b.name = label + "Collision"
	var collider := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = two_sided
	collider.shape = shape
	b.add_child(collider)
	add_child(b)
