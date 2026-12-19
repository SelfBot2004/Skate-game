extends SceneTree
const QA := preload("res://examples/breakwater_r74/BreakwaterR74K316NorthQAPreview.tscn")
var checks := 0
var failed: Array[String] = []
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok and failed.size() < 40:
		failed.append(what)

func ray(p: Vector2, layer: int, mask: Array[RID] = []) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,5,p.y),Vector3(p.x,-3,p.y),layer,mask))

func _run() -> void:
	var stage := QA.instantiate()
	root.add_child(stage)
	await physics_frame
	var terrain = stage.get_node("R74Terrain")
	_check(terrain.k316_generated and terrain.t34_generated,"K3-16 + H07 assembled")
	_check(terrain.tie_generated and terrain.generated,"E01 + macro assembled")
	if not terrain.k316_generated:
		print(failed)
		quit(1)
		return
	var site := stage.get_node("StageK316") as Node3D
	terrain.get_node("MacroFormationCollision").collision_layer = 1
	site.get_node("K316Path/Collision").collision_layer = 2
	site.get_node("K316Approach/Collision").collision_layer = 4
	site.get_node("K316Feather/Collision").collision_layer = 8
	site.get_node("BowlClosure").collision_layer = 16
	await physics_frame
	await physics_frame
	space = root.world_3d.direct_space_state

	var box: Rect2 = terrain.cut_bounds
	var path: Rect2 = terrain.paved_bounds
	_check(path.is_equal_approx(Rect2(-231.75,168.0,3.5,49.5)), "explicit 12 m joined path along fixed alignment")
	_check(box.is_equal_approx(Rect2(-233.,166.75,7.,52.0)), "derived 1.25 m north cap")
	var max_former_seam := 0.0
	for ix in 90:
		var x := lerpf(-231.74,-228.26,(float(ix)+.3)/90.)
		var a := ray(Vector2(x,179.999),2)
		var b := ray(Vector2(x,180.001),2)
		var historical := ray(Vector2(x,179.0),2)
		var dz := absf(a.position.y-b.position.y) if not(a.is_empty() or b.is_empty()) else INF
		max_former_seam = maxf(max_former_seam,dz)
		_check(dz<.000005 and not historical.is_empty() and ray(Vector2(x,179.0),8).is_empty() and ray(Vector2(x,179.0),1).is_empty(),"former terminal taper is replaced, not overlaid")
	var hits := 0
	var edge_max := 0.0
	var profile_max := 0.0
	for i in 62:
		for j in 97:
			var p := box.position + box.size*Vector2((i+.384)/62.,(j+.283)/97.)
			var count := 0
			for mask in [1,2,4,8]:
				count += int(not ray(p,mask).is_empty())
			_check(count == 1,"one macro/path/shoulder floor at %s: %d" % [p,count])
			hits += int(count==1)
	for i in 94:
		var z := lerpf(path.position.y+.001,path.end.y-.001,float(i)/93.)
		for x: float in [-231.74,-231,-230,-229,-228.26]:
			var hit := ray(Vector2(x,z),2)
			var delta := absf(hit.position.y-terrain.path_y(x,z)) if not hit.is_empty() else INF
			profile_max = maxf(profile_max,delta)
			_check(delta < .0005,"K3-16 designed grade differs at %s" % Vector2(x,z))
		var west := ray(Vector2(path.position.x-.002,z),8)
		var west_in := ray(Vector2(path.position.x+.002,z),2)
		var east := ray(Vector2(path.end.x+.002,z),4|8)
		var east_in := ray(Vector2(path.end.x-.002,z),2)
		var e0 := absf(west.position.y-west_in.position.y) if not(west.is_empty() or west_in.is_empty()) else INF
		var e1 := absf(east.position.y-east_in.position.y) if not(east.is_empty() or east_in.is_empty()) else INF
		edge_max = maxf(edge_max,maxf(e0,e1))
		_check(e0<.0005 and e1<.0005,"outer path edge weld at %f" % z)
	for i in 70:
		var z := lerpf(box.position.y+.001,box.end.y-.001,float(i)/69.)
		var a := ray(Vector2(box.position.x-.005,z),1)
		var b := ray(Vector2(box.position.x+.005,z),8)
		var delta := absf(a.position.y-b.position.y) if not(a.is_empty() or b.is_empty()) else INF
		edge_max = maxf(edge_max,delta)
		_check(delta<.001,"west macro join at %f"%z)
	for i in 64:
		var x := lerpf(box.position.x+.005,box.end.x-.005,float(i)/63.)
		for end in [[box.position.y,-1.],[box.end.y,1.]]:
			var zi:float = end[0]
			var sign_z:float = end[1]
			var a := ray(Vector2(x,zi+sign_z*.005),1)
			var b := ray(Vector2(x,zi-sign_z*.005),8)
			var delta := absf(a.position.y-b.position.y) if not(a.is_empty() or b.is_empty()) else INF
			edge_max = maxf(edge_max,delta)
			_check(delta<.001,"macro end join at %s" % Vector2(x,zi))
	for z: float in [168.,171.,178.,181.,192.,202.,214.5,215.5,216.,216.5,217.]:
		for y:float in [.85,1.05,1.7]:
			var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-227.,y,z),Vector3(-225.5,y,z),16))
			_check(not h.is_empty() and h.collider == site.get_node("BowlClosure"),"visible west-lip barrier actual collision")
		_check(ray(Vector2(-225.7,z),1|2|4|8).is_empty(),"H03 excavation remains open immediately across guarded lip")
	for p in [Vector2(-195,190),Vector2(-465,200),Vector2(0,220)]:
		_check(ray(p,1|2|4|8).is_empty(),"existing lower excavations and basin unobstructed")
	print("K316_NORTH_GEOMETRY ",JSON.stringify({"checks":checks,"one_surface_columns":hits,"failures":failed,"max_seam_m":edge_max,
		"max_path_error_m":profile_max,"max_former_seam_m":max_former_seam,"length_m":path.size.y,"path_triangles":terrain.stats.k316_paved_triangles,
		"spur_triangles":terrain.stats.k316_approach_triangles,"feather_triangles":terrain.stats.k316_feather_triangles}))
	quit(0 if failed.is_empty() else 1)
