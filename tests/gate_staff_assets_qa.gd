extends SceneTree
const QA="res://examples/breakwater_r74/BreakwaterR74GateStaffAssetsQA.tscn"
var errors: Array[String] = []
var checks := 0

func check(ok:bool,reason:String)->void:
	checks+=1
	if not ok: errors.append(reason)

func _initialize()->void:
	run.call_deferred()

func col_signature(key:Node)->Dictionary:
	var bodies:={}
	for b:StaticBody3D in key.find_children("*","StaticBody3D",true,false):
		if "GateStaffStreetscape" in str(key.get_path_to(b)):
			continue
		var shapes:=[]
		for s:CollisionShape3D in b.find_children("*","CollisionShape3D",true,false):
			var content:Variant=s.shape.get_faces() if s.shape is ConcavePolygonShape3D else s.shape.size if s.shape is BoxShape3D else s.shape.get_class()
			var h:=HashingContext.new()
			h.start(HashingContext.HASH_SHA256)
			h.update(var_to_bytes(content))
			shapes.append([s.global_transform,h.finish().hex_encode()])
		bodies[str(key.get_path_to(b))]=[b.collision_layer,shapes]
	return bodies

func above_body(b:StaticBody3D,s:CollisionShape3D)->bool:
	var centre:=s.global_position
	var down:Vector3=centre+Vector3.DOWN*(s.shape.size.y*.5+.2)
	var up:Vector3=centre+Vector3.UP*(s.shape.size.y*.5+.045)
	var h:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(up,down,1))
	return not h.is_empty() and h.collider==b

func run()->void:
	var after:Node3D=load(QA).instantiate()
	var kit:Node3D=after.get_node("GateStaffStreetscape")
	# Activate the QA child after its untouched native parent has settled.
	# This A/B observes the exact same base in memory (no terrain rebuild).
	after.remove_child(kit)
	root.add_child(after)
	for i in 8:await physics_frame
	var expected:=col_signature(after)
	after.add_child(kit)
	for i in 8:await physics_frame
	check(kit.installed,"kit installed")
	check(col_signature(after)==expected,"existing shape transforms and collision data identical")
	check(after.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"single macro terrain owner")
	check(kit.get_child_count()==5,"five defined streetscape groups")
	var booth:=kit.get_node("AuxiliaryStaffCheckIn/OfficialSecurityBooth")
	var process_mast:=kit.get_node("StationaryCheckInProcessMast/OfficialInactiveProcessMast")
	check(booth.scene_file_path.ends_with("/booth.glb"),"official booth source")
	check(process_mast.scene_file_path.ends_with("/traffic-light.glb"),"official process mast source")
	var lights:=process_mast.find_children("lamp_*","MeshInstance3D",true,false)
	check(lights.size()==3,"all lenses present")
	for m:MeshInstance3D in lights:
		check(m.material_override!=null and not m.material_override.emission_enabled,"inactive process_mast lens")
	var barriers:=kit.find_children("PolyHavenConcreteBarrier","Node3D",true,false)
	check(barriers.size()==2,"both concrete barriers instantiated")
	for n:Node3D in barriers:
		check(n.scene_file_path.ends_with("/concrete-barrier-gate-lod.glb"),"user-provided barrier source")
	var exclude:Array[RID]=[]
	for body:StaticBody3D in kit.find_children("*","StaticBody3D",true,false):
		exclude.append(body.get_rid())
	var clusters:={}
	var collider_count:=0
	var mesh_count:=0
	for n:Node3D in kit.get_children():
		var local_aabb:=AABB()
		var mesh_faces:=0
		var collision_boxes:=0
		for m:MeshInstance3D in n.find_children("*","MeshInstance3D",true,false):
			if m.mesh==null:continue
			var cur:=m.global_transform*m.get_aabb()
			local_aabb=cur if not local_aabb.has_volume() else local_aabb.merge(cur)
			mesh_faces+=m.mesh.get_faces().size()/3
			mesh_count+=1
		for b:StaticBody3D in n.find_children("*","StaticBody3D",true,false):
			for s:CollisionShape3D in b.find_children("*","CollisionShape3D",true,false):
				check(s.shape is BoxShape3D and b.collision_layer==1,"only bounded static kit collision")
				if s.shape is BoxShape3D:
					var cur:=s.global_transform*AABB(-s.shape.size*.5,s.shape.size)
					local_aabb=local_aabb.merge(cur)
					# At least one unambiguous top ray per cluster, followed by
					# box/material and unchanged-world identity checks.
					if collision_boxes==0:
						check(above_body(b,s),"present cluster collision:"+str(n.name))
				collision_boxes+=1
		check(local_aabb.has_volume() and mesh_faces>0 and collision_boxes>0,"nonempty cluster "+str(n.name))
		var low:=INF
		var high:=-INF
		for ix in 3:
			for iz in 3:
				var at:=Vector3(lerpf(local_aabb.position.x,local_aabb.end.x,float(ix)*.5),8.,
					lerpf(local_aabb.position.z,local_aabb.end.z,float(iz)*.5))
				var hit:=root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at,at-Vector3.UP*13.,1,exclude))
				check(not hit.is_empty() and str(hit.collider.name)=="MacroFormationCollision","existing macro ground "+str(n.name))
				if not hit.is_empty():
					low=minf(low,hit.position.y)
					high=maxf(high,hit.position.y)
		check(high-low<.11,"cluster nominal terrain rise below 110mm "+str(n.name))
		collider_count+=collision_boxes
		clusters[str(n.name)]={"bounds_xz":[local_aabb.position.x,local_aabb.position.z,local_aabb.end.x,local_aabb.end.z],
			"top":local_aabb.end.y,"bottom":local_aabb.position.y,"underlay_range_m":[low,high],"triangle_count":mesh_faces,"collision_boxes":collision_boxes}
	var out:={"checks":checks,"errors":errors,"retained_collision_bodies":expected.size(),"mesh_instances":mesh_count,
		"new_static_collision_boxes":collider_count,"groups":clusters,"drawn_signs":kit.find_children("*","Label3D",true,false).size()}
	print("GATE_STAFF_QA ",JSON.stringify(out))
	quit(0 if errors.is_empty() else 1)
