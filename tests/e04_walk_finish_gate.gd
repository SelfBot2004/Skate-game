extends SceneTree

const ENTRY := "res://examples/breakwater_r74/e04_walk_finish/BreakwaterE04WalkFinishQA.tscn"
const TARGETS := ["E04LowerRightFootway","E04LowerRightKerb","E04UpperRightFootway","E04UpperRightKerb"]
var checks := 0
var errors: Array = []

func _initialize() -> void:
	run.call_deferred()

func need(ok: bool, witness: Variant) -> void:
	checks+=1
	if not ok: errors.append(witness)

func ray(a: Vector3,b: Vector3) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)

func snap(terrain: Node) -> Dictionary:
	var hashes := {}
	for key in TARGETS+["E04LowerCarriageway","E04UpperCarriageway"]:
		var view := terrain.get_node(key) as MeshInstance3D
		var solid := view.get_node("Collision").get_child(0) as CollisionShape3D
		var vertices: PackedVector3Array = solid.shape.get_faces()
		hashes[key] = {
			"shape_id": solid.shape.get_instance_id(), "vertex_sha256":var_to_bytes(vertices).hex_encode().sha256_text(),
			"mesh_id":view.mesh.get_instance_id(),"native_collision_rid":str(solid.get_parent().get_rid()),
		}
	return hashes

func run() -> void:
	var scene: Node3D=load(ENTRY).instantiate()
	scene.set_meta("automatic_finish",false)
	root.add_child(scene)
	for _i in 36: await physics_frame
	var terrain := scene.get_node("R74Terrain")
	var details := scene.get_node("E04WalkFinish")
	var caps := scene.get_node("RoadBatchHolds")
	var earlier := snap(terrain)
	var cap_set: Dictionary=caps.installed.duplicate(true)
	var mats := {}
	for n in terrain.find_children("*","MeshInstance3D",true,false):
		mats[n]=n.material_override
	need(details.apply(),"allowlisted surfaces on existing surveyed meshes")
	var after:=snap(terrain)
	need(earlier==after,"all six E04 mesh/shape resource identities and vertex digests identical")
	need(cap_set==caps.installed and caps.closed_ready and cap_set.size()>=4,"retained all original batch holds")
	var changed: Array[String]=[]
	for n: MeshInstance3D in mats:
		if mats[n]!=n.material_override: changed.append(String(n.name))
	changed.sort()
	var expected:=TARGETS.duplicate()
	expected.sort()
	need(changed==expected,["only four intended visuals",changed])
	var samples := 0
	var cap_rays := 0
	var max_delta := 0.
	for id: String in ["E04Lower","E04Upper"]:
		var row: Dictionary=terrain._batch_by_id[id]
		var w: float= float(row.width_m)*.5
		for i in 23:
			var s: float=lerpf(row.start_m+.7,row.end_m-.7,i/22.)
			var center: Vector3=terrain.batch_center_at(id,s)
			var n: Vector2=terrain.batch_right_at(id,s)
			for offsets: Array in [[-.2,"Carriageway"],[w+.07,"RightKerb"],[w+.38,"RightFootway"],[w+1.79,"RightFootway"]]:
				var u: float=offsets[0]
				var y:float=terrain.batch_surface_y(id,s,u)
				var xy:=Vector2(center.x,center.z)+n*u
				var p:=Vector3(xy.x,y,xy.y)
				var h:=ray(p+Vector3.UP*.06,p-Vector3.UP*.04)
				var delta := absf(h.position.y-y) if not h.is_empty() else INF
				need(not h.is_empty() and String(h.collider.get_parent().name)==id+offsets[1] and delta<.01,[id,s,u,delta])
				if is_finite(delta):max_delta=maxf(max_delta,delta)
				samples+=1
		for end: String in ["StartHold","EndHold"]:
			var cap: Dictionary=caps.installed[id+end]
			var n: Vector2=cap.axis
			var direction:=Vector3(n.y,0.,-n.x)*.33
			for ratio: float in [-.43,-.2,0.,.2,.43]:
				var xz:Vector2=cap.xz+n*float(cap.width)*ratio
				var p:=Vector3(xz.x,float(cap.bottom)+.61,xz.y)
				for sign: float in [-1.,1.]:
					var h:=ray(p+direction*sign,p-direction*sign)
					need(not h.is_empty() and h.collider==cap.body,[id,end,ratio,sign])
					cap_rays+=1
	print("E04_FINISH ",JSON.stringify({"checks":checks,"failure_count":errors.size(),"errors":errors.slice(0,20),
		"native_floor_samples":samples,"max_floor_delta_mm":max_delta*1000.,"e04_cap_rays":cap_rays,
		"all_existing_caps":caps.installed.size(),"changed_materials":changed,"new_road_m":0.,"new_walk_m":0.,
		"collision_unchanged":earlier==after}))
	quit(int(not errors.is_empty()))
