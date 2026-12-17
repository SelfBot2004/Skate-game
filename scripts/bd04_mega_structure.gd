extends Node3D
## Steel web, bearing seats and S21 stair enclosure; visual-only.
const Ramp = preload("res://scripts/bd04_mega_ramp.gd")
const Access = preload("res://scripts/bd04_mega_access.gd")
const STEEL := Color("303f48")
const GIRDER := Color("445761")
const PRIMER := Color("8b6045")
const ZINC := Color("879095")
const SAFETY := Color("c09845")
var st := SurfaceTool.new()

func build() -> void:
	# All authored coordinates are site-space (-Z north). The ramp's
	# local X is mirrored by its original 180° placement; silhouette is symmetric.
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_ramp_structure()
	_access_structure()
	st.generate_normals()
	var mesh := st.commit()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.88
	mesh.surface_set_material(0,paint)
	var v := MeshInstance3D.new()
	v.name = "S10_S21_BatchedSteelwork"
	v.mesh = mesh
	v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(v)

func _ramp_structure() -> void:
	for chain: float in [-68.0,-59.0,-52.0,-46.0,-24.0,-15.0]:
		var h := Ramp.profile(chain)-0.31
		if h <= 0.34: continue
		var z := -chain
		for x: float in [-87,-71]:
			_i_beam(Vector3(x,0.10,z),Vector3(x,h,z),0.56,0.48)
			_box_at(Vector3(x,0.07,z),Basis.IDENTITY,Vector3(0.94,0.14,0.86),Color("697071"))
			_box_at(Vector3(x,h-0.24,z),Basis.IDENTITY,Vector3(0.80,0.54,0.55),PRIMER)
			for flip: float in [-1,1]:
				for dz: float in [-0.18,0.18]:
					_box_at(Vector3(x+flip*0.30,h-0.22,z+dz),Basis.IDENTITY,Vector3(0.065,0.08,0.085),ZINC)
		_i_beam(Vector3(-88.8,h-0.21,z),Vector3(-69.2,h-0.21,z),0.6,0.59)
		if h > 2.0:
			for x: float in [-87,-71]:
				var inward := 1.0 if x < -79 else -1.0
				_beam(Vector3(x,h-1.65,z),Vector3(x+1.75*inward,h-0.25,z),0.16,0.19,PRIMER)
	for z in range(-67,-40,2):
		var za := float(z)
		var zb := float(z+2)
		for x: float in [-89.63,-68.37]:
			var a := Vector3(x,Ramp.profile(za)-0.11,-za)
			var b := Vector3(x,Ramp.profile(zb)-0.11,-zb)
			_beam(a,b,0.16,0.11,STEEL)
	for x: float in [-87.45,-70.55]:
		for pairs: Vector2 in [Vector2(-68,-59),Vector2(-59,-52)]:
			var h0 := Ramp.profile(pairs.x)-0.68
			var h1 := Ramp.profile(pairs.y)-0.68
			_beam(Vector3(x,0.42,-pairs.x),Vector3(x,h1,-pairs.y),0.20,0.18,PRIMER)
			_beam(Vector3(x,h0,-pairs.x),Vector3(x,0.42,-pairs.y),0.20,0.18,GIRDER)

func _access_structure() -> void:
	for x: float in [-95.88,-91.12]:
		for z: float in [63.12,71.88]:
			_i_beam(Vector3(x,0.09,z),Vector3(x,15.06,z),0.24,0.28)
	for i in 8:
		var y0 := Access.ENTRY_Y + Access.STEP_RISE*float(i)
		var y1 := y0 + Access.STEP_RISE
		var a := Access.BOTTOM if i%2==0 else Access.TOP
		var b := Access.TOP if i%2==0 else Access.BOTTOM
		var left := Access.WEST if i%2==0 else Access.MID
		for x: float in [left+0.036,left+2.464]:
			_beam(Vector3(x,y0-0.10,a),Vector3(x,y1-0.10,b),0.11,0.17,STEEL)
			_beam(Vector3(x,y0+0.99,a),Vector3(x,y1+0.99,b),0.065,0.072,ZINC)
			for u: float in [0.0,0.25,0.50,0.75,1.0]:
				var y := lerpf(y0,y1,u)
				var z := lerpf(a,b,u)
				_beam(Vector3(x,y+0.08,z),Vector3(x,y+0.98,z),0.055,0.055,GIRDER)
		var end_z := 63.035 if i%2==0 else 71.965
		_beam(Vector3(-95.965,y1+0.99,end_z),Vector3(-90.0 if i==7 else -91.035,y1+0.99,end_z),0.075,0.075,SAFETY)
		for x: float in [-95.89,-91.11]:
			_beam(Vector3(x,y1-0.12,end_z),Vector3(x,y1-0.12,b),0.15,0.21,GIRDER)
	for i in 4:
		var y0 := 0.34 + 3.61*float(i)
		var y1 := y0 + 3.53
		var x := -96.065
		_beam(Vector3(x,y0,63.23),Vector3(x,y1,71.77),0.095,0.11,PRIMER)
		_beam(Vector3(x,y1,63.23),Vector3(x,y0,71.77),0.095,0.11,GIRDER)
		_beam(Vector3(x,y1,63.2),Vector3(x,y1,71.8),0.15,0.13,STEEL)

func _i_beam(a: Vector3,b: Vector3, face: float, depth: float) -> void:
	var frame := _orient(a,b)
	var mid := (a+b)*0.5
	var size := a.distance_to(b)
	var flange := minf(depth*0.25,0.115)
	_box_at(mid,frame,Vector3(face*0.34,size,depth-2.0*flange),GIRDER)
	for offset: float in [-1,1]:
		_box_at(mid+frame.z*(depth-flange)*0.5*offset,frame,Vector3(face,size,flange),STEEL)

func _orient(a: Vector3,b: Vector3) -> Basis:
	var y := (b-a).normalized()
	var hint := Vector3.RIGHT if absf(y.dot(Vector3.RIGHT))<0.85 else Vector3.BACK
	var z := hint.cross(y).normalized()
	var x := y.cross(z).normalized()
	return Basis(x,y,z)

func _beam(a: Vector3,b: Vector3,width: float,depth: float,col: Color) -> void:
	_box_at((a+b)*0.5,_orient(a,b),Vector3(width,a.distance_to(b),depth),col)

func _box_at(center: Vector3, frame: Basis, dims: Vector3, color: Color) -> void:
	var p: Array[Vector3] = []
	for factor: Vector3 in [Vector3(-1,-1,-1),Vector3(1,-1,-1),Vector3(-1,1,-1),Vector3(1,1,-1),Vector3(-1,-1,1),Vector3(1,-1,1),Vector3(-1,1,1),Vector3(1,1,1)]:
		p.append(center+frame*(factor*dims*0.5))
	for face: int in [0,1,2,1,3,2, 5,4,7,4,6,7, 4,0,6,0,2,6, 1,5,3,5,7,3, 2,3,6,3,7,6, 4,5,0,5,1,0]:
		st.set_color(color)
		st.add_vertex(p[face])
