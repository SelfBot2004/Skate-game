extends SceneTree
const MOUNT := "res://examples/breakwater_r74/n06_reprofile/BreakwaterN06ReprofileQA.tscn"
const HASH := "6b1d9928daae3867beddb1110a99468b4b09cf34"
const MACRO := "R74Terrain/MacroFormationCollision"
const OWNER := "N05B03CurvedTrialApron"

func _initialize()->void:
	call_deferred("run")

func sig(world:PhysicsDirectSpaceState3D, scene:Node3D, x:float,z:float, except:Array[RID]=[])->Array:
	var ray := PhysicsRayQueryParameters3D.create(Vector3(x,12.,z),Vector3(x,-8.,z),1,except)
	var hit := world.intersect_ray(ray)
	if hit.is_empty(): return []
	var body:Node=hit.collider
	return [str(scene.get_path_to(body)),hit.position.y,hit.normal.x,hit.normal.y,hit.normal.z]

func v(row:Array)->Vector3:
	return Vector3(row[0],row[1],row[2])

func trim(poly:Array,cuts:Array,terrain:Node)->Array:
	var remains:Array=[poly]
	var altered:=false
	for data:Dictionary in cuts:
		if not data.rect.intersects(terrain._poly_box(poly)):continue
		var next:Array=[]
		for piece:Array in remains:
			if not data.rect.intersects(terrain._poly_box(piece)):
				next.append(piece)
				continue
			var inside:=piece
			var outside:Array=[]
			for k in 4:
				var a:Vector3=data.ring[k]
				var b:Vector3=data.ring[(k+1)%4]
				var extra:Array=terrain._clip_line(inside,a,b,-1.)
				if terrain._has_area(extra):outside.append(extra)
				inside=terrain._clip_line(inside,a,b,1.)
				if inside.size()<3:break
			if terrain._has_area(inside):
				altered=true
				next.append_array(outside)
			else:
				next.append(piece)
		remains=next
	return remains if altered else [poly]

func run()->void:
	if Engine.get_version_info().hash!=HASH or Engine.physics_ticks_per_second!=60 or OS.get_cmdline_user_args().size()!=1:
		printerr("incorrect engine or input");quit(2);return
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var scene:Node3D=(load(MOUNT) as PackedScene).instantiate()
	root.add_child(scene)
	for i in 12:await physics_frame
	var terrain:=scene.get_node("R74Terrain")
	var macro:=scene.get_node(MACRO) as StaticBody3D
	var world:=scene.get_world_3d().direct_space_state
	var all_rect:=Rect2(Vector2(data.slabs[0][0][0],data.slabs[0][0][2]),Vector2.ZERO)
	var cuts:Array=[]
	for row:Array in data.slabs:
		var p:Array=[]
		for xyz:Array in row:
			p.append(v(xyz))
			all_rect=all_rect.expand(Vector2(xyz[0],xyz[2]))
		if not terrain._is_convex(p): p.reverse()
		if not terrain._is_convex(p):
			printerr("curved cut cell not convex in Godot float geometry ", p)
			scene.free();quit(2);return
		cuts.append({"rect":terrain._poly_box(p),"ring":p})
	var faces:=PackedVector3Array()
	var midpoints:=PackedVector3Array()
	for column:Array in data.rows:
		for row:Array in column:
			var a:=v(row[0][0]); var b:=v(row[1][0]); var c:=v(row[0][1]); var d:=v(row[1][1])
			for face in [[a,b,c],[b,d,c]]:
				faces.append_array(PackedVector3Array(face))
				midpoints.append((face[0]+face[1]+face[2])/3.)
	var controls:Array=data.controls
	var before:Array=[]
	for p:Array in controls:before.append(sig(world,scene,p[0],p[1]))
	var original:Dictionary={}
	for q:Vector3 in midpoints:
		var hit:=sig(world,scene,q.x,q.z)
		var owner:String="empty" if hit.is_empty() else hit[0]
		original[owner]=original.get(owner,0)+1
	var changed_triangles:=0
	var changed_tiles:=0
	var absent_unclipped:=0
	for tile:CollisionShape3D in macro.find_children("*","CollisionShape3D",true,false):
		if not tile.shape is ConcavePolygonShape3D:continue
		var source:PackedVector3Array=tile.shape.get_faces()
		var t:=tile.global_transform
		var inv:=t.affine_inverse()
		var dest:=PackedVector3Array()
		var modified:=false
		for j in range(0,source.size(),3):
			var tri:Array=[t*source[j],t*source[j+1],t*source[j+2]]
			var keep:Array=[tri]
			if all_rect.intersects(terrain._poly_box(tri)):keep=trim(tri,cuts,terrain)
			if keep==[tri]:
				dest.append_array([source[j],source[j+1],source[j+2]])
				continue
			modified=true
			changed_triangles+=1
			for poly:Array in keep:
				for k in range(1,poly.size()-1):
					dest.append_array([inv*poly[0],inv*poly[k],inv*poly[k+1]])
		if modified:
			var shape:=ConcavePolygonShape3D.new()
			shape.backface_collision=tile.shape.backface_collision
			shape.set_faces(dest)
			tile.shape=shape
			changed_tiles+=1
	for i in 2:await physics_frame
	# Measure that the patch interior was genuinely removed, instead of merely covering it.
	var residual_behind:Dictionary={}
	for q:Vector3 in midpoints:
		var hit:=sig(world,scene,q.x,q.z)
		if hit.is_empty():absent_unclipped+=1
		else:residual_behind[hit[0]]=residual_behind.get(hit[0],0)+1
	var surf:=ConcavePolygonShape3D.new()
	surf.set_faces(faces)
	var s_node:=CollisionShape3D.new()
	s_node.shape=surf
	var body:=StaticBody3D.new()
	body.name=OWNER
	body.collision_layer=1
	body.collision_mask=0
	body.add_child(s_node)
	scene.add_child(body)
	for i in 3:await physics_frame
	var deltas:Array=[]
	var hist:Array=[]
	for i in controls.size():
		var p:Array=controls[i]
		var now:=sig(world,scene,p[0],p[1])
		# Same ray owner with 0.05 mm and 0.00005 normal tolerance; regenerated
		# coplanar source triangles can legitimately have float reconstruction noise.
		var pass_ray:bool=now==before[i]
		if now.size()==5 and before[i].size()==5 and now[0]==before[i][0]:
			pass_ray=absf(now[1]-before[i][1])<=.00005
			for k in range(2,5):pass_ray=pass_ray and absf(now[k]-before[i][k])<=.00005
		if not pass_ray:deltas.append([p,before[i],now])
		if absf(p[0]+182.)<=.0501 and absf(p[1]+38.)<=.0501:
			hist.append([p,before[i],now])
	var blocked:Dictionary={}
	var max_h:=0.0
	var max_grade:=0.0
	for q:Vector3 in midpoints:
		var hit:=sig(world,scene,q.x,q.z)
		var name0:String="empty" if hit.is_empty() else hit[0]
		if name0!=OWNER:
			blocked[name0]=blocked.get(name0,0)+1
			continue
		max_h=maxf(max_h,absf(hit[1]-q.y))
		max_grade=maxf(max_grade,sqrt(hit[2]*hit[2]+hit[4]*hit[4])/hit[3])
	var candidate_status:=bool(not deltas.is_empty() or not blocked.is_empty() or absent_unclipped!=midpoints.size() or max_h>.001 or max_grade>.05)
	print("N05_CURVED_APRON_NATIVE "+JSON.stringify({"head":"ba81ddba3606844aab0375ad6fc4715ae909824f","engine":Engine.get_version_info(),"scene":MOUNT,"status":"HELD_EXPERIMENT_NOT_GAME_ROUTE",
		"pinned_survey":data.plan,"all_centroids":midpoints.size(),"original_owners":original,"clipped_macro_tiles":changed_tiles,"clipped_old_macro_triangles":changed_triangles,
		"empty_after_local_clip":absent_unclipped,"remaining_other_floor_after_clip":residual_behind,"after_apron_unexpected_owners":blocked,
		"max_apron_height_error_m":max_h,"peak_native_resultant_grade_percent":100.*max_grade,
		"protected_controls":controls.size(),"protected_mismatch_count":deltas.size(),"protected_mismatch_examples":deltas.slice(0,20),"historical_column":hist,"exact_native_gate":not candidate_status}))
	scene.free()
	quit(1 if candidate_status else 0)
