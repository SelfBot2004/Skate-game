extends SceneTree
const Old := preload("res://examples/breakwater_r74/BreakwaterR74N02QA.tscn")
const New := preload("res://examples/breakwater_r74/BreakwaterR74WeighbridgeQA.tscn")
var checks := 0
var errors: Array = []
var state: PhysicsDirectSpaceState3D

func _initialize()->void: run.call_deferred()
func ck(ok:bool,label:Variant)->void:
	checks+=1
	if not ok and errors.size()<25: errors.append(label)

func probe(at:Vector2,exclude:Array[RID]=[])->Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x,3.0,at.y),Vector3(at.x,-2.0,at.y),1,exclude))

func wall(from:Vector3,to:Vector3)->Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to))

func title(h:Dictionary)->String:
	if h.is_empty():return ""
	var b:Node=h.collider
	return String(b.get_parent().name) if b.name=="Collision" else String(b.name)

func run()->void:
	var to_test:=PackedVector2Array()
	for i in 61:
		for j in 33:
			to_test.append(Vector2(-180.883+float(i)*.374,153.139+float(j)*.333))
	var prev:=Old.instantiate() as Node3D
	root.add_child(prev)
	for i in 5: await physics_frame
	state=root.world_3d.direct_space_state
	var old:=PackedFloat32Array()
	for at in to_test:
		var h:=probe(at)
		old.append(NAN if h.is_empty() else float(h.position.y))
	root.remove_child(prev)
	prev.free()
	await physics_frame
	var now:=New.instantiate() as Node3D
	root.add_child(now)
	for i in 5: await physics_frame
	var t:=now.get_node("R74Terrain")
	ck(t.weighbridge_installed and t.n02_installed and t.h03_generated,"new frontage and prior staged N02/H03 coexist")
	ck(now.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one macro terrain owner")
	# Only these reviewed objects are excluded for floor-only queries.
	# Actual yard/door sweeps use the normal unmodified collision mask.
	var floor_exclude: Array[RID] = []
	var guard_names := ["Y08WestStaffVehicleDivider","Y08NorthClosedBoundary",
		"Y08EastTerminal","Y08SouthServiceBoundary"]
	var guard_root := now.get_node("Y08ClosedYardHolds")
	for name: String in guard_names:
		var bodies := guard_root.find_children(name, "StaticBody3D", true, false)
		ck(bodies.size()==1, ["known perimeter body", name])
		if bodies.size()==1:
			floor_exclude.append((bodies[0] as StaticBody3D).get_rid())
	var mast := now.get_node_or_null("B10Y08Finish/Y08IsolatedProcessMast") as StaticBody3D
	ck(mast!=null, "known local mast blocker")
	if mast!=null:
		floor_exclude.append(mast.get_rid())
	var max_delta:=0.
	for i in to_test.size():
		var at:=to_test[i]
		var h:=probe(at,floor_exclude)
		if h.is_empty():
			ck(false,["missing native yard",at])
			continue
		var expected: String="Y08WeighDeck" if t.Y08_DECK.has_point(at) else "Y08WeighHardstand"
		var delta:=absf(h.position.y-old[i])
		max_delta=maxf(max_delta,delta)
		ck(title(h)==expected and delta<.0002,["native pad ownership and grade",at,title(h),expected,delta])
		var twin_exclude: Array[RID] = floor_exclude.duplicate()
		twin_exclude.append(h.rid)
		var after:=probe(at,twin_exclude)
		ck(after.is_empty() or absf(after.position.y-h.position.y)>.015,["no doubled yard ground",at,title(h),title(after)])
	for i in 17:
		for j in 19:
			var p:=Vector2(-184.97+float(i)*.089,156.13+float(j)*.093)
			var h:=probe(p)
			ck(title(h)=="B10EastLanding" and absf(h.position.y-.874)<.0001,["native level east landing",p,title(h)])
	var leaf:=wall(Vector3(-183.35,1.70,157.),Vector3(-186.45,1.70,157.))
	ck(title(leaf)=="ClosedPreviewDoor","original recessed leaf remains locked")
	var step:=wall(Vector3(-183.28,.82,157.),Vector3(-184.1,.82,157.))
	ck(title(step)=="B10EastLanding","real enclosed step riser contact")
	print(JSON.stringify({"checks":checks,"errors":errors,"max_y08_grade_delta_m":max_delta,
		"native_y08_samples":to_test.size(),"stats":t.stats}))
	quit(0 if errors.is_empty() else 1)
