extends "res://docs/breakwater-docks/qa/n05_b03_cutter_only_trial.gd"

func run()->void:
	if Engine.get_version_info().hash!=HASH or Engine.physics_ticks_per_second!=60 or OS.get_cmdline_user_args().size()!=1:
		quit(2)
		return
	var scene:Node3D=(load(MOUNT) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 12: await physics_frame
	var macro:=scene.get_node(MACRO) as StaticBody3D
	var world:=scene.get_world_3d().direct_space_state
	var old:=sig(world,scene,-195.991169912303,-37.3719237212998)
	if old.is_empty() or old[0]!=MACRO:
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
	f.store_string(JSON.stringify({"shape":old[5],"tile_faces":faces.size()/3,"selected_faces":rows})+"\n")
	f.close()
	scene.free()
	quit()
