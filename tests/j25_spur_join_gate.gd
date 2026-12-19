extends SceneTree
const MAP := preload("res://examples/breakwater_r74/j25_spur_join/J25SpurJoinHeldQA.tscn")
var failures:Array[String]=[]
var checks:=0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label)
func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for i:int in 10:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("J25PadHolds")
	ck(t.j25_pad_ready,"Bounded J25 shared native pad installed")
	ck(h.closed_ready and h.installed.size()==3,"Three held screens fitted")
	ck(t.batch_rejected.is_empty() and is_equal_approx(float(t.stats.get("batch_length_m",0.)),638.75),"Only the replaced spur row moves to the shared formation")
	ck(scene.get_node("RoadBatchHolds").closed_ready,"Inherited road cap groups remain")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Only one macro owner")
	if not t.j25_pad_ready or not h.closed_ready:
		print("J25_SPUR_JOIN_GATE ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	var space:=scene.get_world_3d().direct_space_state
	var guards:Array[RID]=[]
	for id:String in h.installed:guards.append(h.installed[id].body.get_rid())
	ck(absf(float(h.installed.J25Inbound122Hold.xz.y)-203.14)<.001,"Relocated southern outer cap stays closed")
	ck(absf(float(h.installed.J25PairedThroatHold.xz.y)-233.61)<.001,"Far pad cap exactly unchanged")
	var middle_floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-382.7,3.,201.19),Vector3(-382.7,-1.,201.19),1))
	ck(not middle_floor.is_empty() and not String(middle_floor.collider.get_parent().name).begins_with("J25Pad"),"Native floor remains sole owner outside pad")
	var prior_floor:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-383.1,3.,198.42),Vector3(-383.1,-1.,198.42),1))
	ck(not prior_floor.is_empty() and not String(prior_floor.collider.get_parent().name).begins_with("J25Pad"),"Adjacent prior-road reservation untouched in this isolated host")
	ck(not t._batch_by_id.has("ReserveR401Spur"),"No duplicate inherited spur")
	ck(absf(float(h.installed.J25SpurNorthHold.xz.y)-246.941)<.001,"Northern physical cap remains at former spur boundary")
	var max_error:=0.
	var floor_rays:=0
	for i:int in 129:
		var z:=203.04+.235*float(i)
		var r401_x:float=-382.+minf(0.,(z-215.)*.065)
		var xs:Array[float]=[r401_x-3.46,r401_x-1.75,r401_x+.11,r401_x+1.73,r401_x+3.44]
		if z>216.5:
			var branch:float=-382.-.31818*(z-215.)
			xs.append_array([branch-2.78,branch-.19,branch+2.78])
		for x:float in xs:
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,3.,z),Vector3(x,-1.,z),1,guards))
			var ok:bool=not hit.is_empty() and hit.collider.get_parent().name=="J25PadCarriageway"
			floor_rays+=1
			ck(ok,"Expected shared asphalt "+str(Vector2(x,z)))
			if ok:
				var expected:=1.003+.00041*(z-215.)
				max_error=maxf(max_error,absf(hit.position.y-expected))
				ck(absf(hit.position.y-expected)<.006,"Crown-grade plane "+str(Vector2(x,z)))
	var new_link_rays:=0
	for i in 74:
		var z:=233.788+.179*i
		var weight:=smoothstep(235.,240.,z)
		for u:float in [-3.48,-2.17,-.371,.53,1.93,3.48]:
			var x:float=-382.+u
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,3.,z),Vector3(x,-1.,z),1,guards))
			var support:bool=not hit.is_empty() and hit.collider.get_parent().name=="J25PadCarriageway"
			ck(support,"Continuous spur asphalt "+str(Vector2(x,z)))
			if support:
				var expected:=lerpf(1.003+.00041*(z-215.),1.009+(z-240.831)*.0002-.018*absf(u),weight)
				max_error=maxf(max_error,absf(hit.position.y-expected))
				ck(absf(hit.position.y-expected)<.007,"Matched crown transition "+str(Vector2(x,z)))
			new_link_rays+=1
	var barrier_rays:=0
	for id:String in h.installed:
		var p:Dictionary=h.installed[id]
		for i:int in 33:
			var x:float=p.xz.x+p.width*.98*(float(i)/32.-.5)
			for s:float in [-1.,1.]:
				var origin:=Vector3(x,p.bottom+.7,p.xz.y+.45*s)
				var end:=Vector3(x,p.bottom+.7,p.xz.y-.45*s)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,1))
				barrier_rays+=1
				ck(not hit.is_empty() and hit.collider==p.body,"Exact bidirectional panel "+id)
	var pc:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-396.788,4.,243.559),Vector3(-396.788,-2.,243.559),1))
	ck(not pc.is_empty() and pc.collider.name=="MacroFormationCollision","PC45 remains untreated stock macro")
	print("J25_SPUR_JOIN_GATE ",JSON.stringify({"checks":checks,"hard_surface_rays":floor_rays,"new_link_rays":new_link_rays,"cap_rays":barrier_rays,
		"max_interior_grade_delta_mm":1000.*max_error,"failures":failures}))
	quit(int(not failures.is_empty()))
