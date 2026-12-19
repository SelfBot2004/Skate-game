extends SceneTree
const BASE := preload("res://examples/breakwater_r74/BreakwaterR74WeighbridgeDetailQA.tscn")
const CANDIDATE := preload("res://examples/breakwater_r74/BreakwaterR74P75RoadQA.tscn")
var errors: Array[String] = []
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func ck(ok: bool, note: String) -> void:
	checks += 1
	if not ok and errors.size()<20:errors.append(note)

func wait_native() -> void:
	for i in 8:
		await physics_frame
		await process_frame

func sample(world: PhysicsDirectSpaceState3D,p:Vector2,peel:Array[RID]=[]) -> Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,4.,p.y),Vector3(p.x,-3.,p.y),1,peel)
	return world.intersect_ray(q)

func run() -> void:
	var scene := CANDIDATE.instantiate() as Node3D
	var vp := SubViewport.new()
	vp.world_3d = World3D.new()
	root.add_child(vp)
	vp.add_child(scene)
	await wait_native()
	var terrain := scene.get_node("R74Terrain")
	if not bool(terrain.get("p75_installed")):
		push_error("Court refused fit preflight")
		quit(1)
		return
	var old := BASE.instantiate() as Node3D
	root.add_child(old)
	await wait_native()
	var world := scene.get_world_3d().direct_space_state
	var prior := root.world_3d.direct_space_state
	var maximum_delta:=0.
	var rays:=0
	var peels: Array[RID] = []
	var hold:=terrain.get_node_or_null("P75DriveHold") as StaticBody3D
	ck(hold!=null,"physical 5.58m staff driveway hold exists")
	if hold!=null:peels.append(hold.get_rid())
	var asset_root:=scene.get_node_or_null("P75OrdinaryBayStops")
	if asset_root!=null:
		for id in ["P75_01_WheelStop","P75_02_WheelStop","P75_03_WheelStop","P75_04_WheelStop"]:
			var bodies:=asset_root.find_children(id,"StaticBody3D",true,false)
			ck(bodies.size()==1,"named ordinary stop: "+id)
			if bodies.size()==1:
				peels.append((bodies[0] as StaticBody3D).get_rid())
	for iy in 52:
		for ix in 61:
			var at:=Vector2(.053+ix*.25,.061+iy*.25)
			var p:Vector2=terrain.p75_to_xz(at)
			var before:=sample(prior,p)
			var after:=sample(world,p,peels)
			rays+=1
			ck(not before.is_empty() and not after.is_empty(), "native floor missing at "+str(at))
			if before.is_empty() or after.is_empty():continue
			var expected: String=("P75RearWalk" if at.y<2. else "P75CourtPavement")
			ck(String(after.collider.get_parent().name)==expected,"wrong owner at "+str(at)+": "+String(after.collider.get_parent().name))
			var delta:=absf(after.position.y-before.position.y)
			maximum_delta=maxf(maximum_delta,delta)
			ck(delta<.0002,"original grade moved at "+str(at)+": "+str(delta))
			var next_peels:Array[RID]=peels.duplicate()
			next_peels.append((after.collider as StaticBody3D).get_rid())
			ck(sample(world,p,next_peels).is_empty(),"duplicate floor at "+str(at))
	var fences:=0
	for i in 23:
		var x:=4.98+i*.238
		var a:Vector2=terrain.p75_to_xz(Vector2(x,11.82))
		var b:Vector2=terrain.p75_to_xz(Vector2(x,13.04))
		var h:float=terrain.p75_surface_y(a.x,a.y)+.38
		var ray:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(a.x,h,a.y),Vector3(b.x,h,b.y),1))
		if not ray.is_empty() and ray.collider==hold:fences+=1
	ck(fences==23,"road-facing Staff Court driveway remains closed")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one native terrain owner")
	ck(scene.find_children("P75Open*","Node3D",true,false).is_empty(),"P75-D and W remain unbuilt")
	print("P75_COURT ",JSON.stringify({"passed":errors.is_empty(),"checks":checks,"floor_rays":rays,"exact_grade_max_delta_mm":maximum_delta*1000.,"barrier_rays":fences,"errors":errors,"floor_only_peels":peels.size()}))
	quit(0 if errors.is_empty() else 1)
