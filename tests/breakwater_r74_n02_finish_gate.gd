extends SceneTree
const Finish := preload("res://examples/breakwater_r74/streets/n02_art/N02AsphaltFinish.tres")
const Indicative := preload("res://examples/breakwater_r74/streets/n02_art/N02IndicativeDashQA.tres")
const View := "res://examples/breakwater_r74/BreakwaterR74N02QA.tscn"
var errors: Array[String]
var count := 0

func _initialize() -> void:
	run.call_deferred()
func check(ok:bool,where:String)->void:
	count+=1
	if not ok: errors.append(where)
func sample(site:Node3D,p:Vector3)->Array:
	var h:=site.get_world_3d().direct_space_state.intersect_ray(
		PhysicsRayQueryParameters3D.create(p+Vector3.UP*2.4,p-Vector3.UP*2.4,1))
	return [] if h.is_empty() else [str(h.collider.get_path()),h.position,h.normal]
func shape_trace(site:Node3D)->Array:
	var out: Array=[]
	for group:CollisionShape3D in site.find_children("*","CollisionShape3D",true,false):
		out.append([group.get_path(),group.shape.get_instance_id(),group.disabled,group.global_transform])
	return out
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var source:=args[0] if not args.is_empty() else View
	var a:=Finish.get_shader_parameter("aggregate_albedo") as Texture2D
	var b:=Finish.get_shader_parameter("aggregate_packed") as Texture2D
	check(Finish.shader!=null and a!=null and b!=null and a.get_width()>=1024 and b.get_width()>=1024,"pinned asphalt source channels")
	check(not Finish.get_shader_parameter("paint_verified_dashes"),"no unverified traffic markings")
	check(Indicative.get_shader_parameter("paint_verified_dashes") and Indicative.shader==Finish.shader,"separate dashed QA material only")
	check(Indicative.get_shader_parameter("hold_a")==Vector2(99.,103.) and Indicative.get_shader_parameter("hold_b").is_equal_approx(Vector2(124.352,128.352)),"registered PC12 and PC37 unpainted windows")
	var first:Vector2=Finish.get_shader_parameter("repair_utility_su")
	var second:Vector2=Finish.get_shader_parameter("repair_edge_su")
	check(absf(first.y)+.4 <3.0 and absf(second.y)+.4 <3.0 and first.distance_to(second)>6.0,"two separated flush repairs inside carriageway only")
	if "--resources-only" in args:
		print(JSON.stringify({"checks":count,"errors":errors,"scope":"Godot native resource load only"})); quit(0 if errors.is_empty() else 1); return
	var packed:=load(source) as PackedScene
	if packed==null:
		print(JSON.stringify({"errors":["missing actual N02 QA scene"]})); quit(1); return
	var site:=packed.instantiate() as Node3D
	root.add_child(site)
	for i in 7: await physics_frame
	var terrain:=site.get_node_or_null("R74Terrain")
	var road:=site.find_child("N02Carriageway",true,false) as MeshInstance3D
	if terrain==null or road==null:
		print(JSON.stringify({"errors":["missing exact surveyed rendered road"]})); quit(1); return
	var bound: Material = road.material_override
	check(bound==Finish or bound==Indicative,"worn asphalt bound to actual QA scene")
	var mesh:=road.mesh
	var mesh_arrays:=mesh.surface_get_arrays(0)
	var uv2: PackedVector2Array=mesh_arrays[Mesh.ARRAY_TEX_UV2] if mesh_arrays[Mesh.ARRAY_TEX_UV2]!=null else PackedVector2Array()
	check(uv2.size()==mesh_arrays[Mesh.ARRAY_VERTEX].size(),"metre station/offset UV2 per exact vertex")
	var min_s:=INF
	var max_s:=-INF
	for p in uv2:
		min_s=minf(min_s,p.x)
		max_s=maxf(max_s,p.x)
	check(first.x-1.15>min_s and second.x+1.0<max_s and max_s-min_s>8.,"fills do not leave sole verified pavement")
	var keep:=shape_trace(site)
	var coords: Array[Vector3]=[]
	var before: Array=[]
	for i in range(61):
		for j in range(23):
			var s:=lerpf(min_s+.09,max_s-.09,float(i)/60.)
			var u:=lerpf(-3.17,3.17,float(j)/22.)
			var spine:Variant=terrain.n02_center_at(s)
			var right:Variant=terrain.n02_right_at(s)
			var centre:=Vector3(spine.x,0.,spine.y) if spine is Vector2 else Vector3(spine)
			var side:=Vector3(right.x,0.,right.y) if right is Vector2 else Vector3(right)
			var pos:=centre+side*u
			pos.y=terrain.n02_surface_y(s,u)
			coords.append(pos)
			var r:=sample(site,pos)
			check(not r.is_empty(),"exact existing floor ray")
			before.append(r)
	road.material_override=null
	await physics_frame
	road.material_override=bound
	await physics_frame
	for i in coords.size():
		check(sample(site,coords[i])==before[i],"exact road surface A/B")
	check(road.mesh==mesh and road.mesh.surface_get_arrays(0)==mesh_arrays,"all visible mesh arrays unchanged")
	check(shape_trace(site)==keep,"all collider records unchanged")
	print(JSON.stringify({"checks":count,"failure_count":errors.size(),"first_errors":errors.slice(0,8),"ray_pairs":coords.size(),"unchanged_shapes":keep.size(),"scope":"private native road visual only; no access approvals"}))
	quit(0 if errors.is_empty() else 1)
