extends SceneTree
# Isolated old pavement + relocated return. Does not load the original map.
var checks:=0
var errors:Array[String]=[]
var max_height_error:=0.
var max_seam_error:=0.

func _initialize()->void:
	run.call_deferred()

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok and errors.size()<32: errors.append(label)

func v(a:Array)->Vector3:
	return Vector3(a[0],a[1],a[2])

func body(label:String,faces:Array)->StaticBody3D:
	var tris:=PackedVector3Array()
	for tri:Array in faces:
		for p:Array in tri: tris.append(v(p))
	var output:=StaticBody3D.new()
	output.name=label
	var bounds:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=false
	shape.set_faces(tris)
	bounds.shape=shape
	output.add_child(bounds)
	root.add_child(output)
	return output

func ray(p:Vector3,excluded:Array[RID]=[])->Dictionary:
	var props:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.20,p-Vector3.UP*.20,1,excluded)
	props.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(props)

func run()->void:
	var args:=OS.get_cmdline_user_args()
	if args.size()!=1:
		printerr("Expected exactly one packed W402 grade payload")
		quit(2)
		return
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(args[0]))
	if not parsed is Dictionary:
		printerr("W402 grade payload could not be read")
		quit(2)
		return
	var data:Dictionary=parsed
	var a:Array=data.candidate_faces
	var b:Array=[]
	for tri:Dictionary in data.original_pavement_faces:
		var row:Array=[]
		for p:Dictionary in tri.v: row.append(p.xyz)
		b.append(row)
	check(a.size()==1616 and b.size()==30,"Expected compact face counts")
	var replacement:=body("RelocatedReturn",a)
	var protected:=body("OriginalPavement",b)
	await physics_frame
	await physics_frame
	var correct:=0
	for group:Array in [[a,replacement],[b,protected]]:
		var owner:StaticBody3D=group[1]
		var skip:Array[RID]=[owner.get_rid()]
		for i in group[0].size():
			var coordinates:Array=group[0][i]
			var p:Vector3=(v(coordinates[0])+v(coordinates[1])+v(coordinates[2]))/3.
			var hit:=ray(p)
			var is_owner:bool=not hit.is_empty() and hit.collider==owner and hit.normal.y>.95
			check(is_owner,"%s face %d direct owner" % [owner.name,i])
			if is_owner:
				correct+=1
				var h:=absf(hit.position.y-p.y)
				max_height_error=maxf(max_height_error,h)
				check(h<=.00010,"%s face %d height residual" % [owner.name,i])
			check(ray(p,skip).is_empty(),"%s face %d double floor" % [owner.name,i])
	var seam:Array=data.deck_edge_ring
	var seam_pairs:=0
	for i in seam.size()-1:
		var s0:=v(seam[i].xyz)
		var s1:=v(seam[i+1].xyz)
		# The old footway lies on the negative-X side of this surveyed join.
		var toward_path:=Vector3(-absf(s1.z-s0.z),0.,absf(s1.x-s0.x)).normalized()
		for u in [.2,.5,.8]:
			var q:=s0.lerp(s1,u)
			var left:=ray(q+toward_path*.002)
			var right:=ray(q-toward_path*.002)
			var ok:bool=not left.is_empty() and not right.is_empty() and left.collider==protected and right.collider==replacement
			check(ok,"Seam %d %s has separate correct owners" % [i,u])
			if ok:
				seam_pairs+=1
				var h:=maxf(absf(left.position.y-q.y),absf(right.position.y-q.y))
				check(h<=.00020,"Seam %d %s follows exact ring heights" % [i,u])
				max_seam_error=maxf(max_seam_error,h)
	print("W402_RELOCATED_DECK_COMPACT "+JSON.stringify({
		"scope":"ISOLATED_NATIVE_DECK_RING, NO MACRO OR RIDER",
		"checks":checks,"errors":errors,"centroid_owners":correct,"seam_pairs":seam_pairs,
		"max_centroid_residual_mm":max_height_error*1000.,"max_seam_residual_mm":max_seam_error*1000.}))
	quit(0 if errors.is_empty() else 1)
