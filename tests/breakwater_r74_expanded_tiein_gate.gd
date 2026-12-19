extends SceneTree
var bad: Array[String] = []
var checks := 0
var road_hits := 0
var k3_hits := 0
var side_max := 0.0
var cap_max := 0.0
var grade_max := 0.0
var space: PhysicsDirectSpaceState3D

func _initialize() -> void:
	call_deferred("run")
func check(b: bool,s: String) -> void:
	checks+=1
	if not b: bad.append(s)
func get_y(p: Vector2, mask: int) -> float:
	var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,12,p.y),Vector3(p.x,-12,p.y),mask))
	return INF if found.is_empty() else found.position.y
func change_layer(node: Node, layer: int) -> void:
	if node is StaticBody3D: node.collision_layer=layer
	for c in node.get_children(): change_layer(c,layer)

func run() -> void:
	var scene = load("res://examples/breakwater_r74/BreakwaterR74ExpandedQA.tscn").instantiate()
	root.add_child(scene)
	var r = scene.get_node("Street")
	var t = scene.get_node("R74Terrain")
	check(t.tie_generated,"actual integrated scene")
	if not t.tie_generated:
		print(bad)
		quit(1)
		return
	change_layer(r,2)
	change_layer(t.get_node("StreetUnionFeatherCollision"),4)
	for i in 4:
		await physics_frame
	space = root.world_3d.direct_space_state
	check(t.inner.size() == 11,"one compact street/K3 union polygon")
	for i in 157:
		var s: float = lerpf(r.stations[0]+.003,r.stations[-1]-.003,float(i)/156.0)
		for j in 27:
			var u: float = lerpf(-r.half_width+.003,r.half_width-.003,float(j)/26.0)
			var v: Vector3 = r.sample_position(s,u,0)
			var p := Vector2(v.x,v.z)
			var actual := get_y(p,7)
			var overlap := is_inf(get_y(p,5))
			var expected: float = r.road_height(s,u)
			check(absf(actual-expected)<.002 and overlap,"road grade/overlap at %.4f,%.4f: %s %s"%[s,u,absf(actual-expected),overlap])
			road_hits+=int(absf(actual-expected)<.002 and overlap)
	var range_s: Array = r.schedule.row_connector.active_route_chainage_m
	for i in 67:
		var s: float = lerpf(range_s[0]+0.002,range_s[1]-0.002,float(i)/66)
		for j in 17:
			var width: float = r.schedule.row_connector.width_m
			var u: float = lerpf(-width*.5+.005,width*.5-.005,float(j)/16)
			var projected: Vector3 = r._link_point(s,u)
			var p := Vector2(projected.x,projected.z)
			if r._south_clear(p) < .015: continue
			var height: float = r._link_vertex(p,s).y
			var valid := absf(get_y(p,7)-height)<.002 and is_inf(get_y(p,5))
			check(valid,"K3 path grade/overlap at %.4f,%.4f"%[s,u])
			k3_hits+=int(valid)
	for i in t.inner.size():
		var j: int = (i+1)%t.inner.size()
		var a: Vector2 = t.inner[i]
		var b: Vector2 = t.inner[j]
		var c: Vector2 = t.outer[i]
		var d: Vector2 = t.outer[j]
		var direction := (b-a).normalized()
		var inside := Vector2(-direction.y,direction.x)
		var outward := (d-c).normalized()
		var normal := Vector2(outward.y,-outward.x)
		for s in range(201):
			var f := lerpf(.005,.995,float(s)/200)
			var p := a.lerp(b,f)
			var q := c.lerp(d,f)
			var opposite_p := p+inside*.001
			var opposite_q := q+normal*.001
			p-=inside*.001
			q-=normal*.001
			var low := get_y(opposite_p,2)
			var high := get_y(p,4)
			var delta := absf(low-high)
			var d_outer := absf(get_y(opposite_q,1)-get_y(q,4))
			side_max=maxf(side_max,delta)
			cap_max=maxf(cap_max,d_outer)
			grade_max=maxf(grade_max,absf(high-get_y(q,4))/p.distance_to(q))
			check(delta<.004 and d_outer<.003,"union seam %d f %.4f inner/outer %s %s" %[i,f,delta,d_outer])
			check(is_inf(get_y(opposite_p,5)) and is_inf(get_y(p,3)) and is_inf(get_y(opposite_q,6)) and is_inf(get_y(q,3)),
				"overlap near union seam %d %.4f" % [i,f])
	for p in [Vector2(-195,190),Vector2(-465,200),Vector2(0,220)]:
		check(is_inf(get_y(p,7)),"original H03/H03D and basin remain open")
	var covered := 0
	for i in range(83):
		for j in range(71):
			var p: Vector2 = t.box.position+t.box.size*Vector2((i+.43)/83.,(j+.43)/71.)
			var count: int = int(not is_inf(get_y(p,1)))+int(not is_inf(get_y(p,2)))+int(not is_inf(get_y(p,4)))
			check(count == 1,"expected exactly one district surface at %s, got %s"%[p,count])
			covered+=int(count==1)
	print(JSON.stringify({"checks":checks,"failures":bad.size(),"first_errors":bad.slice(0,20),"road_hits":road_hits,"k3_hits":k3_hits,
		"inner_seam_max_m":side_max,"outer_seam_max_m":cap_max,"max_mean_cross_feather_grade":grade_max,"covered_probes":covered,"stats":t.stats}))
	quit(0 if bad.is_empty() else 1)
