extends SceneTree
## Four closed-yard painted labels and brackets, with exact unchanged floor hits.
const DEFAULT := "res://examples/breakwater_r74/BreakwaterR74FreightDistrictQA.tscn"
var errors: Array[String] = []
var checks := 0
var max_offset_error := 0.0

func _initialize() -> void:
	_run.call_deferred()

func check(condition: bool, detail: String) -> void:
	checks += 1
	if not condition and errors.size()<20:
		errors.append(detail)

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var scene := (load(args[0] if not args.is_empty() else DEFAULT) as PackedScene).instantiate()
	root.add_child(scene)
	await physics_frame
	await physics_frame
	var paint := scene.get_node_or_null("Y04WorkMarkings")
	var yard := scene.get_node("R74Terrain/WorkshopApronSurface") as StaticBody3D
	if paint==null or not paint.installed:
		printerr("Closed Y04 bay marks unavailable")
		quit(2)
		return
	var mesh := paint.get_node("WeatheredStockAndReturnPaint") as MeshInstance3D
	var verts: PackedVector3Array = mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	check(verts.size()>300 and verts.size()%3==0,"mesh proof coverage")
	check(paint.find_children("*","CollisionShape3D",true,false).is_empty(),"paint acquired collision")
	check(paint.find_children("*","MeshInstance3D",true,false).size()==1,"not one compact paint mesh")
	check(paint.rectangles.size()==paint.paint_areas.size() and paint.rectangles.size()>120,"unexpected stencil count")
	var working := Rect2(-121,218,27,24.5)
	var all_old := scene.get_node("WorkshopDressing").find_children("*","StaticBody3D",true,false)
	var mat := mesh.mesh.surface_get_material(0) as ShaderMaterial
	check(mat!=null and mat.shader!=null,"weathered paint resource not assigned")
	var min_clearance := INF
	for pos in paint.rectangles.size():
		var r: Rect2 = paint.rectangles[pos]
		check(not working.intersects(r),"crossed clear work lane")
		min_clearance = minf(min_clearance,r.position.y-working.end.y)
		for body: StaticBody3D in all_old:
			if body.has_meta("survey_rect_xz"):
				check(not r.intersects(body.get_meta("survey_rect_xz")),"paint under inherited prop")
		check(absf(r.get_area()-paint.paint_areas[pos])<.000025,"uncovered paint area")
	for i in range(0,verts.size(),3):
		var c := mesh.to_global((verts[i]+verts[i+1]+verts[i+2])/3.)
		var q := PhysicsRayQueryParameters3D.create(c+Vector3.UP*.017,c-Vector3.UP*.020,1)
		var hit := root.world_3d.direct_space_state.intersect_ray(q)
		if hit.is_empty():
			check(false,"missing support below %s" % c)
		else:
			var err := absf(c.y-hit.position.y-paint.Y_OFFSET)
			max_offset_error = maxf(max_offset_error,err)
			check(hit.collider==yard and err<.00006,"paint disagrees with exact floor at %s" % c)
	print("Y04_WORK_MARKINGS ",JSON.stringify({"checks":checks,"errors":errors,"rectangles":paint.rectangles.size(),
		"triangles":verts.size()/3,"gap_to_work_lane_m":min_clearance,"max_surface_offset_error_mm":max_offset_error*1000.}))
	quit(0 if errors.is_empty() else 1)
