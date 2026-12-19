extends Node3D
const BITUMEN := preload("res://examples/breakwater_r74/streets/e02_surface/E02Reinstatement.tres")
const SPANS := [Vector2(52.,79.),Vector2(96.,145.)]
const CASTINGS := Vector2(115.5,3.23)
# Station/offset and half lengths. New repairs intentionally avoid lane centre.
const REPAIRS := [Vector4(60.8,2.08,.8,.34),Vector4(70.0,-2.78,1.65,.50),
	Vector4(130.9,-1.02,.53,.29),Vector4(115.4,3.05,.45,.31)]
var terrain: Node3D

func _ready() -> void:
	terrain = get_parent().get_node_or_null("R74Terrain")
	if terrain == null or terrain.get("e02_installed") != true or terrain.get("e02_spans") != SPANS:
		return
	var roads: Array[MeshInstance3D] = []
	for id in ["E02SouthCarriageway","E02NorthCarriageway"]:
		var road := terrain.get_node_or_null(id) as MeshInstance3D
		if road == null:
			return
		roads.append(road)
	var finish := BITUMEN.duplicate() as ShaderMaterial
	for i in REPAIRS.size():
		finish.set_shader_parameter(["repair_a","repair_b","repair_c","repair_d"][i],REPAIRS[i])
	for r in roads:
		r.material_override = finish
	_disk("SealedStopcock_Frame",.205,.0021,Color("#514b45"),48)
	_disk("SealedStopcock_Joint",.174,.0027,Color("#272522"),48)
	_disk("SealedStopcock_Cap",.160,.0034,Color("#3e3d39"),48)
	var tread := SurfaceTool.new()
	tread.begin(Mesh.PRIMITIVE_TRIANGLES)
	tread.set_material(_metal(Color("#595753")))
	for row in range(-2,3):
		for col in range(-2,3):
			var origin := Vector2(row*.049,col*.046)
			if origin.length()>.125:
				continue
			var d := Vector2(.016,.007)
			var a:=origin-d
			var b:=origin+Vector2(-d.x,d.y)
			var c:=origin+d
			var e:=origin+Vector2(d.x,-d.y)
			_triangle(tread,a,b,c,.004)
			_triangle(tread,a,c,e,.004)
	_emit("CastTread",tread)

func _metal(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.metallic = .53
	mat.roughness = .78
	return mat

func _point(delta: Vector2,lift: float) -> Vector3:
	var su := CASTINGS+delta
	var middle: Vector3 = terrain.e02_center_at(su.x)
	var axis: Vector2 = terrain.e02_right_at(su.x)
	var y: float = terrain.e02_surface_y(su.x,su.y)
	return to_local(terrain.to_global(Vector3(middle.x+axis.x*su.y,y+lift,middle.z+axis.y*su.y)))

func _triangle(st:SurfaceTool,a:Vector2,b:Vector2,c:Vector2,lift:float) -> void:
	var first:=_point(a,lift)
	var second:=_point(b,lift)
	var third:=_point(c,lift)
	if (second-first).cross(third-first).y > 0.:
		var t:=second
		second=third
		third=t
	for point in [first,second,third]:
		st.set_normal(Vector3.UP)
		st.add_vertex(point)

func _disk(label: String,radius:float,lift:float,colour:Color,resolution:int) -> void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_metal(colour))
	for i:int in resolution:
		_triangle(st,Vector2.ZERO,Vector2.from_angle(i*TAU/resolution)*radius,
			Vector2.from_angle((i+1)*TAU/resolution)*radius,lift)
	_emit(label,st)

func _emit(label:String,st:SurfaceTool) -> void:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = st.commit()
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)
