extends SceneTree
const PREVIEW := preload("res://examples/breakwater_r74/j19_connection/BreakwaterJ19EastJoinQA.tscn")
const BASELINE := preload("res://examples/breakwater_r74/j19_shared/BreakwaterJ19ClosedGradeQA.tscn")
var checks:=0
var errors:Array[String]=[]
func _initialize()->void: run.call_deferred()
func check(ok:bool,name:String)->void:
	checks+=1
	if not ok and errors.size()<30:errors.append(name)
func cast(space:PhysicsDirectSpaceState3D,p:Vector2,exclude:Array[RID]=[])->Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,5.,p.y),Vector3(p.x,-2.,p.y),1,exclude))
func rid_for(scene:Node,path:String)->RID:
	return (scene.get_node(path) as StaticBody3D).get_rid()
func cap_signature(holder:Node,key:String)->Array:
	var spec:Dictionary=holder.get("installed").get(key,{})
	var body:=spec.get("body") as StaticBody3D
	return [] if body==null else [body.global_transform,body.get_child(0).shape.size]
func signature(node:StaticBody3D)->Array:
	var shape:Variant=node.get_child(0).shape
	var d:Dictionary={"transform":node.global_transform,"layer":node.collision_layer,"type":shape.get_class()}
	if shape is ConcavePolygonShape3D:
		d.faces=shape.get_faces().to_byte_array().hex_encode().sha256_text()
	if shape is BoxShape3D:d.size=shape.size
	if shape is CylinderShape3D:d.size=[shape.radius,shape.height]
	return [d]
func stock_shapes(map:Node)->Dictionary:
	var bag={}
	for b:StaticBody3D in map.find_children("*","StaticBody3D",true,false):
		var path:=str(map.get_path_to(b))
		if path.ends_with("MacroFormationCollision") or path.begins_with("R74Terrain/J19Pad") or path.contains("E05WestTieInCaps") or path.begins_with("J19PadHolds/") or path=="E05WestHolds/E05Section01StartHold":
			continue
		if b.name.begins_with("@") or b.get_child_count()<1 or not b.get_child(0) is CollisionShape3D:continue
		bag[path]=signature(b)
	return bag
func retained_far_feather(scene:Node,anchor:Vector2,inward:Vector2)->PackedVector3Array:
	var stone:=scene.get_node("R74Terrain/E05WestTieInCaps/Collision").get_child(0) as CollisionShape3D
	var old:PackedVector3Array=stone.shape.get_faces()
	var kept:=PackedVector3Array()
	for i in range(0,old.size(),3):
		var m:Vector3=(old[i]+old[i+1]+old[i+2])/3.
		if (Vector2(m.x,m.z)-anchor).dot(inward)<-5.:
			kept.append_array([old[i],old[i+1],old[i+2]])
	return kept
func run()->void:
	var scene:=PREVIEW.instantiate() as Node3D
	root.add_child(scene)
	for i in 15:await physics_frame
	var t:=scene.get_node("R74Terrain")
	if t.get("east_join_accepted")!=true or t.get("j19_ready")!=true:
		print("J19_EAST_JOIN ",JSON.stringify({"checks":0,"errors":[str(t.get("j19_reason"))]}))
		quit(1)
		return
	var prior:=stock_shapes(scene)
	var world:=scene.get_world_3d().direct_space_state
	var east:Dictionary=t.j19_portals.east
	var anchor:=Vector2(east.xz[0],east.xz[1])
	var normal:=Vector2(east.right_xz[0],east.right_xz[1])
	var inward:=Vector2(east.inward_xz[0],east.inward_xz[1])
	var macros:=scene.find_children("MacroFormationCollision","StaticBody3D",true,false)
	check(macros.size()==1,"sole macro terrain")
	var cap=scene.get_node("J19PadHolds")
	var ecap=scene.get_node("E05WestHolds")
	check(cap.installed.size()==2 and cap.installed.has("J19NorthPadHold") and cap.installed.has("J19SouthPadHold"),"two still closed grade approaches")
	check(ecap.installed.size()==1 and ecap.installed.has("E05Section01EndHold"),"only preserved E05 outer cap")
	var outer:=cap_signature(ecap,"E05Section01EndHold")
	var far_feather:=retained_far_feather(scene,anchor,inward)
	var ncap:=cap_signature(cap,"J19NorthPadHold")
	var scap:=cap_signature(cap,"J19SouthPadHold")
	var floor_probe:=0
	var unstacked:=0
	var worst_jump:=0.
	var rows:={}
	for u:float in [-5.25,-4.56,-3.67,-3.3,-2.,-1.,0.,1.,2.,3.3,3.67,4.56,5.25]:
		var inner_y:=0.
		var outer_y:=0.
		for d:float in [-1.,-.5,-.25,-.08,-.025,-.008,.008,.025,.08,.25,.5,1.,1.4]:
			var p:=anchor+normal*u+inward*d
			var hit:=cast(world,p)
			floor_probe+=1
			if hit.is_empty():
				check(false,"unsupported "+str([u,d]))
				continue
			var target:=str(scene.get_path_to(hit.collider))
			var prefix:="R74Terrain/E05West" if d<0 else "R74Terrain/J19Pad"
			check(target.begins_with(prefix),"wrong single floor owner "+str([u,d])+" "+target)
			var exclude:Array[RID]=[hit.collider.get_rid()]
			var ghost:=cast(world,p,exclude)
			check(ghost.is_empty(),"duplicate support "+str([u,d])+" "+(str(scene.get_path_to(ghost.collider)) if not ghost.is_empty() else ""))
			unstacked+=1 if ghost.is_empty() else 0
			if d==-.008:outer_y=hit.position.y
			if d==.008:inner_y=hit.position.y
		var jump:=absf(inner_y-outer_y)*1000.
		worst_jump=maxf(worst_jump,jump)
		check(jump<2.0,"visible edge step exceeds 2mm across 16mm "+str([u,jump]))
		rows[str(u)]={"depth_span_m":.016,"height_jump_mm":jump}
	var gained:float=t.j19_projection_m2
	scene.queue_free()
	await process_frame
	await physics_frame
	var baseline:=BASELINE.instantiate() as Node3D
	root.add_child(baseline)
	for i in 12:await physics_frame
	var bcap=baseline.get_node("J19PadHolds")
	var ebase=baseline.get_node("E05WestHolds")
	check(bcap.installed.size()==3 and ebase.installed.size()==2,"old opt-in fixtures still fully closed")
	check(outer==cap_signature(ebase,"E05Section01EndHold"),"exact unchanged E05 outer cap")
	check(far_feather.size()>0 and far_feather==retained_far_feather(baseline,anchor,inward),"exact unchanged E05 outer terrain feather triangles")
	check(ncap==cap_signature(bcap,"J19NorthPadHold") and scap==cap_signature(bcap,"J19SouthPadHold"),"exact unchanged incoming north/south caps")
	var expected:=stock_shapes(baseline)
	for k:String in expected:
		check(prior.get(k)==expected[k],"inherited shape changed "+k)
	print("J19_EAST_JOIN ",JSON.stringify({"checks":checks,"errors":errors,"control_shapes":expected.size(),
		"unstacked_rays":unstacked,"floor_rays":floor_probe,"max_16mm_bracket_jump_mm":worst_jump,"xz_profile":rows,
		"formed_area_m2":gained,"geometry_only":true,"preserved_terminal_caps":3,"preserved_e05_far_feather_triangles":far_feather.size()/3}))
	quit(int(not errors.is_empty()))
