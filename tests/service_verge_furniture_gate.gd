extends SceneTree
const SCENES := "res://examples/breakwater_r74/"
var route := "E03" if "--e03" in OS.get_cmdline_user_args() else "E06"
var road_prefix := "E03Central" if route=="E03" else "E06Workshop"
var native_prefix := "e03_central" if route=="E03" else "r401_central"
var baseline := SCENES+("BreakwaterR74E03CentralRecoveredQA.tscn" if route=="E03" else "BreakwaterR74E06WorkshopClosedQA.tscn")
var candidate := SCENES+"BreakwaterR74"+route+"ServiceVergeQA.tscn"
var checks := 0
var errors: Array = []

func _initialize()->void:
	run.call_deferred()

func check(value:bool,key:Variant)->void:
	checks+=1
	if not value:errors.append(key)

func ray(a:Vector3,b:Vector3)->Dictionary:
	return root.world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))

func shapes(scene:Node)->Dictionary:
	var locks:Dictionary={}
	for body:StaticBody3D in scene.find_children("*","StaticBody3D",true,false):
		for shape:CollisionShape3D in body.find_children("*","CollisionShape3D",true,false):
			var info:Variant=shape.shape.get_faces() if shape.shape is ConcavePolygonShape3D else shape.shape.size if shape.shape is BoxShape3D else Vector2(shape.shape.radius,shape.shape.height) if shape.shape is CylinderShape3D else shape.shape.get_class()
			var hash:=HashingContext.new()
			hash.start(HashingContext.HASH_SHA256)
			hash.update(var_to_bytes(info))
			locks[str(scene.get_path_to(body))+"#"+str(shape.get_index())]=[shape.global_transform,body.collision_layer,hash.finish().hex_encode()]
	return locks

func run()->void:
	var scene:Node3D=load(baseline).instantiate()
	root.add_child(scene)
	for i in 9:await physics_frame
	var old:=shapes(scene)
	scene.free()
	scene=load(candidate).instantiate()
	root.add_child(scene)
	for i in 14:await physics_frame
	var f:Node3D=scene.get_node("ServiceVergeFurniture")
	var road:Node=scene.get_node("R74Terrain")
	var caps:Node=scene.get_node("E03CentralHolds" if route=="E03" else "R401CentralHolds")
	check(bool(road.get(native_prefix+"_installed")),"road built")
	check(caps.closed_ready and caps.installed.size()==2,"same two closed caps")
	check(f.status=="installed" and f.installation.size()==6,f.status)
	var now:=shapes(scene)
	for name:String in old:
		var other:Array=now.get(name,[])
		check(other.size()==3 and other[0].is_equal_approx(old[name][0]) and other[1]==old[name][1] and other[2]==old[name][2],["same inherited collision",name])
	check(now.size()-old.size()==4,"four new solid poles/bins")
	var rows:Array=[]
	for child:Node3D in f.get_children():
		var meshes:=child.find_children("*","MeshInstance3D",true,false)
		check(not meshes.is_empty(),["source mesh visible",child.name])
		if meshes.is_empty():continue
		var bounds:=AABB()
		var first:=true
		var textured:=false
		for mesh:MeshInstance3D in meshes:
			var box:=mesh.global_transform*mesh.get_aabb()
			bounds=box if first else bounds.merge(box)
			first=false
			for i in mesh.mesh.get_surface_count():
				var mat:=mesh.get_active_material(i)
				if mat is StandardMaterial3D and mat.albedo_texture!=null:
					textured=true
		check(textured,["premade source albedo loaded",child.name])
		var p:=child.global_position
		var solid:=child is StaticBody3D
		var h:=ray(p+Vector3.UP*(9. if solid else .5),p-Vector3.UP*.14)
		check(not h.is_empty() and (h.collider==child if solid else h.collider.name=="MacroFormationCollision"),["collision policy",child.name])
		if solid:
			var low:=p+Vector3.UP*(1.25 if "Lamp" in str(child.name) else .48)
			var swept:=ray(low+Vector3(0,0,.48),low-Vector3(0,0,.48))
			check(not swept.is_empty() and swept.collider==child,["pole side hit",child.name])
		else:
			check(bounds.end.y-p.y<.024 and child.find_children("*","CollisionObject3D",true,false).is_empty(),["near ground non-solid grating",child.name,bounds.end.y-p.y])
		var record:Dictionary={}
		for item:Dictionary in f.installation:
			if item.id==str(child.name):record=item
		rows.append({"id":str(child.name),"key":record.get("key",""),"kind":record.get("kind",""),"station_m":record.get("station",0.),"side_offset_m":record.get("offset",0.),"solid":solid,"centre_xz":[p.x,p.z],"bounds":[bounds.position.x,bounds.position.z,bounds.end.x,bounds.end.z]})
	for i in range(70 if route=="E03" else 51):
		var s:=(140.80 if route=="E03" else 10.30)+.50*i
		for u:float in ([-4.,-3.,0.,3.,5.] if route=="E03" else [-4.,-2.,0.,2.,4.]):
			var p:Vector2=road.call("_"+native_prefix+"_xz",s,u)
			var y:float=road.call(native_prefix+"_surface_y",s,u)
			var hit:=ray(Vector3(p.x,y+.23,p.y),Vector3(p.x,y-.10,p.y))
			check(not hit.is_empty() and str(hit.collider.get_parent().name).begins_with(road_prefix),["pavement remains first hit",s,u])
	var export:=OS.get_environment("VERGE_FURNITURE_NATIVE")
	if not export.is_empty():
		var geometry:Dictionary={"cut":[],"caps":[]}
		for c:Dictionary in road.get("_"+native_prefix+"_cuts"):
			var row:Array=[]
			for v:Vector3 in c.verts:row.append([v.x,v.z])
			geometry.cut.append(row)
		for cap:Dictionary in caps.installed.values():
			var row:Array=[]
			for v:Vector2 in cap.footprint:row.append([v.x,v.y])
			geometry.caps.append(row)
		var file:=FileAccess.open(export,FileAccess.WRITE)
		check(file!=null,"native footprint export")
		if file!=null:file.store_string(JSON.stringify(geometry))
	print("VERGE_FURNITURE ",JSON.stringify({"route":route,"status":f.status,"checks":checks,"retained_collision_shapes":old.size(),"errors":errors.slice(0,20),"last":errors.slice(-12),"failures":errors.size(),"models":rows,"caps":caps.installed.size()}))
	quit(int(not errors.is_empty()))
