extends SceneTree
const MAP := preload("res://examples/breakwater_r74/n08_west_shift/N08WestShiftApproachQA.tscn")
const ID := "N08WestShiftApproach"
const JOINT := preload("res://examples/breakwater_r74/n08_west_shift/N08ContinuousWestShiftQA.tscn")
var failures: Array[String] = []
var checks := 0
func _initialize() -> void: verify.call_deferred()
func ck(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures.append(label)
func verify() -> void:
	var joined := "continuous" in OS.get_cmdline_user_args()
	var scene := (JOINT if joined else MAP).instantiate() as Node3D
	var start := 93.5 if joined else 122.25
	var length := 151.5-start
	root.add_child(scene)
	for i in 9: await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var kit := scene.get_node("RoadBatchHolds")
	ck(terrain.batch_rejected.is_empty(),"Manifest parsing "+str(terrain.batch_rejected))
	ck(terrain.road_rows.size()==(40 if joined else 41) and is_equal_approx(float(terrain.stats.batch_length_m),659.5 if joined else 656.5),"Earlier accepted rows and the exact north corridor length")
	ck(kit.closed_ready and kit.installed.has(ID+"StartHold") and kit.installed.has(ID+"EndHold"),"Native start and end held")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Single macro owner")
	var lamp := scene.get_node("L_N08_05_LocalFurnitureStrip")
	ck(lamp.installed and lamp.assets.size()==1,"Only the local concept lamp installed")
	var pole := lamp.get_node_or_null("L_N08_05") as StaticBody3D
	if pole!=null:
		ck(Vector2(pole.global_position.x,pole.global_position.z).distance_to(Vector2(-158.925,283.99))<.00005,"Exact relocated pole")
		ck(pole.get_child(0) is CollisionShape3D and pole.collision_layer==1,"Solid native pole")
	var space := scene.get_world_3d().direct_space_state
	var excluded: Array[RID]=[]
	for place: String in kit.installed: excluded.append(kit.installed[place].body.get_rid())
	ck(not terrain.batch_center_at(ID,135.).is_equal_approx(Vector3.INF),"Shifted axis emitted")
	var error := 0.
	var floor_rays := 0
	for i in range(roundi(length*4.)):
		var s:=start+(float(i)+.37)*.25
		var c: Vector3=terrain.batch_center_at(ID,s)
		var n: Vector2=terrain.batch_right_at(ID,s)
		for u: float in [-3.58,-2.91,-1.62,0.,1.62,2.91,3.59,3.76,4.21,5.18]:
			var p:=Vector2(c.x,c.z)+n*u
			var y:float=terrain.batch_surface_y(ID,s,u)
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,y+3.,p.y),Vector3(p.x,y-2.,p.y),1,excluded))
			var owner:=str(hit.collider.get_parent().name) if not hit.is_empty() else ""
			var correct:=owner.begins_with(ID)
			ck(correct,"Expected native kerb/asphalt/walk %s %s %s" % [s,u,owner])
			floor_rays+=1
			if correct:
				var delta:=absf(hit.position.y-y)
				error=maxf(error,delta)
				ck(delta<.014,"Native render physics height %s %s" % [s,u])
	if joined:
		ck(not terrain.has_node("NorthN08S09350Carriageway")
			and not kit.installed.has("NorthN08S09350EndHold"),"No previous inner cap or duplicate hard surface")
	var local_old:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-157,6.,283.99),Vector3(-157,-1.,283.99),1,excluded))
	ck(not local_old.is_empty() and local_old.collider != pole,"Original lamp position empty of pole")
	print("N08_WEST_SHIFT_GATE ",JSON.stringify({"checks":checks,"floor_rays":floor_rays,"failures":failures,"hard_contiguous_m":length,"hard_added_m":32.25 if joined else 29.25,"max_ray_delta_m":error}))
	quit(int(not failures.is_empty()))
