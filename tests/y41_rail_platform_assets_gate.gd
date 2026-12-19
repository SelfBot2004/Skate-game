extends SceneTree
const Map := preload("res://examples/breakwater_r74/BreakwaterR74PremadePass3QA.tscn")
const Assets := preload("res://examples/breakwater_r74/rail_platform_assets/Y41RailPlatformAssets.tscn")
var failed: Array[String]=[]
var checks:=0

func _initialize()->void:
	run.call_deferred()

func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok: failed.append(msg)

func cast(a:Vector3,b:Vector3,skip:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,skip))

func run()->void:
	var map:=Map.instantiate()
	root.add_child(map)
	var props:=Assets.instantiate()
	map.add_child(props)
	for i in range(8): await physics_frame
	ck(props.installed and props.get_child_count()==14,"Expected complete installation: "+props.reason)
	if not failed.is_empty():
		print("Y41_RAIL_PLATFORM_GATE "+JSON.stringify({"failed":failed}))
		quit(1)
		return
	var n:=0
	var support:=0.
	for body:StaticBody3D in props.get_children():
		var top:CollisionShape3D=body.get_child(0)
		var half:Vector3=(top.shape as BoxShape3D).size*.5
		var at:=body.global_position
		var floor_hit:=cast(at+Vector3.UP*.12,at-Vector3.UP*.15,[body.get_rid()])
		ck(not floor_hit.is_empty() and floor_hit.collider.name=="MacroFormationCollision","existing floor below "+str(body.name))
		var hit:=cast(at+Vector3.UP*(half.y*2.+.25),at+Vector3.UP*.02)
		ck(not hit.is_empty() and hit.collider==body,"blocking volume "+str(body.name))
		ck(not body.find_children("*","MeshInstance3D",true,false).is_empty(),"premade visible "+str(body.name))
		n+=body.get_child_count()-1
		support=maxf(support,float(props.witness[body.name].floor_error_mm))
		var inspected_by_center:=false
		for m:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
			for i in range(8):
				var q:=top.to_local(m.to_global(m.get_aabb().get_endpoint(i))).abs()
				ck(q.x<=half.x+.02 and q.y<=half.y+.03 and q.z<=half.z+.02,"collision envelope "+str(body.name))
			inspected_by_center=true
		ck(inspected_by_center,"mesh bound witness")
	ck(map.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one native terrain owner")
	# Sample the exact rail-front no-build strip, north access and canopy.
	for x:float in [-475.6,-474.35,-473.05,-471.35]:
		for z:float in [2.,4.75,8.,14.,20.,24.,29.,32.,35.,43.,51.,63.]:
			var r:=cast(Vector3(x,2.95,z),Vector3(x,-.50,z))
			ck(not r.is_empty() and r.collider.get_parent()!=props,"rail-front no-storage band stays clear")
	for x:float in [-470.6,-469.,-467.]:
		for z:float in [2.,5.,29.75,32.,35.75]:
			var r:=cast(Vector3(x,2.95,z),Vector3(x,-.50,z))
			ck(not r.is_empty() and r.collider.get_parent()!=props,"staff and canopy reserve unchanged")
	var kept:=map.get_node_or_null("Pass2WesternFreight")
	ck(kept!=null and kept.get_child_count()==21 and kept.get("installed"),"Y01/Y02 assets unchanged")
	ck(n==24,"exact 24 premade instance total")
	print("Y41_RAIL_PLATFORM_GATE "+JSON.stringify({"checks":checks,"failed":failed,"groups":props.get_child_count(),"model_instances":n,"maximum_support_error_mm":support}))
	quit(int(not failed.is_empty()))
