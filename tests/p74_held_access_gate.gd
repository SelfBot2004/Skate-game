extends SceneTree
const ENTRY:=preload("res://examples/breakwater_r74/p74_held_access/P74HeldAccessQA.tscn")
const ID:="R401P74HeldAccess"
var checks:=0
var failures:=[]
var max_error:=0.
func _initialize()->void: run.call_deferred()
func check(ok:bool,w:Variant)->void:
	checks+=1
	if not ok: failures.append(w)
func ray(a:Vector3,b:Vector3)->Dictionary:
	var q:=PhysicsRayQueryParameters3D.create(a,b,1)
	q.hit_back_faces=false
	return root.world_3d.direct_space_state.intersect_ray(q)
func floor_hit(t:Node,s:float,u:float)->Dictionary:
	var c:Vector3=t.batch_center_at(ID,s)
	var n:Vector2=t.batch_right_at(ID,s)
	var p:=Vector3(c.x+n.x*u,t.batch_surface_y(ID,s,u),c.z+n.y*u)
	return ray(p+Vector3.UP*.038,p-Vector3.UP*.027)
func run()->void:
	var scene:=ENTRY.instantiate()
	root.add_child(scene)
	for j in 30: await physics_frame
	var t:=scene.get_node("R74Terrain")
	var hd:=scene.get_node("P74DrivewayHold")
	var h:=scene.get_node("RoadBatchHolds")
	check(t.batch_rejected.is_empty(),t.batch_rejected)
	check(t.road_rows.size()==44 and absf(t.stats.get("batch_length_m",0.)-657.75)<.001,"retained 645m plus 12.75m")
	check(h.closed_ready and h.installed.size()==88,"86 retained and two physical road caps")
	check(hd.closed_ready,"driveway-side works closure")
	if not t._batch_by_id.has(ID) or not hd.closed_ready or not h.closed_ready:
		print("P74_ACCESS ",JSON.stringify({"checks":checks,"failures":failures}))
		quit(1)
		return
	var roadcaps:Array=[]
	var side_guard:Dictionary=hd.installed.P74DWorksHold
	for j in 69:
		var s:=lerpf(74.12,85.64,(j+.223)/69.)
		for u:float in [-4.29,-4.05,-3.72,-3.58,-2.81,-.33,.11,1.69,3.59,3.71,4.06,4.28]:
			var hit:=floor_hit(t,s,u)
			var err:=absf(hit.position.y-t.batch_surface_y(ID,s,u)) if not hit.is_empty() else INF
			if is_finite(err):max_error=maxf(max_error,err)
			check(not hit.is_empty() and String(hit.collider.get_parent().name).begins_with(ID) and err<=.008,["asphalt and verge",s,u,err])
	for s in [78.12,79.03,80.18,81.27,82.19]:
		var lane:=floor_hit(t,s,-3.648)
		var flank:=floor_hit(t,s,-3.702)
		var west:=floor_hit(t,s,3.701)
		var west_lane:=floor_hit(t,s,3.648)
		check(not lane.is_empty() and not flank.is_empty() and absf(lane.position.y-flank.position.y)<.012,["flush P74 access",s])
		check(not west.is_empty() and not west_lane.is_empty() and west.position.y-west_lane.position.y>.045,["opposing kerb stays raised",s])
	for tail in ["StartHold","EndHold"]:
		var spec:Dictionary=h.installed[ID+tail]
		roadcaps.append(pack(spec.footprint))
		check_guard(spec)
	check_guard(side_guard)
	var exact:=[]
	for cut in t.p74_native_cuts:
		var poly:=[]
		for p:Vector3 in cut.verts: poly.append([p.x,p.z])
		exact.append(poly)
	var side_axis:Vector2=side_guard.axis
	var normal:=Vector2(side_axis.y,-side_axis.x)
	var q:Vector2=side_guard.xz
	var v:Vector2=side_axis*side_guard.width*.5
	var d:=normal*float(hd.DEPTH)*.5
	var hard:=[]
	from_carriageway(t,hard)
	var path:=OS.get_environment("P74_SHAPES")
	if not path.is_empty():
		var f:=FileAccess.open(path,FileAccess.WRITE)
		f.store_string(JSON.stringify({"cuts":exact,"road_caps":roadcaps,"driveway_cap":pack(PackedVector2Array([q-v-d,q+v-d,q+v+d,q-v+d])),"asphalt":hard}))
	print("P74_ACCESS ",JSON.stringify({"checks":checks,"failure_count":failures.size(),"failures":failures.slice(0,40),"new_hard_m":12.75,"max_surface_delta_mm":max_error*1000.,"retained_hard_m":645.,"native_cut_quads":exact.size()}))
	quit(int(not failures.is_empty()))
func pack(points:PackedVector2Array)->Array:
	var result:=[]
	for p:Vector2 in points: result.append([p.x,p.y])
	return result
func check_guard(spec:Dictionary)->void:
	var axis:Vector2=spec.axis
	var n:=Vector2(axis.y,-axis.x)
	for fraction in [-.46,-.28,0.,.28,.46]:
		var q:Vector2=spec.xz+axis*float(spec.width)*fraction
		for side:float in [-1.,1.]:
			var p:=Vector3(q.x,spec.bottom+.46,q.y)
			var dv:=Vector3(n.x,0.,n.y)*.31*side
			var hit:=ray(p+dv,p-dv)
			check(not hit.is_empty() and hit.collider==spec.body,["actual stop",spec.id,fraction,side])

func from_carriageway(t:Node,result:Array)->void:
	for block:Dictionary in t._batch_parts:
		if block.row.id!=ID: continue
		var faces:PackedVector3Array=block.parts.Carriageway.faces
		for j in range(0,faces.size(),3):
			var tri:=[]
			for k in 3: tri.append([faces[j+k].x,faces[j+k].z])
			result.append(tri)
