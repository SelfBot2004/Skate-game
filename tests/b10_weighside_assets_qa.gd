extends SceneTree
const QA="res://examples/breakwater_r74/BreakwaterR74WeighsideAssetsQA.tscn"
var errors: Array[String] = []
var checks := 0

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok: errors.append(reason)

func _initialize()->void:
	run.call_deferred()

func baseline_shapes(scene:Node3D)->Dictionary:
	var rows:={}
	for body:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		if str(scene.get_path_to(body)).begins_with("B10WeighsideAssets/"):continue
		for shape:CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
			var p:Variant=shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else shape.shape.size if shape.shape is BoxShape3D else shape.shape.get_class()
			var digest:=HashingContext.new()
			digest.start(HashingContext.HASH_SHA256)
			digest.update(var_to_bytes(p))
			rows[str(scene.get_path_to(shape))]=[shape.global_transform,body.collision_layer,digest.finish().hex_encode()]
	return rows

func run()->void:
	var scene:Node3D=load(QA).instantiate()
	var kit:Node3D=scene.get_node("B10WeighsideAssets")
	kit.owner=null
	scene.remove_child(kit)
	root.add_child(scene)
	for i in 8:await physics_frame
	var base:=baseline_shapes(scene)
	var holds:=scene.get_node("Y08ClosedYardHolds")
	var terrain:=scene.get_node("R74Terrain")
	check(terrain.weighbridge_installed,"existing native weighbridge art and deck stay installed")
	check(holds.ready_held and holds.installed.size()==4,"the four native Y08 closures stay installed")
	scene.add_child(kit)
	for i in 8:await physics_frame
	check(kit.installed and kit.placement_count==8,"all eight premade props installed")
	check(kit.get_child_count()==3,"three distinct frontage pockets")
	check(base==baseline_shapes(scene),"preserve every existing collision path transform, layer and shape")
	check(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro owner")
	check(holds.ready_held and holds.installed.size()==4,"Y08 closures unchanged after kit")
	var body_rids:Array[RID]=[]
	var bodies:=kit.find_children("*","StaticBody3D",true,false)
	for body:StaticBody3D in bodies:body_rids.append(body.get_rid())
	var support_probes:=0
	var groups:={}
	var by_source:={}
	for group:Node3D in kit.get_children():
		var group_bound:=AABB()
		var items:={}
		for prop:StaticBody3D in group.get_children():
			var solid:CollisionShape3D=prop.get_child(1)
			var shape:BoxShape3D=solid.shape
			var world_box:=solid.global_transform*AABB(-shape.size*.5,shape.size)
			group_bound=group_bound.merge(world_box) if group_bound.has_volume() else world_box
			var mesh_root:Node3D=prop.get_node("OriginalAssetLOD")
			var source:=mesh_root.scene_file_path
			check(source.begins_with("res://art/bd04/premade_shared/"),"model has exact shared GLB source")
			by_source[source]=by_source.get(source,0)+1
			for m:MeshInstance3D in mesh_root.find_children("*","MeshInstance3D",true,false):
				check(world_box.grow(.0002).encloses(m.global_transform*m.get_aabb()),"model inside tested solid footprint")
			var pos:=solid.global_position
			var up:=pos+Vector3.UP*(shape.size.y*.5+.13)
			var down:=pos-Vector3.UP*(shape.size.y*.5+.13)
			var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up,down,1))
			check(not h.is_empty() and h.collider==prop,"native collision own top hit "+str(prop.name))
			# Exact underlay under centre and corners, ordered from the measured
			# imported box envelope rather than independent catalog sizes.
			var low:=INF
			var high:=-INF
			for a in 3:
				for b in 3:
					var at:=Vector3(lerpf(world_box.position.x,world_box.end.x,float(a)*.5),8.,
						lerpf(world_box.position.z,world_box.end.z,float(b)*.5))
					var old:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*13.,1,body_rids))
					support_probes+=1
					check(not old.is_empty() and str(old.collider.name)=="MacroFormationCollision","original ground only "+str(prop.name))
					if not old.is_empty():
						low=minf(low,old.position.y)
						high=maxf(high,old.position.y)
			check(absf(high-world_box.position.y)<.030 and absf(low-world_box.position.y)<.030,"supported native feet within 30mm")
			items[str(prop.name)]={"source":source,"bounds_xz":[world_box.position.x,world_box.position.z,world_box.end.x,world_box.end.z],
				"bottom":world_box.position.y,"underlay_range_y":[low,high]}
		groups[str(group.name)]={"bounds_xz":[group_bound.position.x,group_bound.position.z,group_bound.end.x,group_bound.end.z],
			"placements":items}
	check(bodies.size()==8 and by_source.size()==3,"exact placement/source count")
	print("WEIGHSIDE_ASSET_QA ",JSON.stringify({"checks":checks,"errors":errors,"retained_collision_shapes":base.size(),
		"unchanged_native_y08_holds":holds.installed.size(),"support_probes":support_probes,
		"sources":by_source,"groups":groups}))
	quit(0 if errors.is_empty() else 1)
