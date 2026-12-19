extends SceneTree
const Details := preload("res://examples/breakwater_r74/district_details/DistrictInspectionMarkers.tscn")
const Default := "res://examples/breakwater_r74/BreakwaterR74WholeDistrictQA.tscn"
var passes := 0
var failures: Array[String] = []
func _initialize() -> void:
	run.call_deferred()
func check(ok:bool,name:String)->void:
	passes+=1
	if not ok: failures.append(name)
func ray(site:Node3D,a:Vector3,b:Vector3)->Dictionary:
	return site.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
func trace(site:Node3D,guards:Array[CollisionShape3D])->Array:
	var store:Array=[]
	for q in guards:
		var box:=q.shape as BoxShape3D
		for i in range(23):
			for j in range(9):
				var p:=Vector3(box.size.x*lerpf(-.46,.46,i/22.),box.size.y*lerpf(-.44,.44,j/8.),0)
				for side:float in [-1.0,1.0]:
					var a:=q.to_global(p+Vector3.BACK*side*(box.size.z*.5+.21))
					var b:=q.to_global(p-Vector3.BACK*side*(box.size.z*.5+.21))
					var h:=ray(site,a,b)
					store.append([] if h.is_empty() else [h.collider.get_path(),h.position,h.normal])
	for r in [[-230.0,178.0],[-230.6,208.0],[-223.2,160.6],[-458.0,-9.0],[-89.0,215.0]]:
		var h:=ray(site,Vector3(r[0],3.,r[1]),Vector3(r[0],-2.,r[1]))
		store.append([] if h.is_empty() else [h.collider.get_path(),h.position,h.normal])
	return store
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var src:=args[0] if not args.is_empty() else Default
	var site:Node3D=(load(src) as PackedScene).instantiate()
	root.add_child(site)
	for i in 3: await physics_frame
	var existing:=site.get_node_or_null("DistrictInspectionMarkers")
	if existing:
		site.remove_child(existing)
		existing.queue_free()
		for i in 2: await physics_frame
	var before:=site.find_children("*","CollisionShape3D",true,false)
	var guards:Array[CollisionShape3D]=[]
	for key in ["H03ClosedPerimeter/HeldPanel_1_10","LU02DispatchDressing/NorthFence","WorkshopDressing/SouthBoundary/Screen04"]:
		var host:=site.get_node_or_null(key)
		if host==null:
			print(JSON.stringify({"failures":["missing surveyed host "+key]})); quit(1); return
		for shape in host.get_children():
			if shape is CollisionShape3D:
				guards.append(shape)
				break
	check(guards.size()==3,"three existing closed blockers")
	var base:=trace(site,guards)
	var new:=Details.instantiate()
	site.add_child(new)
	for i in 3: await physics_frame
	check(new.installed and new.get_child_count()==3,"exact optional guards populated")
	check(new.find_children("*","CollisionObject3D",true,false).is_empty(),"no collider in art")
	check(before==site.find_children("*","CollisionShape3D",true,false),"exact whole district collider identity and count")
	var after:=trace(site,guards)
	var n:=0
	for i in base.size():
		check(not base[i].is_empty() and base[i]==after[i],"exact physical ray pair "+str(i))
		if not base[i].is_empty(): n+=1
	var mesh:=0
	var text_qty:=0
	var gap:=INF
	for holder: Node3D in new.get_children():
		var host:=new.get_node(holder.get_meta("blocker")) as CollisionShape3D
		check(host in guards,"asset bound to previously measured blocker")
		if host==null:continue
		var box:=host.shape as BoxShape3D
		for node:VisualInstance3D in holder.get_children():
			if node is MeshInstance3D: mesh+=1
			else: text_qty+=1
			for corner in 8:
				var inside:=box.size*.5-host.to_local(node.to_global(node.get_aabb().get_endpoint(corner))).abs()
				gap=minf(gap,minf(inside.x,minf(inside.y,inside.z)))
				check(inside.x>0 and inside.y>0 and inside.z>0,"modeled/lettered bounds inside host")
	check(mesh==21 and text_qty==6,"complete three nine-piece marker assemblies")
	print(JSON.stringify({"checks":passes,"failure_count":failures.size(),"first_failures":failures.slice(0,8),"unchanged_native_rays":n,"added_meshes":mesh,"added_labels":text_qty,"contained_margin_mm":gap*1000.0}))
	quit(0 if failures.is_empty() else 1)
