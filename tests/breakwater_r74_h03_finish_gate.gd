extends SceneTree
const Concrete := preload("res://examples/breakwater_r74/h03_art/H03BowlFinish.tres")
const Coping := preload("res://examples/breakwater_r74/h03_art/H03CopingFinish.tres")
const DefaultScene := "res://examples/breakwater_r74/BreakwaterR74H03BowlQA.tscn"
var checks := 0
var issues: Array[String] = []
func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, info: String) -> void:
	checks += 1
	if not ok: issues.append(info)

func query(scene: Node3D, p: Vector2) -> Array:
	var a := Vector3(p.x,8.,p.y)
	var b := Vector3(p.x,-8.,p.y)
	var r := scene.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(a,b,1))
	return [str(r.collider.get_path()),r.position,r.normal] if not r.is_empty() else []

func inventory(scene: Node3D) -> Array:
	var present: Array = []
	for collider:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		var shape := collider.shape
		present.append([str(collider.get_path()),shape.get_instance_id() if shape else 0,collider.global_transform,collider.disabled])
	return present

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if not args.is_empty() else DefaultScene
	check(Concrete is ShaderMaterial and Concrete.shader!=null and Coping.shader==Concrete.shader,"native resources load")
	check(not Concrete.get_shader_parameter("finish_class_coping") and not Concrete.get_shader_parameter("enable_vertex_coping"),"no invented coping on unmarked floor")
	check(Coping.get_shader_parameter("finish_class_coping"),"opt-in coping material only")
	var datum: Vector4 = Concrete.get_shader_parameter("east_datum_bounds")
	check(Concrete.get_shader_parameter("paint_east_inspection_datum") and not Coping.get_shader_parameter("paint_east_inspection_datum"),"inspection pigment only on poured concrete")
	check(is_equal_approx(datum.x,-164.181) and is_equal_approx(datum.z,-164.119) and datum.y==189 and datum.w==199 and datum.z < -162.0,"exact reviewed far-east 62 mm pigment datum")
	for slot in ["aggregate_scan","weathered_metal_scan"]:
		var tex:=Concrete.get_shader_parameter(slot) as Texture2D
		check(tex!=null and tex.get_width()>=1024 and tex.get_height()>=1024,"credited texture embedded: "+slot)
	if "--resources-only" in args:
		print(JSON.stringify({"checks":checks,"failures":issues,"scope":"material resources only; no GPU evidence"}))
		quit(0 if issues.is_empty() else 1)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		print(JSON.stringify({"checks":checks,"failures":["missing H03 scene"],"scope":path}))
		quit(1)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	for n in 3: await physics_frame
	var bowl:=scene.get_node_or_null("R74Terrain/H03Bowl") as MeshInstance3D
	if bowl == null:
		print(JSON.stringify({"checks":checks,"failures":["missing actual H03Bowl mesh"],"scope":path}))
		quit(1)
		return
	check(bowl.material_override == Concrete,"wear finish bound at actual user entry")
	var original := bowl.mesh
	var geometry := original.surface_get_arrays(0)
	var shape_before := inventory(scene)
	var floor_samples: Array = []
	var p_data: PackedVector2Array = []
	for i in range(36):
		for j in range(33):
			p_data.append(Vector2(-226 + 64.0*(i+.51)/36.,166 + 56.0*(j+.52)/33.))
	for p in p_data:
		var hit:=query(scene,p)
		check(not hit.is_empty(),"valid exact bowl or apron floor")
		floor_samples.append(hit)
	bowl.material_override = null
	await physics_frame
	bowl.material_override = Concrete
	await physics_frame
	check(bowl.mesh == original and bowl.mesh.surface_get_arrays(0)==geometry,"mesh vertex, index and all source arrays unchanged")
	check(inventory(scene)==shape_before,"no new or replaced collision shapes")
	for i in p_data.size():
		check(query(scene,p_data[i])==floor_samples[i],"exact native floor trace")
	print(JSON.stringify({"checks":checks,"failures":issues.slice(0,8),"failure_count":issues.size(),"ray_pairs":floor_samples.size(),"preserved_shapes":shape_before.size(),"scope":path}))
	quit(0 if issues.is_empty() else 1)
