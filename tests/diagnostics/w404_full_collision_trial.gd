extends SceneTree
var failures: Array=[]
var checks:=0
var exterior_deltas: Array = []
func _initialize() -> void: run.call_deferred()
func v(p: Array) -> Vector3:return Vector3(p[0],p[1],p[2])
func faces(name_: String, data: Array) -> StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=name_
	body.collision_mask=0
	var shape:=ConcavePolygonShape3D.new()
	var flat:=PackedVector3Array()
	for tri: Array in data:
		for p: Array in tri:flat.append(v(p))
	shape.set_faces(flat)
	var cs:=CollisionShape3D.new()
	cs.shape=shape
	body.add_child(cs)
	root.add_child(body)
	return body
func ray(p: Vector3,a:=.20,b:=-.22,skip:Array[RID]=[]) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*a,p+Vector3.UP*b,1,skip)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)
func check(ok: bool,why: Variant) -> void:
	checks+=1
	if not ok:failures.append(why)

const HOST := "res://examples/breakwater_r74/west_walk/WestFootwayQA.tscn"
const SRC := "res://docs/breakwater-docks/qa/w404-native-join-source.json"
const MACRO_IDS := [13631,13632,13633,14358,14359,14360,14361,14362,14364]

func path_array(p: String) -> Dictionary:
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(p))
	return data if data is Dictionary else {}
func raw_shape(node: Node) -> PackedVector3Array:
	var cs:=node as CollisionShape3D
	var s:=cs.shape as ConcavePolygonShape3D
	if s==null or not cs.global_transform.is_equal_approx(Transform3D.IDENTITY) or s.backface_collision:
		return PackedVector3Array()
	return s.get_faces()
func exact_face(raw: PackedVector3Array, row: Array) -> bool:
	var i:=int(row[0])*3
	return i>=0 and i+2<raw.size() and raw[i]==v(row[1]) and raw[i+1]==v(row[2]) and raw[i+2]==v(row[3])
func edit_faces(cs: CollisionShape3D, changes: Dictionary) -> void:
	var old:=raw_shape(cs)
	var new:=PackedVector3Array()
	for i in range(0,old.size(),3):
		if changes.has(i/3):
			for tri:Array in changes[i/3]:
				for p:Array in tri:new.append(v(p))
		else:
			new.append(old[i]);new.append(old[i+1]);new.append(old[i+2])
	var shape:=ConcavePolygonShape3D.new()
	shape.set_faces(new)
	cs.shape=shape
func cap_inventory(groups: Array) -> Dictionary:
	var q:Dictionary={}
	for group:Node in groups:
		for key: String in group.installed:
			var spec:Dictionary=group.installed[key]
			var b:=spec.get("body") as StaticBody3D
			if b==null:continue
			var c:=b.get_child(0) as CollisionShape3D
			var box:=c.shape as BoxShape3D
			q[key]=[b.get_instance_id(),b.collision_layer,c.disabled,c.global_transform,box.size]
	return q
func witness(p:Vector3) -> Array:
	var x:=ray(p,5.,-3.)
	if x.is_empty():return []
	return [x.collider.get_instance_id(),x.position,x.normal,x.get("face_index",-1),str(x.collider.name)]

func run() -> void:
	var candidate:=OS.get_environment("W404_CANDIDATE")
	var source:=path_array(SRC)
	var data:=path_array(candidate)
	var ids: Array[int] = []
	for id in data.get("macro_touched_face_ids",[]):
		if not (id is int or id is float) or float(id)!=float(int(id)):
			quit(2)
			return
		ids.append(int(id))
	if data.is_empty() or source.is_empty() or ids!=MACRO_IDS:
		printerr("W404 source / candidate unavailable or wrong macro ID set")
		quit(2)
		return
	var sha:=FileAccess.get_sha256(SRC)
	if data.source_sha256!=sha:
		printerr("Exact source payload hash differs")
		quit(2)
		return
	var scene:Node=load(HOST).instantiate()
	root.add_child(scene)
	for i in 36:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("WestFootwayHolds")
	var r:=scene.get_node("RoadBatchHolds")
	var guards:=cap_inventory([h,r])
	var keys:=guards.keys();keys.sort()
	check(t.walk_rejected.is_empty() and t.walk_rows.size()==4 and h.closed_ready and r.closed_ready and keys==data.old_cap_ids,"complete unchanged original initial hold inventory")
	var pending:Dictionary={}
	for arm:String in source.original_arms:
		for part:String in source.original_arms[arm].parts:
			var owner:=t.get_node(arm+part+"/Collision")
			var cs:=owner.get_child(0) as CollisionShape3D
			var raw:=raw_shape(cs)
			var spec:Dictionary=source.original_arms[arm].parts[part]
			check(raw.size()==int(spec.face_count)*3,["old native face count",arm,part])
			var mapping:Dictionary={}
			for row:Array in spec.exact_terminal_faces_world_xyz:
				check(exact_face(raw,row),["old terminal xyz",arm,part,row[0]])
			for row:Array in spec.exact_fade_faces_world_xyz:
				check(exact_face(raw,row),["only old endpoint fade xyz",arm,part,row[0]])
				mapping[int(row[0])]=[]
			pending[cs]=mapping
	var macro:=t.get_node("MacroFormationCollision").get_child(0) as CollisionShape3D
	var raw:=raw_shape(macro)
	check(raw.size()==int(source.local_macro_faces.face_count)*3,"original macro face count")
	var mapping:Dictionary={}
	for row:Array in source.local_macro_faces.faces_world_xyz:
		check(exact_face(raw,row),["literal old macro face",row[0]])
		if int(row[0]) in MACRO_IDS:mapping[int(row[0])]=[]
	check(mapping.size()==MACRO_IDS.size(),"all nine macro source IDs found")
	for row:Array in data.retained_macro_nearby:
		if mapping.has(int(row[0])):mapping[int(row[0])].append(row[1])
	pending[macro]=mapping
	var outside_probes:Dictionary={}
	for x:float in [-443.,-441.,-440.80,-437.2,-436.6,-433.]:
		for z:float in [85.,87.8,88.35,92.2,94.,96.18,96.5,100.]:
			if Rect2(-440.5,88.5,3.75,3.).has_point(Vector2(x,z)) or Rect2(-440.5,91.5,3.,4.5).has_point(Vector2(x,z)):
				continue
			var p:=Vector3(x,1.115,z)
			outside_probes[p]=witness(p)
	# 43 native roads with three points each, same original first-hit signatures.
	for row:Dictionary in t.road_rows:
		var id:String=row.id
		var at:float=lerpf(row.start_m,row.end_m,.53)
		var p:Vector3=t.batch_center_at(id,at)
		var axis:Vector2=t.batch_right_at(id,at)
		for u:float in [-.2,0.,.2]:
			var q:=Vector3(p.x+axis.x*u,t.batch_surface_y(id,at,u),p.z+axis.y*u)
			outside_probes[q]=witness(q)
	if not failures.is_empty():
		print("W404_FULL_PREINSTALL_REJECT "+JSON.stringify(failures.slice(0,32)))
		quit(3)
		return
	var uncut_control := OS.get_environment("W404_UNCUT_ONLY")=="1"
	if uncut_control:
		edit_faces(macro,{})
	else:
		for cs: CollisionShape3D in pending:edit_faces(cs,pending[cs])
		for key: String in data.faces:faces(key,data.faces[key])
	for i in 10:await physics_frame
	if uncut_control: check(raw_shape(macro)==raw,"entire native macro vertex sequence still exact")
	check(cap_inventory([h,r])==guards,"all 94 original physical caps/instances exact")
	for p:Vector3 in outside_probes:
		var before: Array=outside_probes[p]
		var after:=witness(p)
		var same: bool = before.slice(0,3)==after.slice(0,3)
		check(same,["old exterior first hit exact",str(p)])
		if not same:
			var delta: Dictionary={"at_xz":[p.x,p.z],"before_owner":before[4] if before.size()==5 else null,
				"after_owner":after[4] if after.size()==5 else null}
			if before.size()==5 and after.size()==5:
				delta.merge({"before_face_index":before[3],"after_face_index":after[3],
					"shift_mm":(before[1] as Vector3).distance_to(after[1])*1000.,
					"normal_distance":(before[2] as Vector3).distance_to(after[2]),
					"same_owner_instance":before[0]==after[0]},true)
			exterior_deltas.append(delta)
	if uncut_control:
		print("W404_UNCUT_MACRO_CONTROL "+JSON.stringify({"checks":checks,"failure_count":failures.size(),"failures":failures.slice(0,30),
			"outside_probes":outside_probes.size(),"exterior_deltas":exterior_deltas,"old_caps_kept":guards.size(),
			"same_order_input_faces":raw.size()/3,"scope":"bit-identical original macro resource reconstruction only; no candidate installed or released"}))
		quit(int(not failures.is_empty()))
		return
	for arm: int in [0,1]:
		for j in range(1,130):
			var s:float=float(j)/130
			for u:float in [-1.20,-.90,-.60,-.20,0.,.20,.60,.90,1.20]:
				var p:Vector3=Vector3(lerpf(-436.75,-439.-u,s),1.115,90.-u) if arm==0 else Vector3(-439.-u,1.115,lerpf(90.-u,96.,s))
				var hit:=ray(p)
				check(not hit.is_empty() and hit.collider.name=="new_deck",["deck",arm,j,u])
				if not hit.is_empty():check(ray(p,.20,-.22,[hit.rid]).is_empty(),["no stacked support",arm,j,u])
	for idx: int in [0,1]:
		for u:float in [-1.20,-.9,-.4,0.,.4,.9,1.2]:
			for d:float in [-.016,.016]:
				var p:=Vector3(-436.75+d,1.114,90.-u) if idx==0 else Vector3(-439.-u,1.116,96.+d)
				var hit:=ray(p)
				check(not hit.is_empty() and absf(hit.position.y-(1.1121 if idx==0 else 1.116)+.012*u)<.003,["pinned seam",idx,d,u])
	print("W404_FULL_COLLISION_TRIAL "+JSON.stringify({"checks":checks,"failure_count":failures.size(),"failures":failures.slice(0,30),
		"outside_probes":outside_probes.size(),"exterior_deltas":exterior_deltas,"old_caps_kept":guards.size(),"owners_mutated_in_scratch_only":pending.size(),
		"scope":"opt-in process-only collision; original files/visuals untouched, all panels installed, no traversal or credit"}))
	quit(int(not failures.is_empty()))
