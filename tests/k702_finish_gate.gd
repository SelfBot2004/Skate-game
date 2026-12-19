extends SceneTree
const ENTRY := preload("res://examples/breakwater_r74/k702_finish/K702FinishQA.tscn")
var failures:= []
var checks:=0

func _initialize() -> void:
	run.call_deferred()

func check(ok:bool, spec:Variant) -> void:
	checks+=1
	if not ok: failures.append(spec)

func run() -> void:
	var scene:=ENTRY.instantiate()
	root.add_child(scene)
	for i in 20: await physics_frame
	var t:=scene.get_node("R74Terrain")
	var f:=scene.get_node("SurveyAxisFinish")
	var holds:=scene.get_node("WestFootwayHolds")
	check(f.replaced.size()==3 and t.walk_rejected.is_empty(),"three materials and no rejected paths")
	check(holds.closed_ready and holds.installed.size()==10,"unchanged footway holds")
	check(scene.get_node("RoadBatchHolds").installed.size()==86,"unchanged road holds")
	var row: Dictionary=t.walk_rows["K702BasinPromenade"]
	var switched:=0
	var previous:=0
	for c: Node in t.get_children():
		if not c is MeshInstance3D: continue
		var view:=c as MeshInstance3D
		var mat:=view.material_override as ShaderMaterial
		if mat==null: continue
		if mat.shader==f.FINISH:
			switched+=1
			check(String(view.name) in f.replaced,["override scope",view.name])
			var mesh_arrays:=view.mesh.surface_get_arrays(0)
			var uv:PackedVector2Array=mesh_arrays[Mesh.ARRAY_TEX_UV2]
			check(uv.size()==mesh_arrays[Mesh.ARRAY_VERTEX].size() and uv.size()>100,["native survey UV2",view.name])
			check(Array(uv).all(func(p:Vector2):return p.x>=162.999 and p.x<=225.001 and absf(p.y)<=1.87501),["witness bounds",view.name])
			var body:=view.get_node_or_null("Collision") as StaticBody3D
			var collision:=body.get_child(0) as CollisionShape3D if body!=null and body.get_child_count()==1 else null
			var native:PackedVector3Array=collision.shape.get_faces() if collision!=null and collision.shape is ConcavePolygonShape3D else PackedVector3Array()
			var region:=String(view.name).trim_prefix("K702BasinPromenade")
			check(native==row.pieces[region].faces,["exact same physical triangles",view.name])
			check(mat.get_shader_parameter("concrete_albedo")!=null,["bound concrete scan",view.name])
		elif mat.shader==f.OLD:
			previous+=1
	check(switched==3 and previous==22,["material counts",switched,previous])
	for s:float in [165.13,170.41,183.29,192.78,202.62,218.81,222.07]:
		for u:float in [-1.81,-1.58,-.50,0.,.50,1.58,1.81]:
			var point:Vector3=t.walk_point(row,s,u)
			var q:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*.07,point-Vector3.UP*.06,1)
			q.hit_back_faces=false
			var hit:=root.world_3d.direct_space_state.intersect_ray(q)
			check(not hit.is_empty() and String(hit.collider.get_parent().name) in f.replaced and absf(hit.position.y-point.y)<=.008,["mounted unchanged collision",s,u])
	print("K702_FINISH ", JSON.stringify({"checks":checks,"failure_count":failures.size(),"failures":failures,"changed_materials":switched,"original_finish_materials":previous,"new_route_metres":0.0,"android_tested":false}))
	quit(int(not failures.is_empty()))
