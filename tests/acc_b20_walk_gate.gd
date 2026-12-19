extends SceneTree
const MAP:=preload("res://examples/breakwater_r74/acc_b20_walk/AccB20CargoAnnexApproachQA.tscn")
var checks:=0
var errors:Array= []
func _initialize()->void:run.call_deferred()
func ck(ok:bool,label:Variant)->void:
	checks+=1
	if not ok:errors.append(label)
func y3(p:Vector2,y:float)->Vector3:return Vector3(p.x,y,p.y)
func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for i:int in 12:await physics_frame
	var walk:=scene.get_node("AccB20CargoAnnexApproach")
	var terrain:=scene.get_node("R74Terrain")
	var holds:=scene.get_node("RoadBatchHolds")
	ck(walk.installed and walk.caps.size()==2,"exact walk and both barriers are installed")
	ck(holds.closed_ready and holds.installed.size()==80 and terrain.batch_rejected.is_empty(),"all 80 older exact road caps retained")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"no replacement macro floor")
	if not walk.installed:
		print("ACC_B20_WALK ",JSON.stringify({"checks":checks,"errors":errors}))
		quit(1);return
	var hi:float=walk.limits().y
	var lo:float=walk.limits().x
	var world:=scene.get_world_3d().direct_space_state
	var guard_ids:Array[RID]=[]
	for cap:StaticBody3D in walk.caps:guard_ids.append(cap.get_rid())
	var max_delta:=0.
	var support:=0
	var outside:=0
	var contacts:=0
	var sample_n:=ceilf((hi-lo)/.125)
	for i:int in int(sample_n):
		var s:=lerpf(lo,hi,(i+.37)/sample_n)
		for u:float in [-1.10,-.94,-.67,-.08,.11,.64,.94,1.10]:
			var p:Vector2=walk.point_at(s,u)
			var y:float=walk.top_y(s,u)
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(y3(p,y+.30),y3(p,y-.2),1,guard_ids))
			var e:=absf(float(hit.position.y)-y) if not hit.is_empty() else INF
			ck(not hit.is_empty() and hit.collider==walk.pavement_body and e<.005,["exact pavement feature",s,u])
			if e<INF:max_delta=maxf(max_delta,e)
			support+=1
		for u:float in [-1.33,1.33]:
			var p:Vector2=walk.point_at(s,u)
			var y:float=terrain.macro_y(p)
			var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(y3(p,y+.20),y3(p,y-.20),1,guard_ids))
			ck(not hit.is_empty() and hit.collider.name=="MacroFormationCollision" and absf(float(hit.position.y)-y)<.006,["outside kerbs unchanged",s,u])
			outside+=1
	for i:int in 2:
		var s:float=lo+.22 if i==0 else hi-.22
		for u:float in [-1.145,-.91,-.55,0.,.55,.91,1.145]:
			for direct:float in [-1.,1.]:
				for lift:float in [.30,.81]:
					var p:=y3(walk.point_at(s+direct*.32,u),walk.top_y(s,u)+lift)
					var q:=y3(walk.point_at(s-direct*.32,u),walk.top_y(s,u)+lift)
					var hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(p,q,1))
					ck(not hit.is_empty() and hit.collider==walk.caps[i],["bilateral physical cap",s,u,direct,lift])
					contacts+=int(not hit.is_empty() and hit.collider==walk.caps[i])
	print("ACC_B20_WALK ",JSON.stringify({"checks":checks,"errors":errors,"walk_m":walk.built_length_m,
		"walk_clear_width_m":2.0,"max_profile_error_mm":max_delta*1000.,"new_floor_rays":support,
		"preserved_exterior_rays":outside,"guard_hits":contacts,"retained_road_caps":holds.installed.size(),
		"max_longitudinal_grade_percent":100.*float(walk.get_meta("maximum_longitudinal_grade"))}))
	quit(int(not errors.is_empty()))
