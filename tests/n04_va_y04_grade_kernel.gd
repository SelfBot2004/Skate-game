extends SceneTree
const F:=preload("res://examples/breakwater_r74/n04_va_y04/N04VAY04HeldGradeQA.tscn")
const OLD_ROAD:=preload("res://examples/breakwater_r74/n04_join/n04_y05_join.gd")
const OLD_VA:=preload("res://examples/breakwater_r74/va_y04/va_y04_ground.gd")
const T:=preload("res://examples/breakwater_r74/n04_va_y04/held_grade.gd")
var failures:Array[String]=[]
var checks:=0
var max_error:=0.
var peeled:=0
var stop_hits:=0
var state:PhysicsDirectSpaceState3D
var edge_counts:=[0,0]
var max_old_edge:=0.
var paved_seam_hits:=0

func _initialize()->void: run.call_deferred()

func ck(ok:bool, msg:String)->void:
	checks+=1
	if not ok and failures.size()<80:failures.append(msg)

func cast(from:Vector3,to:Vector3,omit:Array[RID]=[])->Dictionary:
	return state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,omit))

func prove_native_edges(f:Node3D)->void:
	var road:=OLD_ROAD.new()
	road.grid=road.load_json(road.TERRAIN).grid
	road.n04_spans.assign([Vector2(17,65),Vector2(76,110),Vector2(139,165)])
	ck(road._basin_prepare(road._basin_road_configuration()),"old N04 generator approved")
	var i:=0
	for span:Vector2 in [Vector2(17,65),Vector2(76,110)]:
		var station:=65. if i==0 else 76.
		var native:=road._basin_build(span)
		ck(not native.is_empty(),"old N04 generated true carpet proof")
		if native.is_empty():continue
		var part:Dictionary=native.parts.Carriageway
		var unique:Dictionary={}
		for j:int in part.coords.size():
			if absf(part.coords[j].x-station)<.0001:
				unique[part.coords[j].y]=part.faces[j]
		ck(unique.size()==7,"old asphalt station includes crown, sides and exact full-width points")
		for raw:Array in f.source.n04_road_portals[i]:
			var actual:=T.v3(raw)
			var match_dist:=INF
			for n:Vector3 in unique.values():match_dist=minf(match_dist,n.distance_to(actual))
			ck(match_dist<.00008,"N04 exact prior asphalt edge "+str(actual)+" delta "+str(match_dist))
			max_old_edge=maxf(max_old_edge,match_dist)
			edge_counts[0]+=1
		i+=1
	road.free()
	var old_va:=OLD_VA.new()
	ck(old_va.prepare_workshop() and old_va.prepare_approach(),"old VA‑Y04 native approach register and quad validated")
	var old_a:Vector2=old_va.outline[1]
	var old_b:Vector2=old_va.outline[2]
	var d:Vector2=old_b-old_a
	var step:float=old_va.grid.step
	var ox:float=old_va.grid.x_origin
	var oz:float=old_va.grid.z_origin
	for ix:int in range(floori((minf(old_a.x,old_b.x)-ox)/step)-1,ceili((maxf(old_a.x,old_b.x)-ox)/step)+1):
		for iz:int in range(floori((minf(old_a.y,old_b.y)-oz)/step)-1,ceili((maxf(old_a.y,old_b.y)-oz)/step)+1):
			var x:=ox+ix*step
			var z:=oz+iz*step
			var a:=Vector3(x,old_va.macro(x,z),z)
			var b:=Vector3(x+step,old_va.macro(x+step,z),z)
			var c:=Vector3(x,old_va.macro(x,z+step),z+step)
			var e:=Vector3(x+step,old_va.macro(x+step,z+step),z+step)
			old_va.cut_additional([[a,b,c],[b,e,c]],Rect2(x,z,step,step))
	var old_edges:Array=[]
	for j:int in range(0,old_va.approach.size(),3):
		for k:int in 3:
			var a:Vector3=old_va.approach[j+k]
			var b:Vector3=old_va.approach[j+((k+1)%3)]
			var dist_a:=absf(d.cross(Vector2(a.x,a.z)-old_a))/d.length()
			var dist_b:=absf(d.cross(Vector2(b.x,b.z)-old_a))/d.length()
			if dist_a<.00002 and dist_b<.00002 and a.distance_to(b)>.00002:
				old_edges.append([a,b])
	ck(not old_edges.is_empty(),"actual old driveway clipping produces the pinned boundary edges")
	var va_points:Array=f.source.retained_va_macro_portal
	for j:int in va_points.size()-1:
		for t:float in [0.,.21,.5,.83,1.]:
			var p:=T.v3(va_points[j]).lerp(T.v3(va_points[j+1]),t)
			var match_dist:=INF
			for e:Array in old_edges:match_dist=minf(match_dist,p.distance_to(Geometry3D.get_closest_point_to_segment(p,e[0],e[1])))
			ck(match_dist<.00008,"VA-Y04 exact old clipped floor edge "+str(p)+" delta "+str(match_dist))
			max_old_edge=maxf(max_old_edge,match_dist)
			edge_counts[1]+=1
	old_va.free()

func run()->void:
	var f:=F.instantiate() as Node3D
	root.add_child(f)
	for i in 3:await physics_frame
	state=f.get_world_3d().direct_space_state
	ck(f.paved!=null and f.holds.size()==3,"exact one pavement and three physical stops")
	if f.paved==null or f.holds.size()!=3:
		quit(1)
		return
	prove_native_edges(f)
	var caps:Array[RID]=[]
	for panel:StaticBody3D in f.holds:caps.append(panel.get_rid())
	var omit:=caps.duplicate()
	omit.append(f.paved.get_rid())
	for face:Array in f.source.asphalt_triangle_faces:
		var a:=T.v3(face[0])
		var b:=T.v3(face[1])
		var c:=T.v3(face[2])
		for w:Vector3 in [Vector3(.3,.4,.3),Vector3(.58,.19,.23),Vector3(.22,.64,.14)]:
			var at:=a*w.x+b*w.y+c*w.z
			var hit:=cast(at+Vector3.UP*.13,at-Vector3.UP*.13,caps)
			var exists:bool=not hit.is_empty() and hit.collider==f.paved
			ck(exists,"missing top "+str(at))
			if exists:
				var err:=absf(hit.position.y-at.y)
				max_error=maxf(err,max_error)
				ck(err<.0005,"height "+str(at)+" delta "+str(err))
			var collision:=cast(at+Vector3.UP*.13,at-Vector3.UP*.13,omit)
			ck(collision.is_empty(),"second floor "+str(at))
			peeled+=int(collision.is_empty())
	var seam:Array=f.source.shared_branch_seam
	for j:int in seam.size()-1:
		var p:=T.v3(seam[j]).lerp(T.v3(seam[j+1]),.5)
		var t:=T.v3(seam[j+1])-T.v3(seam[j])
		var n:=Vector3(t.z,0.,-t.x).normalized()
		for dist:float in [-.005,-.001,.001,.005]:
			var q:=p+n*dist
			var hit:=cast(q+Vector3.UP*.08,q-Vector3.UP*.08,caps)
			var ok:bool=not hit.is_empty() and hit.collider==f.paved and absf(hit.position.y-q.y)<.0006
			ck(ok,"welded internal road/driveway grade contact "+str(q))
			paved_seam_hits+=int(ok)
	for i:int in f.holds.size():
		var row:Array=f.source.cap_specs[i]
		var center:=T.v3(row[0])+Vector3.UP*.52
		var cross:=Vector3(row[1][0],0.,row[1][1])
		var normal:=Vector3(cross.z,0.,-cross.x)
		for q:float in [-.485,-.25,0.,.25,.485]:
			for sign_:float in [-1.,1.]:
				var p:=center+cross*float(row[2])*q
				var h:=cast(p-normal*.52*sign_,p+normal*.52*sign_)
				var ok:bool=not h.is_empty() and h.collider==f.holds[i]
				stop_hits+=int(ok)
				ck(ok,"wrong barrier "+str(i))
	print("N04_VAY04_GRADE "+JSON.stringify({"checks":checks,"errors":failures,"max_grade_delta_mm":max_error*1000.,
		"collision_triangles":f.source.asphalt_triangle_faces.size(),"one_surface_paired_probes":peeled,
		"bidirectional_cap_rays":stop_hits,"road_source_edge_points":edge_counts[0],"driveway_source_edge_points":edge_counts[1],
		"max_old_source_edge_error_mm":max_old_edge*1000.,"two_sided_grade_contacts":paved_seam_hits,
		"scope":"Standalone exact asphalt and cap kernel: no world integration, retained-gate approval, vehicle swept path or route credit."}))
	quit(0 if failures.is_empty() else 1)
