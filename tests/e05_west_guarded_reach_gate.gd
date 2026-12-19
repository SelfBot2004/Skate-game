extends "res://tests/e01_customs_join_gate.gd"
const FIXTURE := "res://examples/breakwater_r74/e05_west_reach/E05WestGuardedReachQA.tscn"
const ORIGINAL := Vector2(12.25,27.75)
const SPAN := Vector2(10.,31.)
class Legacy:
	extends "res://examples/breakwater_r74/terrain/e05_west_recovered.gd"
	func _ready()->void:pass

func poly(points:Variant)->Array:
	var out:Array=[]
	for p:Variant in points:
		out.append([p.x,p.z] if p is Vector3 else [p.x,p.y])
	return out

func is_new_support(hit:Dictionary)->bool:
	return not hit.is_empty() and String(hit.collider.get_parent().name).begins_with("E05West")

func finish(report:Dictionary)->void:
	report["checks"]=checks
	report["failure_count"]=errors.size()
	report["failures"]=errors.slice(0,20)
	print("E05_WEST_GUARDED_REACH ",JSON.stringify(report))
	quit(int(not errors.is_empty()))

func run()->void:
	var inst:Node3D=load(FIXTURE).instantiate()
	root.add_child(inst)
	for i in 24:
		await physics_frame
	var t:=inst.get_node("R74Terrain")
	var gates:=inst.get_node("E05WestHolds")
	check(t.e05_west_installed and t.e05_west_spans==[SPAN],"full native reach built")
	check(gates.closed_ready and gates.installed.size()==2,"two physical outer stops")
	if not errors.is_empty():
		finish({})
		return
	var old:=Legacy.new()
	old.grid=t.grid
	var ready:=old._e05_west_prepare()
	check(ready,"original geometry recipe valid")
	var recipe:Dictionary=old._e05_west_build(ORIGINAL) if ready else {}
	check(not recipe.is_empty(),"original kernel emitted")
	old.free()
	var preserved:=0
	if not recipe.is_empty():
		for region:String in t.P75_REGIONS:
			if region=="TieInCaps":continue
			var coordinates:PackedVector2Array=t._e05_west_parts[0][region].coords
			var faces:PackedVector3Array=t._e05_west_parts[0][region].faces
			var kept:=PackedVector3Array()
			for i in range(0,faces.size(),3):
				if coordinates[i].x>=ORIGINAL.x and coordinates[i+1].x>=ORIGINAL.x and coordinates[i+2].x>=ORIGINAL.x and coordinates[i].x<=ORIGINAL.y and coordinates[i+1].x<=ORIGINAL.y and coordinates[i+2].x<=ORIGINAL.y:
					kept.append_array(faces.slice(i,i+3))
			check(kept==recipe.parts[region].faces,["exact old hard faces",region,kept.size(),recipe.parts[region].faces.size()])
			preserved+=kept.size()
	check(preserved>0,"positive old preserved face vertices")
	var floors:=0
	var sole:=0
	var maximum:=0.
	for i in 193:
		var s:=lerpf(SPAN.x+.23,SPAN.y-.231,float(i)/192.)
		for u:float in [-5.22,-4.23,-3.485,-1.7,-.18,0.,.18,1.7,3.485,4.23,5.22]:
			var p:Vector3=t._e05_west_xyz(s,u,SPAN)
			var h:=ray(p+Vector3.UP*.046,p-Vector3.UP*.067)
			var error:=absf(h.position.y-p.y) if not h.is_empty() else INF
			check(is_new_support(h) and error<=.008,["native support",s,u,error])
			if is_finite(error):
				maximum=maxf(error,maximum)
			floors+=1
			if u==0. and not h.is_empty():
				check(ray(p+Vector3.UP*.055,p-Vector3.UP*.11,h.rid).is_empty(),["sole support",s])
				sole+=1
	var old_seams:=0
	for s:float in [ORIGINAL.x,ORIGINAL.y]:
		for u:float in [-5.21,-3.33,0.,3.33,5.21]:
			var a:Vector3=t._e05_west_xyz(s-.48,u,SPAN)+Vector3.UP*.50
			var b:Vector3=t._e05_west_xyz(s+.48,u,SPAN)+Vector3.UP*.50
			check(ray(a,b).is_empty() and ray(b,a).is_empty(),["replaced interior stop clear",s,u])
			old_seams+=2
	var cap_polys:Array=[]
	var cap_rays:=0
	var cap_sweeps:=0
	var capsule:=CapsuleShape3D.new()
	capsule.radius=.22
	capsule.height=1.49
	for cap:Dictionary in gates.installed.values():
		cap_polys.append(poly(cap.footprint))
		var front:=Vector3(-cap.axis.y,0.,cap.axis.x)
		check(float(cap.terminal)==SPAN.x or float(cap.terminal)==SPAN.y,["terminal",cap.terminal])
		for u:float in [-.44,-.27,0.,.27,.44]:
			var xy:Vector2=cap.xz+cap.axis*float(cap.width)*u
			var mid:=Vector3(xy.x,cap.bottom+.64,xy.y)
			for side:float in [-1.,1.]:
				var d:=front*.75*side
				var h:=ray(mid+d,mid-d)
				check(not h.is_empty() and h.collider==cap.body,["exact bidirectional stop",cap.id,u,side])
				cap_rays+=1
				var q:=PhysicsShapeQueryParameters3D.new()
				q.shape=capsule
				q.transform=Transform3D(Basis.IDENTITY,mid+d+Vector3.UP*.36)
				q.motion=-d*2.
				q.collision_mask=1
				var travel:=root.world_3d.direct_space_state.cast_motion(q)
				check(travel.size()==2 and travel[0]>.0 and travel[1]<1.,["capsule physical stop",cap.id,u,side])
				cap_sweeps+=1
	var cuts:Array=[]
	for cut:Dictionary in t._e05_west_cuts:
		cuts.append(poly(cut.verts))
	var asphalt:Array=[]
	var collider:CollisionShape3D=t.get_node("E05WestCarriageway/Collision").get_child(0)
	var vertices:PackedVector3Array=collider.shape.get_faces()
	for i in range(0,vertices.size(),3):
		asphalt.append(poly([collider.to_global(vertices[i]),collider.to_global(vertices[i+1]),collider.to_global(vertices[i+2])]))
	var file:=OS.get_environment("E05_WEST_GUARDED_FOOTPRINT")
	check(not file.is_empty(),"output exact footprints destination")
	var out:=FileAccess.open(file,FileAccess.WRITE) if not file.is_empty() else null
	check(out!=null,"opened exact footprints output")
	if out!=null:
		out.store_string(JSON.stringify({"whole":cuts,"asphalt":asphalt,"caps":cap_polys}))
	check(inst.find_children("MacroFormationCollision","StaticBody3D",true,false).size()==1,"one native macro floor")
	finish({"new_hard_m":5.5,"new_lower_hard_m":2.25,"new_upper_hard_m":3.25,"closed_hard_m":21.0,"new_lower_s_m":[10.,12.25],"new_upper_s_m":[27.75,31.],"floor_rays":floors,"sole_rays":sole,"max_floor_delta_mm":maximum*1000.,"retained_old_hard_vertices":preserved,"old_stop_clearances":old_seams,"cap_rays":cap_rays,"cap_sweeps":cap_sweeps})
