extends SceneTree
const Fit := preload("res://examples/breakwater_r74/weigh_facade/B10WindowFitout.tscn")
const ScenePath := "res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn"
var pass_count:=0
var errors:Array[String]=[]
func _initialize()->void:
	run.call_deferred()
func check(ok:bool,where:String)->void:
	pass_count+=1
	if not ok: errors.append(where)
func inventory(scene:Node3D)->Array:
	var out:Array=[]
	for c:CollisionShape3D in scene.find_children("*","CollisionShape3D",true,false):
		out.append([str(c.get_path()),c.shape.get_instance_id() if c.shape else 0,c.global_transform,c.disabled])
	return out
func native_rays(scene:Node3D)->Array:
	var out:Array=[]
	var plane:=scene.get_world_3d().direct_space_state
	for i in range(37):
		for j in range(19):
			var p:=Vector3(-183.95,lerpf(1.08,3.72,float(j)/18.),lerpf(151.14,162.91,float(i)/36.))
			var h:=plane.intersect_ray(PhysicsRayQueryParameters3D.create(p,p-Vector3.RIGHT*1.91,1))
			out.append([] if h.is_empty() else [str(h.collider.get_path()),h.position,h.normal])
	return out
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var path:=args[0] if not args.is_empty() else ScenePath
	var site:Node3D=(load(path) as PackedScene).instantiate()
	root.add_child(site)
	for i in 12: await physics_frame
	var old:=site.get_node_or_null("B10WindowFitout")
	if old:
		site.remove_child(old);old.queue_free()
		for i in 2: await physics_frame
	var jamb:=site.get_node("R71Architecture/B10/east/LeftJamb")
	var door:=site.get_node("R71Architecture/B10/east/ClosedPreviewDoor")
	var door_mesh:MeshInstance3D
	var old_mesh:MeshInstance3D
	var blocker:CollisionShape3D
	for n in jamb.get_children():
		if n is MeshInstance3D: old_mesh=n
		if n is CollisionShape3D: blocker=n
	for n in door.get_children():
		if n is MeshInstance3D: door_mesh=n
	check(old_mesh.visible and door_mesh.visible, "original east complete")
	var colours:=door_mesh.mesh
	var known:=inventory(site)
	var before:=native_rays(site)
	var art:=Fit.instantiate()
	site.add_child(art)
	for i in 4: await physics_frame
	check(art.fitted and art.work_meshes>=26,"exact original visual component fitted")
	if not art.fitted:
		print(JSON.stringify({"failure_count":errors.size(),"first_errors":errors,"scope":path})); quit(1);return
	check(not old_mesh.visible and door_mesh.visible and door_mesh.mesh==colours,"only target visual jamb replaced")
	check(known==inventory(site),"shape identity, visibility and native collision flags unchanged")
	check(before==native_rays(site),"same exact secure wall and locked door rays")
	var window_ratio:=0.0
	var shape:=blocker.shape as BoxShape3D
	var glass_count:=0
	for n:MeshInstance3D in art.find_children("*","MeshInstance3D",true,false):
		var bb:=n.get_aabb()
		for corner in 8:
			var p:=blocker.to_local(n.to_global(bb.get_endpoint(corner))).abs()
			var room:=shape.size*.5-p
			check(room.x>=-.00006 and room.y>=-.00006 and room.z>=-.00006,"in retained original jamb " + str(n.name))
		if not String(n.name).begins_with("ClosedSafetyPane"): continue
		var material:=n.mesh.material as StandardMaterial3D
		check(material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS and material.albedo_color.a<.60,"native translucent safety glass")
		window_ratio += bb.size.x*bb.size.y
		glass_count+=1
	check(glass_count==2 and window_ratio>1.7,"two real panes and almost 2m2 sightline")
	var sight:=Vector3(-184.4,2.34,159.60)
	var h:=site.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(sight, sight-Vector3.RIGHT*3.,1))
	check(not h.is_empty() and h.collider==jamb,"glass remains physically a closed jamb")
	var parts: int=art.work_meshes
	site.remove_child(art)
	art.queue_free()
	for i in 2: await physics_frame
	check(old_mesh.visible,"turning off optional fit restores old visible jamb")
	print(JSON.stringify({"checks":pass_count,"failure_count":errors.size(),"first_errors":errors.slice(0,8),"visual_mesh_parts":parts,"unchanged_wall_rays":before.size(),"closed_collider_records":known.size(),"glazing_visible_m2":window_ratio,"scope":path}))
	quit(0 if errors.is_empty() else 1)
