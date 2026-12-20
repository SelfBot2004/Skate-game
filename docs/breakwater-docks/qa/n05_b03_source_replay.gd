extends "res://docs/breakwater-docks/qa/n05_b03_cutter_only_trial.gd"
const WITNESSES := [[-195.991169912303,-37.3719237212998],[-195.027603149414,-36.3965911865234]]
func run()->void:
	var args:=OS.get_cmdline_user_args()
	if Engine.get_version_info().hash!=HASH or Engine.physics_ticks_per_second!=60 or args.size()!=3 or args[0] not in ["export","verify","interior"]:
		quit(2)
		return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[1]))
	var scene:Node3D=(load(MOUNT) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 12:await physics_frame
	var macro:=scene.get_node(MACRO) as StaticBody3D
	var world:=scene.get_world_3d().direct_space_state
	if args[0]=="export":
		var bounds:=Rect2()
		for column:Array in data.rows:
			for row:Array in column:
				for pair:Array in row:
					for xyz:Array in pair:
						var p:=Vector2(xyz[0],xyz[2])
						bounds=Rect2(p,Vector2.ONE*.001) if not bounds.has_area() else bounds.expand(p)
		bounds=bounds.grow(.002)
		var rows:Array=[]
		for tile:CollisionShape3D in macro.find_children("*","CollisionShape3D",true,false):
			if tile.disabled or not tile.shape is ConcavePolygonShape3D:continue
			var faces:PackedVector3Array=tile.shape.get_faces()
			for j in range(0,faces.size(),3):
				var points:Array=[]
				var box:=Rect2()
				for k in 3:
					var p:Vector3=tile.global_transform*faces[j+k]
					box=Rect2(Vector2(p.x,p.z),Vector2.ZERO) if k==0 else box.expand(Vector2(p.x,p.z))
					points.append([p.x,p.y,p.z])
				if bounds.intersects(box,true): rows.append({"tile":str(scene.get_path_to(tile)),"face_index":j/3,"vertices":points})
		var out:=FileAccess.open(args[2],FileAccess.WRITE)
		out.store_string(JSON.stringify(rows)+"\n")
		out.close()
		quit(0 if not rows.is_empty() else 3)
		return
	var plan:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[2]))
	var controls:Array=data.controls
	if controls.size()!=2075:
		quit(2)
		return
	var baseline:Array=[]
	for p:Array in controls:baseline.append(sig(world,scene,p[0],p[1]))
	var old_witness:Array=[]
	for p:Array in WITNESSES:old_witness.append(sig(world,scene,p[0],p[1]))
	var groups:Dictionary={}
	for row:Dictionary in plan.changes:
		if not groups.has(row.tile):groups[row.tile]={}
		if groups[row.tile].has(int(row.face_index)):
			quit(2)
			return
		groups[row.tile][int(row.face_index)]=row
	var consumed:=0
	for path:String in groups:
		var tile:=scene.get_node_or_null(path) as CollisionShape3D
		if tile==null or tile.disabled or not macro.is_ancestor_of(tile) or not tile.shape is ConcavePolygonShape3D:
			quit(3)
			return
		var source:PackedVector3Array=tile.shape.get_faces()
		var inverse:=tile.global_transform.affine_inverse()
		var dest:=PackedVector3Array()
		for j in range(0,source.size(),3):
			var row:Dictionary=groups[path].get(j/3,{})
			if row.is_empty():
				dest.append_array(source.slice(j,j+3))
				continue
			for k in 3:
				if tile.global_transform*source[j+k]!=v(row.vertices[k]):
					printerr("original indexed face changed: ",path," ",j/3)
					quit(3)
					return
			for face:Array in row.new_faces:
				for xyz:Array in face:dest.append(inverse*v(xyz))
			consumed+=1
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=tile.shape.backface_collision
		shape.set_faces(dest)
		tile.shape=shape
	if consumed!=plan.changes.size() or consumed==0:
		quit(3)
		return
	for i in 2:await physics_frame
	var errors:Array=[]
	for i in controls.size():
		var p:Array=controls[i]
		var old:Array=baseline[i]
		var now:=sig(world,scene,p[0],p[1])
		var pass_ray:=now==old
		if now.size()==8 and old.size()==8 and now[0]==old[0]:
			pass_ray=absf(now[1]-old[1])<=.00005
			for k in range(2,5):pass_ray=pass_ray and absf(now[k]-old[k])<=.00005
		if not pass_ray:errors.append([p,old,now])
	var witness_errors:Array=[]
	for i in WITNESSES.size():
		var p:Array=WITNESSES[i]
		var now:=sig(world,scene,p[0],p[1])
		if old_witness[i].is_empty() or old_witness[i][0]!=MACRO or now!=old_witness[i]:
			witness_errors.append([p,old_witness[i],now])
	var interior_errors:Array=[]
	var tested:=0
	if args[0]=="interior" and errors.is_empty() and witness_errors.is_empty():
		if plan.strict_witnesses.size()!=9172:
			quit(2)
			return
		for w:Array in plan.strict_witnesses:
			var hit:=sig(world,scene,w[3][0],w[3][1])
			tested+=1
			if not hit.is_empty():interior_errors.append([w.slice(0,4),hit])
	print("B03_SOURCE_REPLAY "+JSON.stringify({"mode":args[0],"exterior_controls":controls.size(),"exact_witnesses":2,"source_faces_replaced":consumed,"source_tiles_replaced":groups.size(),"exterior_errors":errors,"witness_errors":witness_errors,"interior_probes":tested,"interior_errors":interior_errors}))
	quit(0 if errors.is_empty() and witness_errors.is_empty() and interior_errors.is_empty() else 1)
