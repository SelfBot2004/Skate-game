extends "res://docs/breakwater-docks/qa/n05_b03_cutter_only_trial.gd"

func run()->void:
	if Engine.get_version_info().hash!=HASH or Engine.physics_ticks_per_second!=60 or OS.get_cmdline_user_args().size()!=1:
		quit(2)
		return
	var scene:Node3D=(load(MOUNT) as PackedScene).instantiate()
	var terrain:=scene.get_node("R74Terrain")
	var props:Dictionary={}
	var prerequisites:Array[Node]=[terrain]
	for prop:Dictionary in terrain.get_property_list():
		if not prop.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or not prop.usage & PROPERTY_USAGE_EDITOR:
			continue
		var value:Variant=terrain.get(prop.name)
		props[prop.name]=value
		if value is NodePath and not value.is_empty():
			var dep:Node=terrain.get_node_or_null(value)
			if dep!=null and dep!=scene:
				while dep.get_parent()!=scene and dep.get_parent()!=null: dep=dep.get_parent()
				if dep.get_parent()==scene: prerequisites.append(dep)
	terrain.set_script(preload("res://docs/breakwater-docks/qa/n05_b03_local_terrain.gd"))
	for k in props: terrain.set(k,props[k])
	scene.set_script(null)
	for child in scene.get_children():
		if not prerequisites.has(child):
			scene.remove_child(child)
			child.free()
	root.add_child(scene)
	for i in 12: await physics_frame
	if not terrain.generated:
		quit(4)
		return
	var world:=scene.get_world_3d().direct_space_state
	var old:=sig(world,scene,-195.991169912303,-37.3719237212998)
	var inside:=sig(world,scene,-195.027603149414,-36.3965911865234)
	if old.is_empty() or old[0]!=MACRO or absf(old[1]-.895266)>0.00005 or inside.is_empty() or inside[0]!=MACRO or absf(inside[1]-.894301414489746)>0.00005:
		printerr("Local source did not match full-host witnesses ",old," / ",inside)
		quit(3)
		return
	var tile:=scene.get_node(old[5]) as CollisionShape3D
	var faces:=PackedVector3Array(tile.shape.get_faces())
	var selected:=Rect2(Vector2(-197.,-39.),Vector2(4.,4.))
	var rows:Array=[]
	for j in range(0,faces.size(),3):
		var xyz:Array=[]
		for k in 3:
			var p:Vector3=tile.global_transform*faces[j+k]
			xyz.append([p.x,p.y,p.z])
		var box:=Rect2(Vector2(xyz[0][0],xyz[0][2]),Vector2.ZERO)
		for p in xyz: box=box.expand(Vector2(p[0],p[2]))
		if selected.intersects(box): rows.append({"face_index":j/3,"vertices":xyz})
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
	f.store_string(JSON.stringify({"shape":old[5],"old_witness":old,"interior_witness":inside,"tile_faces":faces.size()/3,"selected_faces":rows})+"\n")
	f.close()
	scene.free()
	quit()
