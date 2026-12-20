extends SceneTree
## Native district diagnostic: replace only the macro slot, never road or caps.
const BASE:="res://examples/breakwater_r74/n03_compact_batch/N03CompactApproachesQA.tscn"
const ROAD:="N03CompactN12Approach"
const QA:="res://docs/breakwater-docks/qa/"
var errors:Array[String]=[]

func _initialize()->void:
	run.call_deferred()

func v(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

func xyz(a:Vector3)->Array:
	return [a.x,a.y,a.z]

func packed(a:Array)->PackedVector3Array:
	var arr:=PackedVector3Array()
	for f:Array in a:
		for p:Array in f: arr.append(v(p))
	return arr

func ray(a:Vector3,b:Vector3,omit:Array[RID]=[])->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1,omit))

func sample(t:Node,expected:Array,omit:Array[RID])->Array:
	var actual:Array=[]
	for w:Array in expected:
		var s:float=w[0];var u:float=w[1]
		var p:Vector3=t.batch_center_at(ROAD,s)
		var side:Vector2=t.batch_right_at(ROAD,s)
		var x:float=p.x+u*side.x;var z:float=p.z+u*side.y
		var hit:=ray(Vector3(x,10.,z),Vector3(x,-5.,z),omit)
		if hit.is_empty():actual.append([s,u]);continue
		actual.append([s,u,str(hit.collider.get_path()).trim_prefix("/root/").split("/",false,1)[1],xyz(hit.position),xyz(hit.normal)])
	return actual

func exact(expected:Array, actual:Array, label:String)->int:
	var passed:=0
	for i in expected.size():
		var a:Array=expected[i];var b:Array=actual[i]
		var equal:bool=a.size()==b.size() and a[0]==b[0] and a[1]==b[1]
		if equal and a.size()==5:equal=a[2]==b[2] and v(a[3])==v(b[3]) and v(a[4])==v(b[4])
		if not equal:errors.append(label+" "+str(i)+" "+str([a,b]))
		else:passed+=1
	return passed

func cap_state(holds:Node)->Dictionary:
	var a:Dictionary={}
	for name:String in holds.installed:
		var b:StaticBody3D=holds.installed[name].body
		a[name]=[b.global_transform,b.collision_layer,b.get_child(0).shape.size]
	return a

func cap_probe(holds:Node)->Array:
	var panel:Dictionary=holds.installed[ROAD+"EndHold"]
	var out:Array=[]
	for direction:float in [-1.,1.]:
		for i in 21:
			var u:=lerpf(-4.17,4.17,float(i)/20.)
			var c:=Vector3(panel.xz.x+panel.axis.x*u,float(panel.bottom)+.45,panel.xz.y+panel.axis.y*u)
			var d:=Vector3(panel.axis.y,0.,-panel.axis.x)*.5*direction
			var hit:=ray(c-d,c+d)
			if hit.is_empty() or hit.collider!=panel.body:out.append([])
			else:out.append([hit.position,hit.normal,hit.shape])
	return out

func fail(reason:String)->void:
	push_error(reason)
	quit(2)

func run()->void:
	var input:=OS.get_environment("J08_FULL_MACRO_CANDIDATE")
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(input))
	var canonical:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(QA+"j08-independent-baseline-native.json"))
	if not d is Dictionary or d.replacements.size()!=13 or canonical.floor_state.size()!=98:
		fail("Missing exact macro-only splice evidence");return
	print("J08_FULL_MACRO phase=load")
	var host:Node3D=load(BASE).instantiate()
	print("J08_FULL_MACRO phase=mount")
	root.add_child(host)
	for i in 12:await physics_frame
	print("J08_FULL_MACRO phase=ready")
	var t:=host.get_node("R74Terrain")
	var holds:=host.get_node("RoadBatchHolds")
	var macro:=t.get_node("MacroFormationCollision") as StaticBody3D
	var node:=macro.get_child(0) as CollisionShape3D
	if not holds.closed_ready or holds.installed.size()!=90 or macro.get_child_count()!=1 or node.global_transform!=Transform3D.IDENTITY:
		fail("Original macro/closure owner changed");return
	var shape:=node.shape as ConcavePolygonShape3D
	var original:=shape.get_faces()
	if original.size()!=int(d.original_face_count)*3:
		fail("Original full source face count changed");return
	for rec:Dictionary in d.source_faces:
		var i:=int(rec.source_triangle)*3
		if original.slice(i,i+3)!=packed([rec.local]):
			fail("Original source triplet changed "+str(rec.source_triangle));return
	var ids:Array[RID]=[]
	for spec:Dictionary in holds.installed.values():ids.append(spec.body.get_rid())
	var old:=sample(t,canonical.floor_state,ids)
	var count_before:=exact(canonical.floor_state,old,"retained baseline mismatch")
	var orig_caps:=cap_state(holds)
	var old_panels:=cap_probe(holds)
	if count_before!=98 or old_panels.has([]):
		fail("Unchanged held host failed native baselines");return
	var replacement:=PackedVector3Array()
	var preserved:=0
	for start in range(0,original.size(),3):
		var k:=str(start/3)
		if d.replacements.has(k):
			var step:Dictionary=d.replacements[k]
			if packed([step.source])!=original.slice(start,start+3):
				fail("Splice precondition source mismatch "+k);return
			replacement.append_array(packed(step.replacement))
		else:
			replacement.append_array(original.slice(start,start+3))
			preserved+=1
	if preserved!=int(d.original_face_count)-d.replacements.size():
		fail("Edited macro ordinal count mismatch");return
	var updated:=ConcavePolygonShape3D.new()
	updated.backface_collision=shape.backface_collision
	updated.set_faces(replacement)
	node.shape=updated
	for i in 4:await physics_frame
	var new_rays:=sample(t,canonical.floor_state,ids)
	var count_after:=exact(canonical.floor_state,new_rays,"revised macro mismatch")
	var caps_ok:bool=cap_state(holds)==orig_caps and cap_probe(holds)==old_panels
	if not caps_ok:errors.append("Existing cap dictionary or original panel ray changed")
	print("J08_FULL_MACRO_RESULT ",JSON.stringify({"original_faces":original.size()/3,
		"unchanged_literal_faces":preserved,"candidate_faces":replacement.size()/3,
		"original_exact":count_before,"candidate_exact":count_after,
		"old_caps":orig_caps.size(),"panel_rays":old_panels.size(),"caps_unchanged":caps_ok,
		"errors":errors,"scope":"macro only; old road and caps retained, new shoulder not installed"},"",true,true))
	node.shape=shape
	quit(int(not errors.is_empty()))
