extends SceneTree
## Read-only baseline; no candidate or playable-scene mutation.
const ENTRY := "res://examples/breakwater_r74/e04_p71_approach/EastP71RoadApproachQA.tscn"
const ID := "E04P71Approach"
var failures: Array=[]

func _initialize() -> void:
	run.call_deferred()

func vec(v: Vector3) -> Array: return [v.x,v.y,v.z]
func xz(v: Vector2) -> Array: return [v.x,v.y]
func check(ok: bool, label: String) -> void:
	if not ok: failures.append(label)

func ray(from: Vector3, to: Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(from,to,1)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)

func capture(t: Node3D, suffix: String, end: float) -> Dictionary:
	var view:=t.get_node_or_null(ID+suffix) as MeshInstance3D
	if view==null:
		check(false,"missing view "+suffix)
		return {}
	var arrays:=view.mesh.surface_get_arrays(0)
	var mesh_faces:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV2]
	var body:=view.get_node("Collision") as StaticBody3D
	var shape:CollisionShape3D=body.get_child(0)
	var literal:PackedVector3Array=(shape.shape as ConcavePolygonShape3D).get_faces()
	if mesh_faces!=literal or uv.size()!=literal.size():
		check(false,"literal collider/UV2 alignment "+suffix)
		return {}
	var out:Array=[]
	for i in range(0,literal.size(),3):
		var selected:=true
		for j in 3:
			selected=selected and uv[i+j].x>=14.25 and uv[i+j].x<=end and uv[i+j].y>=2.99
		if selected:
			var row:Array=[]
			for j in 3:
				row.append({"su":xz(uv[i+j]),"xyz":vec(shape.global_transform*literal[i+j])})
			out.append({"face_index":i/3,"vertices":row})
	return {"collision_path":str(body.get_path()),"vertices":literal.size(),"faces":out}

func run() -> void:
	print("J16_P71D_SOURCE_PHASE loading")
	var packed:=load(ENTRY) as PackedScene
	if packed==null:
		quit(2)
		return
	var scene:=packed.instantiate() as Node3D
	print("J16_P71D_SOURCE_PHASE mounting")
	root.add_child(scene)
	for i in 32: await physics_frame
	print("J16_P71D_SOURCE_PHASE ready")
	var t:=scene.get_node("R74Terrain") as Node3D
	var h:=scene.get_node("RoadBatchHolds")
	var row:Dictionary=t._batch_by_id.get(ID,{})
	var cap:Dictionary=h.installed.get(ID+"StartHold",{})
	if row.is_empty() or cap.is_empty():
		print("J16_P71D_NATIVE_SOURCE ",JSON.stringify({"failures":["missing old road or cap"]}))
		quit(1)
		return
	check(h.closed_ready and float(row.start_m)==15.5 and float(cap.terminal)==15.5,"old unmodified scene/closure")
	var fade:=capture(t,"TieInCaps",15.5)
	var foot:=capture(t,"RightFootway",15.75)
	var feather:=capture(t,"RightFeather",15.75)
	check(not fade.get("faces",[]).is_empty() and not foot.get("faces",[]).is_empty() and not feather.get("faces",[]).is_empty(),"original face captures nonempty")
	var support:Array=[]
	for s:float in [8.5,11.75,14.25,14.5,14.75,15.0,15.25,15.5,15.75]:
		var base:Vector3=t.batch_center_at(ID,s)
		var across:Vector2=t.batch_right_at(ID,s)
		for u:float in [3.161,3.60,4.15,4.55,4.959,5.0,5.3,5.609]:
			var p:=base+Vector3(across.x,0.,across.y)*u
			var hit:=ray(p+Vector3.UP*.9,p-Vector3.UP*.3)
			check(not hit.is_empty(),"missing original floor ray s%.3f u%.3f"%[s,u])
			if not hit.is_empty():
				support.append({"su":[s,u],"xyz":vec(hit.position),"normal":vec(hit.normal),"owner":str(hit.collider.get_path()),"face":hit.face_index,"shape":hit.shape})
	var footprint:Array=[]
	for p:Vector2 in cap.footprint: footprint.append(xz(p))
	var cap_body:=cap.body as StaticBody3D
	var stops:=0
	for u:float in [-.44,-.27,0.,.27,.44]:
		var p2:Vector2=cap.xz+cap.axis*float(cap.width)*u
		var c:=Vector3(p2.x,cap.bottom+.65,p2.y)
		var ao:=Vector3(-cap.axis.y,0.,cap.axis.x)*.75
		for sign:float in [-1.,1.]:
			var hit:=ray(c+ao*sign,c-ao*sign)
			check(not hit.is_empty() and hit.collider==cap_body,"original panel ray failed")
			stops+=int(not hit.is_empty() and hit.collider==cap_body)
	var shapes:Array=[]
	for child in cap_body.find_children("*","CollisionShape3D",true,false):
		if child.shape is BoxShape3D:
			shapes.append({"position":vec(child.global_position),"size":vec(child.shape.size),"basis":[vec(child.global_basis.x),vec(child.global_basis.y),vec(child.global_basis.z)]})
	var data={"scope":"UNCHANGED_E04_OPT_IN_HOST_SOURCE_CAPTURE_ONLY","checks_failed":failures.size(),"failures":failures,"fade":fade,"old_positive_walk":foot,"old_positive_verge":feather,"support":support,"cap":{"id":ID+"StartHold","owner":str(cap_body.get_path()),"terminal":cap.terminal,"station":cap.station,"width":cap.width,"bottom":cap.bottom,"terminal_clearance":cap.terminal_clearance,"shape_transforms":shapes,"footprint":footprint,"retained_bidirectional_hits":stops}}
	print("J16_P71D_NATIVE_SOURCE ",JSON.stringify(data,"",true,true))
	quit(int(not failures.is_empty()))
