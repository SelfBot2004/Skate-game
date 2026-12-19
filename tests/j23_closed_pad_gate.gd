extends SceneTree
const MAP := preload("res://examples/breakwater_r74/j23_pad/J23ClosedSharedPadQA.tscn")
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
	var h:=scene.get_node("J23PadHolds")
	ck(t.j23_pad_ready,"Bounded J23 shared native pad installed")
	ck(h.closed_ready and h.installed.size()==3,"Three native terminal screens fitted")
	ck(t.batch_rejected.is_empty() and is_equal_approx(float(t.stats.get("batch_length_m",0.)),645.),"Existing 645m road batch unchanged")
	ck(scene.get_node("RoadBatchHolds").closed_ready,"Inherited road cap groups remain")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Only one macro owner")
	if not t.j23_pad_ready or not h.closed_ready:
		print("J23_PAD_GATE ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	var space:=scene.get_world_3d().direct_space_state
	var guards:Array[RID]=[]
	for id:String in h.installed:guards.append(h.installed[id].body.get_rid())
	var max_error:=0.
	var floor_rays:=0
	var points: Array[Vector2]=[]
	for i:int in 99:
		var z:=116.25+.1063*float(i)
		var centre_x:float=lerpf(-381.51,-381.22,clampf((z-116.25)/5.,0.,1.))
		for u:float in [-3.11,-1.5,.132,1.39,3.07]:points.append(Vector2(centre_x+u,z))
	for i:int in 63:
		var x:float=-380.8+.098*float(i)
		var z:float=124.+.095*(x+381.)
		for u:float in [-3.14,-1.17,.135,1.27,2.12]:points.append(Vector2(x,z+u))
	for p:Vector2 in points:
		var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,3.,p.y),Vector3(p.x,-1.,p.y),1,guards))
		var ok:bool=not hit.is_empty() and hit.collider.get_parent().name=="J23PadCarriageway"
		floor_rays+=1
		ck(ok,"Expected shared asphalt "+str(p))
		if ok:
			var expected:=.979+.00022*(p.y-124.)-.00062*(p.x+381.)
			max_error=maxf(max_error,absf(hit.position.y-expected))
			ck(absf(hit.position.y-expected)<.006,"Common grade plane "+str(p))
	var barrier_rays:=0
	for id:String in h.installed:
		var p:Dictionary=h.installed[id]
		for i:int in 33:
			var lateral:Vector2=p.xz+p.axis*p.width*.97*(float(i)/32.-.5)
			var normal:=Vector2(p.axis.y,-p.axis.x)
			for s:float in [-1.,1.]:
				var before:=lateral+normal*.45*s
				var after:=lateral-normal*.45*s
				var origin:=Vector3(before.x,p.bottom+.7,before.y)
				var end:=Vector3(after.x,p.bottom+.7,after.y)
				var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(origin,end,1))
				barrier_rays+=1
				ck(not hit.is_empty() and hit.collider==p.body,"Exact bidirectional panel "+id)
	var pc:=space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-376.,4.,130.3),Vector3(-376.,-2.,130.3),1))
	ck(not pc.is_empty() and pc.collider.name=="MacroFormationCollision","W402 remains untouched stock macro")
	print("J23_PAD_GATE ",JSON.stringify({"checks":checks,"hard_surface_rays":floor_rays,"cap_rays":barrier_rays,
		"max_interior_grade_delta_mm":1000.*max_error,"failures":failures}))
	quit(int(not failures.is_empty()))
