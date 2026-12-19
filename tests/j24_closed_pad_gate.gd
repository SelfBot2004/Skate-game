extends SceneTree
const MAP := preload("res://examples/breakwater_r74/j24_pad/J24ClosedSharedPadQA.tscn")
const DATA := "res://examples/breakwater_r74/j24_pad/j24-surface.json"
var failures: Array[String]=[]
var checks := 0
func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:String)->void:
	checks+=1
	if not ok:failures.append(label)
func ray(a:Vector3,b:Vector3,exclude:Array[RID]=[]) -> Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,exclude))
func run()->void:
	var scene:=MAP.instantiate() as Node3D
	root.add_child(scene)
	for i:int in 10:await physics_frame
	var t:=scene.get_node("R74Terrain")
	var h:=scene.get_node("J24PadHolds")
	ck(t.j24_pad_ready,"Bounded J24 shared native pad installed")
	ck(h.closed_ready and h.installed.size()==3,"Three native terminal screens fitted")
	ck(t.batch_rejected.is_empty() and is_equal_approx(float(t.stats.get("batch_length_m",0.)),645.),"Existing 645m road batch unchanged")
	ck(scene.get_node("RoadBatchHolds").closed_ready and scene.get_node("RoadBatchHolds").installed.size()==86,"Inherited road cap groups remain")
	ck(scene.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"Only one macro owner")
	if not t.j24_pad_ready or not h.closed_ready:
		print("J24_PAD_GATE ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	var guards:Array[RID]=[]
	for id:String in h.installed:guards.append(h.installed[id].body.get_rid())
	var max_error:=0.
	var floor_rays:=0
	var asphalt:PackedVector3Array=t.j24_parts.Carriageway.faces
	var cut:Array=[]
	for i in range(0,asphalt.size(),3):
		var p:Vector3=(asphalt[i]+asphalt[i+1]+asphalt[i+2])/3.
		var surface_area:float=(asphalt[i+1]-asphalt[i]).cross(asphalt[i+2]-asphalt[i]).length()
		if surface_area<.0005:continue
		var hit:=ray(p+Vector3.UP*.18,p-Vector3.UP*.12,guards)
		var ok:bool=not hit.is_empty() and hit.collider.get_parent().name=="J24PadCarriageway"
		floor_rays+=1
		ck(ok,"Expected shared asphalt "+str(p))
		if ok:
			max_error=maxf(max_error,absf(hit.position.y-p.y))
			ck(absf(hit.position.y-p.y)<.004,"Exact triangle support "+str(p))
	var barrier_rays:=0
	var caps:Array=[]
	for id:String in h.installed:
		var p:Dictionary=h.installed[id]
		var axis:Vector2=p.axis
		var centre:Vector2=p.xz
		var arm:=axis*float(p.width)*.5
		var normal:=Vector2(axis.y,-axis.x)
		var thick:=normal*.09
		var poly:Array=[]
		for q:Vector2 in [centre-arm-thick,centre+arm-thick,centre+arm+thick,centre-arm+thick]:poly.append([q.x,q.y])
		caps.append(poly)
		for i:int in 17:
			var lateral:=centre+axis*lerpf(-float(p.width)*.5+.48,float(p.width)*.5-.48,float(i)/16.)
			for s:float in [-1.,1.]:
				var before:=lateral+normal*.21*s
				var after:=lateral-normal*.21*s
				var hit:=ray(Vector3(before.x,p.bottom+.70,before.y),Vector3(after.x,p.bottom+.70,after.y))
				barrier_rays+=1
				ck(not hit.is_empty() and hit.collider==p.body,"Exact bidirectional panel "+id+" "+str(i))
	var adjacent_floor_rays:=0
	for p:Vector2 in [Vector2(-382.,255.),Vector2(-393.13,269.14),Vector2(-374.,265.5)]:
		var hit:=ray(Vector3(p.x,4.,p.y),Vector3(p.x,-2.,p.y))
		adjacent_floor_rays+=1
		ck(not hit.is_empty() and not str(hit.collider.get_parent().name).begins_with("J24Pad"),"Protected crossing or footway not owned by J24 "+str(p))
	var rings: Dictionary=t.load_json(DATA)
	var f:=OS.get_environment("J24_WITNESS")
	if not f.is_empty():
		for data:Dictionary in t.j24_cut_cells.values().reduce(func(a:Array,b:Array):return a+b,[]):
			var piece:Array=[]
			for q:Vector3 in data.verts:piece.append([q.x,q.z])
			cut.append(piece)
		var out:=FileAccess.open(f,FileAccess.WRITE)
		if out!=null:out.store_string(JSON.stringify({"actual_cut_triangles":cut,"physical_caps":caps,"formation_xz":rings.formation_xz}))
	print("J24_PAD_GATE ",JSON.stringify({"checks":checks,"hard_surface_rays":floor_rays,"cap_rays":barrier_rays,"protected_floor_rays":adjacent_floor_rays,
		"max_interior_grade_delta_mm":1000.*max_error,"failures":failures,"road_ledger_add_m":0}))
	quit(int(not failures.is_empty()))
