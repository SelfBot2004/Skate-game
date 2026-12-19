extends SceneTree
## Native LU02 props: asset visibility, validated support, bounds, barriers.
const Base := preload("res://examples/breakwater_r74/BreakwaterR74FreightDistrictQA.tscn")
const Props := preload("res://examples/breakwater_r74/lu02_freight_assets/LU02FreightAssetDressing.tscn")
var errors: Array = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok:bool, msg:String) -> void:
	checks+=1
	if not ok: errors.append(msg)

func ray(a:Vector3,b:Vector3, exclude:Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))

func run() -> void:
	var scene := Base.instantiate()
	root.add_child(scene)
	var dressing := Props.instantiate()
	scene.add_child(dressing)
	for i in range(8): await physics_frame
	var pad: Node3D = scene.get_node("LU02DispatchDressing")
	ck(dressing.installed and dressing.get_child_count()==4,"installed exactly four props")
	if not errors.is_empty():
		print(JSON.stringify({"errors":errors}))
		quit(1)
		return
	var kept_aisle := Rect2(-6.82,-.30,13.64,1.95)
	var footprints: Array[Rect2] = []
	for model_body: StaticBody3D in dressing.get_children():
		var mid := model_body.global_position
		var limit := Rect2()
		var first := true
		var hull:CollisionShape3D = model_body.get_child(0)
		var hs:Vector3 = (hull.shape as BoxShape3D).size*.5
		var worst := 0.
		for sx:float in [-1.,0.,1.]:
			for sz:float in [-1.,0.,1.]:
				var post := hull.to_global(Vector3(sx*hs.x,-hs.y,sz*hs.z))
				var p := pad.to_local(post)
				var q := Vector2(p.x,p.z)
				if first: limit=Rect2(q,Vector2.ZERO);first=false
				else: limit=limit.expand(q)
				ck(absf(p.x)<6.45 and absf(p.z)<4.45,"prop below pad edge")
				var hit := ray(post+Vector3.UP*.12,post-Vector3.UP*.20,[model_body.get_rid()])
				ck(not hit.is_empty() and hit.collider.name=="LU02FreightPadSurface","prop supported by the original pad")
				if not hit.is_empty():
					worst=maxf(worst,absf(hit.position.y-post.y))
		ck(worst<.012,"pad gap under 12mm")
		ck(not limit.intersects(kept_aisle),"no props in manoeuvre approach")
		for other:Rect2 in footprints: ck(not limit.grow(.30).intersects(other),"prop-to-prop spacing")
		footprints.append(limit)
		var hit := ray(mid+Vector3.UP*(2.*hs.y+.15),mid+Vector3.UP*.02)
		ck(not hit.is_empty() and hit.collider==model_body,"direct solid hit")
		var meshes := model_body.find_children("*","MeshInstance3D",true,false)
		ck(not meshes.is_empty(),"premade asset has imported mesh")
		for m:MeshInstance3D in meshes:
			var aa := m.get_aabb()
			for i in 8:
				var point:= m.to_global(aa.get_endpoint(i))
				var local:= hull.to_local(point).abs()
				ck(local.x<=hs.x+.02 and local.z<=hs.z+.02 and local.y<=hs.y+.02,"visual asset contained by project collision envelope")
	# Use measured bounds for the original visual-only handling fixtures.
	var retained := pad.get_node("FreightYardDressing")
	for id: String in ["LashingBarRack","TwistlockBin","ReeferPlugGantry"]:
		var prior := retained.get_node(id)
		var footprint := Rect2()
		var first := true
		for m:MeshInstance3D in prior.find_children("*","MeshInstance3D",true,false):
			for i: int in 8:
				var q := pad.to_local(m.to_global(m.get_aabb().get_endpoint(i)))
				var rz := Vector2(q.x,q.z)
				if first: footprint=Rect2(rz,Vector2.ZERO);first=false
				else: footprint=footprint.expand(rz)
		ck(not first,"original handling fixture has visible geometry")
		for fresh:Rect2 in footprints:
			ck(not footprint.grow(.24).intersects(fresh),"at least 240mm from previous handling assets")
	var gate:Node3D = pad.get_node("StaffGateLocked")
	var g := gate.global_position
	for dz:float in [-.45,0.,.45]:
		var hit := ray(g+Vector3(2.,0.,dz),g+Vector3(-.80,0.,dz))
		ck(not hit.is_empty() and hit.collider==gate,"locked existing staff gate physical witness")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro owner")
	print("LU02_SKATE_FREIGHT_GATE "+JSON.stringify({"checks":checks,"errors":errors,"props":dressing.get_child_count(),"footprints":footprints}))
	quit(int(not errors.is_empty()))
