extends Node3D
## Board coordinates: X east, Godot -Z north. Add at map origin.
const W := 98
const H := 96
const TEXTURE := preload("res://art/bd04/bd04_terrain.png")
const HEIGHTS := "res://art/bd04/bd04_terrain.heights"

func build(collision_layer_mask: int = 1) -> void:
	var file := FileAccess.open(HEIGHTS, FileAccess.READ)
	assert(file != null and file.get_length() == W * H * 4, "Missing graded BD-04 terrain")
	if file == null or file.get_length() != W * H * 4:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in H:
		for x in W:
			st.set_uv(Vector2(float(x) / (W-1), float(z) / (H-1)))
			st.add_vertex(Vector3(-100.0 + 2.0*x, file.get_float(), -100.0 + 2.0*z))
	for z in H-1:
		for x in W-1:
			var a := z*W+x
			for i: int in [a, a+1, a+W, a+1, a+W+1, a+W]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mesh := st.commit()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://art/bd04/bd04_pavement.gdshader")
	mat.set_shader_parameter("plan_surface",TEXTURE)
	mat.set_shader_parameter("pavement_detail",preload("res://art/bd04/bd04_pavement_detail.png"))
	var aggregate_on := not OS.get_cmdline_user_args().has("--bd04-flat-asphalt")
	mat.set_shader_parameter("angular_aggregate",preload("res://art/bd04/bd04_angular_aggregate.png"))
	mat.set_shader_parameter("aggregate_enabled",aggregate_on)
	var rich_surface := not OS.get_cmdline_user_args().has("--bd04-lite-surface")
	mat.set_shader_parameter("authored_surface_enabled",rich_surface)
	if rich_surface:
		mat.set_shader_parameter("authored_albedo",load("res://art/bd04/asphalt033/surface_4k.webp"))
		mat.set_shader_parameter("authored_normal_rough",load("res://art/bd04/asphalt033/normal_roughness_4k.webp"))
	mesh.surface_set_material(0,mat)
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.name = "BD04GroundVisual"
	add_child(instance)
	var body := StaticBody3D.new()
	body.name = "BD04SharedRoadTerrain"
	body.collision_layer = collision_layer_mask
	var collider := CollisionShape3D.new()
	collider.shape = mesh.create_trimesh_shape()
	body.add_child(collider)
	add_child(body)
	if aggregate_on:
		_add_curb_chips()

func _add_curb_chips()->void:
	# A welded batch of original loose aggregate where the apron meets the verge.
	# The narrow strips deliberately skip the lowered crossover and the drains.
	var rng:=RandomNumberGenerator.new()
	rng.seed=44023
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var parent:=get_parent()
	for j in 204:
		var x:float=rng.randf_range(14.47,16.87) if j<104 else rng.randf_range(19.18,21.51)
		var z:float=rng.randf_range(58.28,58.36)
		var pos:=Vector3(x,parent.ground_height(x,z),z) if parent.has_method("ground_height") else Vector3(x,0,z)
		var radius:=rng.randf_range(.009,.026)
		var tall:=rng.randf_range(.004,.011)
		var peak:=pos+Vector3(radius*.17,tall,-radius*.16)
		var phase:=rng.randf_range(0,TAU)
		var rim:Array[Vector3]=[]
		for k in 5:
			var theta:=phase+TAU*k/5.0
			var w:=radius*rng.randf_range(.76,1.19)
			rim.append(pos+Vector3(cos(theta)*w,.0018,sin(theta)*w))
		var hue:=Color("555554").lerp(Color("777367"),rng.randf_range(0,.68))
		for k in 5:
			var ink:=hue.lightened(.07*cos(phase+TAU*k/5.0))
			for v:Vector3 in [peak,rim[k],rim[(k+1)%5]]:
				st.set_smooth_group(-1)
				st.set_color(ink)
				st.add_vertex(v)
	st.generate_normals()
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.96
	st.set_material(material)
	var batch:=MeshInstance3D.new()
	batch.name="CurbEdgeAngularAggregate"
	batch.mesh=st.commit()
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	batch.visibility_range_end=12.0
	add_child(batch)
