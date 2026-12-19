extends SceneTree
const Scene := preload("res://examples/breakwater_r74/BreakwaterR74GardenBermQA.tscn")
const Kit := preload("res://examples/breakwater_r74/garden_art/CourtyardEquipmentArtQA.tscn")
const APRON := preload("res://examples/breakwater_r74/garden_art/t12_garden_apron.gd")
const T12 := Rect2(-257.328,16.172,3,10)
const H06 := Rect2(-303,26,39,8)
const B13 := Rect2(-305,4,42,21)

func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var baseline := Scene.instantiate() as Node3D
	var ref = baseline.get_node("R74Terrain")
	ref.show_t12_garden_apron=false
	root.add_child(baseline)
	var reference_ground := ref.get_node("MacroFormationCollision").get_child(0).shape as ConcavePolygonShape3D
	var reference_collider := reference_ground.get_faces()
	var reference_visual: Array = ref.get_node("MacroFormation").mesh.surface_get_arrays(0)
	var reference_berm := (ref.get_node("GardenBermCollision").get_child(0).shape as ConcavePolygonShape3D).get_faces()
	baseline.queue_free()
	await physics_frame
	await physics_frame
	var view := Scene.instantiate() as Node3D
	root.add_child(view)
	await physics_frame
	await physics_frame
	var terrain := view.get_node("R74Terrain") as Node3D
	var surface := terrain.get_node("MacroFormation") as MeshInstance3D
	var collider := terrain.get_node("MacroFormationCollision")
	var shape := collider.get_child(0).shape as ConcavePolygonShape3D
	var berm := terrain.get_node("GardenBermCollision").get_child(0).shape as ConcavePolygonShape3D
	var issues: Array[String] = []
	if surface.mesh.surface_get_arrays(0) != reference_visual or shape.get_faces()!=reference_collider or berm.get_faces()!=reference_berm:
		issues.append("Art modified ground/berm geometry")
	if not surface.material_override is ShaderMaterial or surface.material_override.shader!=APRON.FINISH:
		issues.append("Garden apron shader unbound")
	if APRON.BOUNDS.intersects(T12.grow(2.2)) or APRON.BOUNDS.intersects(H06.grow(1.5)) or APRON.BOUNDS.intersects(B13):
		issues.append("Visual treatment enters a reserve or building")
	var space := view.get_world_3d().direct_space_state
	var probes := 0
	for ix in 11:
		for iz in 22:
			var p := APRON.BOUNDS.position+APRON.BOUNDS.size*Vector2(ix/10.,iz/21.)
			var at := Vector3(p.x,0.,p.y)
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at+Vector3.UP*6.,at-Vector3.UP*6.,1))
			if hit.is_empty() or hit.collider!=collider:
				issues.append("Art not over existing macro: "+str(p))
			probes+=1
	var kit := Kit.instantiate()
	root.add_child(kit)
	await process_frame
	var equipment : Node = kit.get_node("EquipmentUnplaced")
	if equipment.find_children("*","CollisionObject3D",true,false).size()!=0 or not equipment.get_meta("stage_only",false):
		issues.append("Unplaced kit now has physics/placement")
	var tris := 0
	var meshes := 0
	for m: MeshInstance3D in equipment.find_children("*","MeshInstance3D",true,false):
		if m.mesh.get_faces().is_empty():
			issues.append("One of the kit finish batches is empty")
		tris+=m.mesh.get_faces().size()/3
		meshes+=1
	if meshes!=11 or tris<1000 or tris>4200:
		issues.append("Kit batching/triangle count outside goal")
	print(JSON.stringify({"issues":issues,"ground_probes":probes,"macro_unchanged":reference_collider.size()/3,"berm_unchanged":reference_berm.size()/3,"kit_batches":meshes,"kit_triangles":tris,"nearest_T12_reserve_m":T12.position.x-APRON.BOUNDS.end.x}))
	quit(0 if issues.is_empty() else 1)
