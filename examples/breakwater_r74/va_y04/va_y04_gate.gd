extends SceneTree
var total:=0
var bad:Array=[]
var state: PhysicsDirectSpaceState3D

func _initialize() -> void:
	call_deferred("_run")

func ok(check:bool, msg:Variant) -> void:
	total+=1
	if not check: bad.append(msg)

func y_at(p:Vector2,mask:int)->float:
	var q:=Vector3(p.x,4.0,p.y)
	var r:=state.intersect_ray(PhysicsRayQueryParameters3D.create(q,q-Vector3.UP*8.0,mask))
	return r.position.y if not r.is_empty() else INF

func _run()->void:
	var base:String=get_script().resource_path.get_base_dir()
	var view:Node=load(base.path_join("Y04ClosedServiceApproach.tscn")).instantiate()
	root.add_child(view)
	var grade=view.get_node("Y04Terrain")
	var decor=view.get_node("WorkshopDressing")
	var road:=grade.get_node_or_null("VA_Y04HeldApproachSurface") as StaticBody3D
	var yard:=grade.get_node_or_null("WorkshopApronSurface") as StaticBody3D
	ok(grade.cap_signoff and grade.survey_ok and decor.installed and road!=null and yard!=null, "combined hood loaded")
	if not bad.is_empty():
		print(bad);quit(1);return
	var camera:=view.get_node_or_null("Y04WorkshopReviewCamera") as Camera3D
	ok(camera!=null and camera.current and camera.global_position.distance_to(Vector3(-72,19,197))<.001,"named approach camera")
	ok(road.collision_layer==1 and yard.collision_layer==1,"normal floor layers")
	for n in 4: await physics_frame
	state=root.world_3d.direct_space_state
	var g:=Vector2(-89,215)
	var t:Vector2=(grade.as_xz(grade.source.source_road_anchor_xz)-g).normalized()
	var side:=Vector2(-t.y,t.x)
	var box:=BoxShape3D.new()
	box.size=Vector3(4.8,2.1,2.0)
	var q:=PhysicsShapeQueryParameters3D.new()
	q.shape=box
	q.transform=Transform3D(Basis(Vector3.UP,atan2(-t.y,t.x)),Vector3(-83.1,1.40,214.67))
	q.motion=Vector3(-4.2,0,.255)
	q.collision_mask=1
	var bag:=state.cast_motion(q)
	ok(bag[0]<.98 and bag[0]>.25,"normal world closed gate stops envelope")
	var front:=state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-84,1.5,215),Vector3(-92,1.5,215),1))
	ok(not front.is_empty() and String(front.collider.name).begins_with("LockedGateLeaf"),"actual inherited gate leaf")
	road.collision_layer=4
	yard.collision_layer=2
	for child in decor.find_children("*","StaticBody3D",true,false):
		child.collision_layer=8
	for child in view.get_node("Architecture").find_children("*","StaticBody3D",true,false):
		child.collision_layer=8
	for n in 3: await physics_frame
	var xz:PackedVector2Array=grade.outline
	var worst:=0.0
	var max_seam:=0.0
	for i in range(42):
		var med:=lerpf(.003,.997,float(i)/41)
		var p0:=xz[0].lerp(xz[3],med)
		var p1:=xz[1].lerp(xz[2],med)
		for j in range(55):
			var p:=p0.lerp(p1,lerpf(.003,.997,float(j)/54))
			var height:=y_at(p,4)
			var e:=absf(grade.macro(p.x,p.y)-height)
			worst=maxf(worst,e)
			ok(e<.002 and is_inf(y_at(p,1)) and is_inf(y_at(p,2)),["unique stub floor",p,e])
	for i in 4:
		var a:=xz[i]
		var b:=xz[(i+1)%4]
		var u:Vector2=(b-a).normalized()
		var inside:=Vector2(-u.y,u.x)
		var opposite:=2 if i==3 else 1
		for j in range(61):
			var p:=a.lerp(b,lerpf(.007,.993,float(j)/60))
			var near:=p+inside*.002
			var far:=p-inside*.002
			var diff:=absf(y_at(near,4)-y_at(far,opposite))
			max_seam=maxf(max_seam,diff)
			ok(diff<.002 and is_inf(y_at(near,opposite)) and is_inf(y_at(far,4)),["seam",i,j,diff])
	for step in 27:
		var r0:Vector2=grade.as_xz(grade.source.reserved_n04_baseline[0])
		var r1:Vector2=grade.as_xz(grade.source.reserved_n04_baseline[1])
		var dir:Vector2=(r1-r0).normalized()
		var west:=Vector2(-dir.y,dir.x)
		var tp:=lerpf(.10,.30,float(step)/26)
		for setback: float in [0.0,3.5,5.5]:
			var n:=r0.lerp(r1,tp)+west*setback
			ok(is_finite(y_at(n,1)) and is_inf(y_at(n,4)),["N04 remains uncut",n])
	# Collision cylinder/box tests in the strip: lighter than an HGV, without
	# trying the unavailable road or penetrating the existing locked leaf.
	var swept:=0
	for lane: float in [-1.35,0.0,1.35]:
		var a:=g+t*6.9+side*lane
		var d:=g+t*3.1+side*lane
		var short_box:=BoxShape3D.new()
		short_box.size=Vector3(2.7,1.8,1.6)
		q.shape=short_box
		q.transform=Transform3D(Basis(Vector3.UP,atan2(-t.y,t.x)),Vector3(a.x,1.24,a.y))
		q.motion=Vector3(d.x-a.x,0,d.y-a.y)
		q.collision_mask=15
		var moved:=state.cast_motion(q)
		ok(moved[0]>.999,["held approach swept space",lane,moved])
		swept+=1
	print(JSON.stringify({"checks":total,"failure_count":bad.size(),"first_failures":bad.slice(0,8),"approach_faces":grade.approach.size()/3,"outer_max_seam_m":max_seam,"max_surface_error_m":worst,"approach_probe_sweeps":swept,"locked_gate":true,"n04_surface_untouched":true,"survey_release":"closed hold"}))
	quit(0 if bad.is_empty() else 1)
